-- Run from the kit root; loads the shipped modules, no Roblox connection.

local Policy = dofile("skills/roblox-datastore-sessions/scripts/SessionPolicy.luau")
local Contract = dofile("skills/roblox-datastore-sessions/scripts/Defaults.luau")
local env = setmetatable({
    script = { Parent = { SessionPolicy = "policy", Defaults = "contract" } },
    require = function(module)
        if module == "contract" then return Contract end
        assert(module == "policy"); return Policy
    end,
    game = { GetService = function() error("service lookup during module load") end },
}, { __index = _G })
local chunk = assert(loadfile("skills/roblox-datastore-sessions/scripts/Data.luau"))
setfenv(chunk, env)
local Data = chunk()
local function copy(value)
    if type(value) ~= "table" then return value end
    local result = {}
    for k, v in pairs(value) do result[k] = copy(v) end
    return result
end
local function fakeStore()
    local db = { records = {}, reads = {}, writes = 0, callbacks = 0,
        failReads = 0, failBefore = 0, failAfter = 0 }
    local function info(entry)
        return entry and {
            GetUserIds = function() return copy(entry.userIds or {}) end,
            GetMetadata = function() return copy(entry.metadata or {}) end,
        }
    end
    function db:GetAsync(key, options)
        assert(options.UseCache == false, "all admission/verification reads must bypass cache")
        self.reads[#self.reads + 1] = key
        if self.failReads > 0 then self.failReads = self.failReads - 1; error("read outage") end
        local e = self.records[key]
        return e and copy(e.value), info(e)
    end
    function db:UpdateAsync(key, transform)
        if self.failBefore > 0 then self.failBefore = self.failBefore - 1; error("precommit outage") end
        local e = self.records[key]
        self.callbacks = self.callbacks + 1
        local value, users, metadata = transform(e and copy(e.value), info(e))
        if self.repeatCallback then
            self.callbacks = self.callbacks + 1
            value, users, metadata = transform(e and copy(e.value), info(e))
        end
        if self.interleave then
            local hook = self.interleave; self.interleave = nil; hook(self)
            e = self.records[key]
            self.callbacks = self.callbacks + 1
            value, users, metadata = transform(e and copy(e.value), info(e))
        end
        if self.cancel then return nil end
        if value == nil then return nil end
        e = { value = copy(value), userIds = copy(users), metadata = copy(metadata) }
        self.records[key] = e
        self.writes = self.writes + 1
        if self.afterCommit then local hook = self.afterCommit; self.afterCommit = nil; hook(self) end
        if self.failAfter > 0 then self.failAfter = self.failAfter - 1; error("response lost after commit") end
        return copy(e.value), info(e)
    end
    return db
end
local function world()
    local w = { time = 0, serial = 0, store = fakeStore(), waits = {} }
    function w:server(name, overrides)
        local options = { mode = "datastore", store = self.store,
            clock = function() return self.time end,
            guid = function() self.serial = self.serial + 1; return name .. "-" .. self.serial end,
            wait = function(seconds) self.waits[#self.waits + 1] = seconds end,
            readOptions = { UseCache = false }, attempts = 1 }
        for k, v in pairs(overrides or {}) do options[k] = v end
        return Data.new(options)
    end
    return w
end
local function save(api, uid, p, session, final)
    local op, prepared = api.prepare(uid, p, session, final)
    assert(op and prepared.ok, prepared.code)
    return api.commit(op), op
end
local helpers = { Data = Data, Contract = Contract, Policy = Policy, copy = copy, fakeStore = fakeStore, world = world, save = save }
if ... == "helpers" then return helpers end
local count = 0
local function test(name, fn) fn(); count = count + 1; print("PASS: " .. name) end

test("stored profile preserves extensions, user IDs and metadata", function()
    local w = world()
    w.store.records.u1 = { value = { policyVersion = 1, generation = 0, revision = 0,
        profile = { coins = 80, extra = { nested = { "keep" } } } },
        userIds = { 1, 99 }, metadata = { origin = "fixture" } }
    local a, b = w:server("A"), w:server("B")
    local p, r = a.load(1)
    assert(r.ok and p.extra.nested[1] == "keep" and p.v == 1)
    local blocked, failure = b.load(1)
    assert(blocked == nil and not failure.ok and failure.terminal)
    p.coins = 150
    assert(save(a, 1, p, r.session, true).ok)
    local nextProfile, nextResult = b.load(1)
    assert(nextResult.ok and nextProfile.coins == 150 and nextProfile.extra.nested[1] == "keep")
    assert(w.store.records.u1.userIds[2] == 99 and w.store.records.u1.metadata.origin == "fixture")
end)

test("idle heartbeats maintain ownership beyond two leases and pause/expiry block new work", function()
    local w = world(); local a = w:server("A")
    local p, r = a.load(1)
    for t = 30, 300, 30 do
        w.time = t
        assert(a.status(r.session) == "active")
        assert(save(a, 1, p, r.session, false).ok)
    end
    w.time = r.session.expiresAt - 15
    assert(a.status(r.session) == "paused")
    assert(save(a, 1, p, r.session, false).ok and a.status(r.session) == "active")
    w.time = r.session.expiresAt
    assert(a.status(r.session) == "lost")
    local op, failed = a.prepare(1, p, r.session, false)
    assert(op == nil and failed.terminal)
end)

test("atomic final write releases and new owner rejects delayed old write", function()
    local w = world(); local a, b = w:server("A"), w:server("B")
    local p, r = a.load(1)
    p.coins = 123
    local op = assert(a.prepare(1, p, r.session, true))
    assert(a.status(r.session) == "closing")
    local before = w.store.writes
    assert(a.commit(op).ok and w.store.writes == before + 1)
    assert(w.store.records.u1.value.session == nil and w.store.records.u1.value.profile.coins == 123)
    assert(a.status(r.session) == "released")
    local q, s = b.load(1)
    assert(s.ok and q.coins == 123)
    q.coins = 200
    assert(save(b, 1, q, s.session, true).ok)
    assert(a.commit(op).ok and w.store.records.u1.value.profile.coins == 200)
    local stale = a.prepare(1, p, r.session, false)
    assert(stale == nil)
end)

test("pause survives clock rollback until a confirmed renewal", function()
    local w = world(); local a = w:server("A")
    local p, r = a.load(1)
    w.time = 105
    assert(a.status(r.session) == "paused")
    w.time = 100
    assert(a.status(r.session) == "paused", "clock rollback must not resume gameplay")
    assert(save(a, 1, p, r.session, false).ok)
    assert(a.status(r.session) == "active", "confirmed renewal resumes")
end)

test("ambiguous operation remains fixed and callbacks may be reevaluated", function()
    local w = world(); local a = w:server("A")
    local p, r = a.load(1)
    p.coins = 50
    local op = assert(a.prepare(1, p, r.session, false))
    w.store.repeatCallback, w.store.failAfter, w.store.failReads = true, 1, 1
    local ambiguous = a.commit(op)
    assert(not ambiguous.ok and ambiguous.retryable and w.store.records.u1.value.revision == 1)
    p.coins, op.id, op.final = 999, "tampered", true
    local nextOp, blocked = a.prepare(1, p, r.session, false)
    assert(nextOp == nil and blocked.code == "operation_pending")
    local confirmed = a.commit(op)
    assert(confirmed.ok and confirmed.code == "already_applied")
    assert(w.store.records.u1.value.profile.coins == 50 and w.store.records.u1.value.revision == 1)
    assert(a.status(r.session) == "active")
end)

test("uncached verification confirms final after lost acknowledgement and takeover", function()
    local w = world(); local a, b = w:server("A"), w:server("B")
    local p, r = a.load(1)
    p.coins = 55
    local op = assert(a.prepare(1, p, r.session, true))
    w.store.failAfter, w.store.failReads = 1, 1
    assert(a.commit(op).retryable)
    local q, s = b.load(1)
    assert(s.ok and q.coins == 55)
    local confirmed = a.commit(op)
    assert(confirmed.ok and a.status(r.session) == "released" and b.status(s.session) == "active")
    assert(w.store.records.u1.value.session.token == s.session.token)
end)

test("expired owner cannot write after takeover and later release", function()
    local w = world(); local a, b = w:server("A"), w:server("B")
    local p, r = a.load(1)
    local op = assert(a.prepare(1, p, r.session, false))
    w.time = 120
    local q, s = b.load(1)
    assert(s.ok)
    q.coins = 77
    assert(save(b, 1, q, s.session, true).ok)
    local failed = a.commit(op)
    assert(not failed.ok and failed.terminal and not failed.retryable)
    assert(a.status(r.session) == "lost" and w.store.records.u1.value.profile.coins == 77)
end)

test("late claim response admits no playable profile", function()
    local w = world(); local a = w:server("A")
    w.store.afterCommit = function() w.time = 121 end
    local p, r = a.load(1)
    assert(p == nil and not r.ok and r.terminal)
end)

test("lost context never resurrects after a late successful response", function()
    local w = world(); local a = w:server("A")
    local p, r = a.load(1)
    w.time = 30
    local op = assert(a.prepare(1, p, r.session, false))
    w.store.afterCommit = function()
        w.time = 120
        assert(a.status(r.session) == "lost")
    end
    local confirmed = a.commit(op)
    assert(confirmed.ok and a.status(r.session) == "lost")
end)

test("nil cancellation is terminal; no claim defaults overwrite", function()
    local w = world(); local a = w:server("A")
    w.store.cancel = true
    local p, r = a.load(1)
    assert(p == nil and not r.ok and r.terminal and w.store.writes == 0)
end)

test("ambiguous acquire retains token and expected generation across load retries", function()
    local w = world(); local a = w:server("A")
    w.store.failAfter, w.store.failReads = 1, 0

    w.store.afterCommit = function(db) db.failReads = 1 end
    local p, r = a.load(1)
    assert(p == nil and r.retryable)
    local token, generation = w.store.records.u1.value.session.token, w.store.records.u1.value.generation
    local q, nextResult = a.load(1)
    assert(nextResult.ok and q.coins == 0)
    assert(nextResult.session.token == token and w.store.records.u1.value.generation == generation)
end)

test("malformed verification envelopes fail closed without nested indexing errors", function()
    local w = world(); local a = w:server("A")
    w.store.failAfter = 1
    w.store.afterCommit = function(db) db.records.u1.value.session = 3 end
    local p, r = a.load(1)
    assert(p == nil and r.terminal and r.code == "invalid_record")
    local other = world(); local b = other:server("B")
    p, r = b.load(1)
    local op = assert(b.prepare(1, p, r.session, false))
    other.store.failAfter = 1
    other.store.afterCommit = function(db) db.records.u1.value.lastWrite = 3 end
    local failed = b.commit(op)
    assert(failed.terminal and failed.code == "invalid_record" and b.status(r.session) == "lost")
end)

test("pending claim capacity rejects new users while preserving same-user retry", function()
    local w = world(); local a = w:server("A", { maxPendingClaims = 1 })
    w.store.failAfter = 1
    w.store.afterCommit = function(db) db.failReads = 1 end
    local p, r = a.load(1)
    assert(p == nil and r.retryable)
    local token = w.store.records.u1.value.session.token
    local writes, reads = w.store.writes, #w.store.reads
    p, r = a.load(2)
    assert(p == nil and r.retryable and r.code == "claim_capacity")
    assert(w.store.writes == writes and #w.store.reads == reads, "capacity rejection performs no request")
    p, r = a.load(1)
    assert(r.ok and r.session.token == token)
    local q, other = a.load(2)
    assert(other.ok and q.coins == 0, "resolved claim releases capacity")
    for _, limit in ipairs({ 0, -1, 1.5, math.huge, 0 / 0 }) do
        assert(not pcall(function() w:server("invalid", { maxPendingClaims = limit }) end))
    end
end)

assert(Data.selftest() == "Data selftest OK")
print("PASS: " .. count .. " session adapter scenarios + isolated selftest; no Roblox services")
return helpers
