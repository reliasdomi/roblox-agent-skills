-- Run from the kit root; loads the shipped modules, no Roblox connection.


local function clone(value)
    if type(value) ~= "table" then return value end
    local result = {}
    for key, child in pairs(value) do result[key] = clone(child) end
    return result
end
local function equal(a, b)
    if type(a) ~= type(b) then return false end
    if type(a) ~= "table" then return a == b end
    for key, value in pairs(a) do if not equal(value, b[key]) then return false end end
    for key in pairs(b) do if a[key] == nil then return false end end
    return true
end
local Contract = dofile("skills/roblox-datastore-sessions/scripts/Defaults.luau")
local function profile(coins)
    local p = clone(Contract.DEFAULT_PROFILE)
    p.coins = coins or 0
    return p
end
local function fakeStore()
    local store = { values = {}, infos = {}, reads = {}, writes = 0, commits = 0,
        cancel = false, failReads = 0, loseAck = false, repeatCallback = false }
    local function info(value, exists)
        if value == nil and not exists then return nil end
        value = value or { userIds = {}, metadata = {} }
        return { GetUserIds = function() return clone(value.userIds) end,
            GetMetadata = function() return clone(value.metadata) end }
    end
    function store:GetAsync(key, options)
        if self.beforeRead then self.beforeRead(self, key) end
        self.reads[#self.reads + 1] = { key = key, useCache = options and options.UseCache }
        if self.failReads > 0 then self.failReads = self.failReads - 1; error("read unavailable") end
        return clone(self.values[key]), info(self.infos[key], self.values[key] ~= nil)
    end
    function store:UpdateAsync(key, transform)
        self.writes = self.writes + 1
        if self.beforeUpdate then self.beforeUpdate(self, key) end
        if self.cancel then return nil end
        local current, metadata = clone(self.values[key]), info(self.infos[key], self.values[key] ~= nil)
        local value, userIds, attributes = transform(current, metadata)
        if self.repeatCallback then
            local again, idsAgain, attributesAgain = transform(clone(self.values[key]), info(self.infos[key], self.values[key] ~= nil))
            assert(equal(value, again) and equal(userIds, idsAgain) and equal(attributes, attributesAgain),
                "callback must be stable on unchanged value/time")
            value, userIds, attributes = again, idsAgain, attributesAgain
        end
        if value == nil then return nil end
        self.commits = self.commits + 1
        self.values[key] = clone(value)
        self.infos[key] = { userIds = clone(userIds or {}), metadata = clone(attributes or {}) }
        if self.afterCommit then self.afterCommit(self, key) end
        if self.loseAck then self.loseAck = false; error("transport failure after commit") end
        return clone(value), info(self.infos[key], self.values[key] ~= nil)
    end
    return store
end

local Policy = dofile("skills/roblox-datastore-sessions/scripts/SessionPolicy.luau")
local moduleEnvironment = {
    script = { Parent = { SessionPolicy = "SessionPolicy", Defaults = "contract" } },
    require = function(name)
        if name == "contract" then return Contract end
        assert(name == "SessionPolicy"); return Policy
    end,
    game = { GetService = function() error("service lookup during module load") end },
}
setmetatable(moduleEnvironment, { __index = _G })
local dataChunk = assert(loadfile("skills/roblox-datastore-sessions/scripts/Data.luau"))
setfenv(dataChunk, moduleEnvironment)
local Data = dataChunk()

local function world()
    local w = { now = 1000, store = fakeStore(), sequence = 0 }
    function w:server(label, overrides)
        local options = { store = self.store, mode = "datastore",
            clock = function() return self.now end,
            guid = function() self.sequence = self.sequence + 1; return label .. "-" .. self.sequence end,
            wait = function(seconds) self.now = self.now + seconds end,
            readOptions = { UseCache = false }, leaseSeconds = 120, renewSeconds = 30, pauseMargin = 15 }
        for key, value in pairs(overrides or {}) do options[key] = value end
        return Data.new(options)
    end
    return w
end
local count = 0
local function test(name, body)
    body()
    count = count + 1
    print("PASS: " .. name)
end
local function load(server, id)
    local p, result = server.load(id)
    assert(p and result.ok and result.session, "expected admitted profile")
    return p, result.session
end
local function prepare(server, id, p, session, final)
    local operation, result = server.prepare(id, p, session, final or false)
    assert(operation and result.ok, "expected prepared operation")
    return operation
end

test("existing profile preserves extras, UserIds and metadata", function()
    local w = world()
    local initial = profile(91)
    initial.extra = { stamp = "retained" }
    w.store.values.u42 = { policyVersion = 1, revision = 0, generation = 0, profile = initial }
    local info = { userIds = { 42, 55 }, metadata = { source = "fixture" } }
    w.store.infos.u42 = clone(info)
    local a = w:server("A")
    local p, session = load(a, 42)
    assert(p.coins == 91 and p.extra.stamp == "retained")
    assert(equal(w.store.infos.u42, info), "acquisition discarded UserIds/metadata")
    p.coins = 92
    assert(a.commit(prepare(a, 42, p, session, true)).ok)
    assert(equal(w.store.infos.u42, info), "write discarded UserIds/metadata")
    for _, read in ipairs(w.store.reads) do assert(read.useCache == false, "read used cache") end
end)

test("invalid profile and unknown envelope fail closed without overwrite", function()
    for _, broken in ipairs({ "bad", { v = 2 }, { coins = -3 }, { inventory = false } }) do
        local w = world()
        w.store.values.u7 = { policyVersion = 1, revision = 0, generation = 0, profile = clone(broken) }
        local before = clone(w.store.values.u7)
        local p, result = w:server("A").load(7)
        assert(p == nil and not result.ok and equal(w.store.values.u7, before))
        assert(w.store.writes == 0)
    end
    local w = world()
    w.store.values.u7 = { policyVersion = 999, profile = profile(300) }
    local before = clone(w.store.values.u7)
    local p, result = w:server("A").load(7)
    assert(p == nil and not result.ok and equal(w.store.values.u7, before), "unknown envelope overwritten")
end)

test("two real Data instances exclude busy admission and reject nil cancellation", function()
    local w = world()
    local a, b = w:server("A"), w:server("B")
    local p, session = load(a, 1)
    local other, busy = b.load(1)
    assert(other == nil and not busy.ok, "busy admission returned playable profile")
    local op = prepare(a, 1, p, session)
    w.store.cancel = true
    local result = a.commit(op)
    assert(not result.ok, "nil UpdateAsync cancellation reported saved")
end)

test("idle profile can renew beyond two leases and expires fail-closed", function()
    local w = world()
    local a = w:server("A")
    local p, session = load(a, 1)
    for _ = 1, 9 do
        w.now = w.now + 30
        assert(a.commit(prepare(a, 1, p, session)).ok)
        assert(a.status(session) == "active")
    end
    w.now = session.expiresAt - 10
    assert(a.status(session) == "paused", "safety margin did not pause")
    w.now = session.expiresAt
    assert(a.status(session) == "lost", "expired session stayed writable")
    local operation, result = a.prepare(1, p, session, false)
    assert(operation == nil and not result.ok, "expired session prepared new write")
end)

test("atomic final saves/releases; old A cannot write after B releases", function()
    local w = world()
    local a, b = w:server("A"), w:server("B")
    local pa, sa = load(a, 1)
    pa.coins = 120
    local staleA = prepare(a, 1, pa, sa)
    w.now = sa.expiresAt + 1
    local pb, sb = load(b, 1)
    pb.coins = 250
    local writes = w.store.commits
    local result = b.commit(prepare(b, 1, pb, sb, true))
    assert(result.ok and b.status(sb) == "released")
    assert(w.store.commits == writes + 1 and w.store.values.u1.session == nil
        and w.store.values.u1.profile.coins == 250, "final save/release was not one committed transform")
    result = a.commit(staleA)
    assert(not result.ok and a.status(sa) == "lost")
    assert(w.store.values.u1.profile.coins == 250 and w.store.values.u1.session == nil)
end)

test("fixed operation handles lost acknowledgement and callback reevaluation", function()
    local w = world()
    local a = w:server("A")
    local p, session = load(a, 1)
    p.coins, p.inventory.test_item = 77, true
    local op = prepare(a, 1, p, session)
    p.coins, p.inventory.test_item = 999, false
    w.store.loseAck, w.store.repeatCallback = true, true
    local result = a.commit(op)
    if not result.ok then result = a.commit(op) end
    assert(result.ok, "same fixed operation was not reconciled")
    assert(w.store.values.u1.profile.coins == 77 and w.store.values.u1.profile.inventory.test_item)
    assert(w.store.values.u1.revision == 1, "retry applied operation twice")
    assert(a.commit(op).ok and w.store.values.u1.revision == 1)
    for _, read in ipairs(w.store.reads) do assert(read.useCache == false, "verification used cache") end
end)

test("late claim response and late write acknowledgement never keep gameplay active", function()
    local w = world()
    local a = w:server("A")
    w.store.afterCommit = function() w.now = w.now + 121 end
    local p, result = a.load(1)
    assert(p == nil and not result.ok, "expired claim response admitted player")
    w = world()
    a = w:server("A")
    local session
    p, session = load(a, 1)
    p.coins = 44
    local op = prepare(a, 1, p, session)
    w.store.afterCommit = function() w.now = w.now + 121 end
    a.commit(op)
    assert(a.status(session) == "lost", "late ack restored expired gameplay")
    assert(w.store.values.u1.profile.coins == 44, "late ack test must actually commit")
end)

test("a locally lost session stays lost even when late ack has a live backend lease", function()
    local w = world()
    local a = w:server("A")
    local p, session = load(a, 1)
    w.now = 1090
    local op = prepare(a, 1, p, session)
    w.store.afterCommit = function()
        w.now = 1120
        assert(a.status(session) == "lost", "watchdog must first expire locally known lease")
        w.now = 1180
    end
    assert(a.commit(op).ok, "the write itself was confirmed")
    assert(w.store.values.u1.session.expiresAt == 1210)
    assert(a.status(session) == "lost", "late acknowledgement revived a retired local session")
end)
print("PASS: " .. count .. " independent session integration scenarios; no Roblox services")
