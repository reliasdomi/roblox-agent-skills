-- Run from the kit root; loads the shipped modules, no Roblox connection.


local Policy = dofile("skills/roblox-datastore-sessions/scripts/SessionPolicy.luau")
local function copy(value)
    if type(value) ~= "table" then return value end
    local result = {}
    for k, v in pairs(value) do result[k] = copy(v) end
    return result
end
local function same(a, b)
    if type(a) ~= type(b) then return false end
    if type(a) ~= "table" then return a == b end
    for k, v in pairs(a) do if not same(v, b[k]) then return false end end
    for k in pairs(b) do if a[k] == nil then return false end end
    return true
end
local function profile(amount)
    local p = copy(dofile("skills/roblox-datastore-sessions/scripts/Defaults.luau").DEFAULT_PROFILE)
    p.coins = amount
    return p
end
local tests = 0
local function test(name, body)
    body()
    tests = tests + 1
    print("PASS: " .. name)
end
local function store(initial)
    local db = { value = copy(initial), callbacks = 0, commits = 0, generations = {} }
    function db:update(transform, options)
        options = options or {}
        local before = copy(self.value)
        self.callbacks = self.callbacks + 1
        local nextValue, code = transform(copy(self.value))
        if options.interleave then
            options.interleave(self)
            self.callbacks = self.callbacks + 1
            nextValue, code = transform(copy(self.value))
        elseif options.repeatCallback then
            self.callbacks = self.callbacks + 1
            local repeated, repeatedCode = transform(copy(before))
            assert(same(nextValue, repeated) and code == repeatedCode, "callback changed on reevaluation")
            nextValue, code = repeated, repeatedCode
        end
        assert(type(code) == "string" and code ~= "", "decision code required")
        if nextValue ~= nil then
            self.value = copy(nextValue)
            self.commits = self.commits + 1
            if options.loseAcknowledgement then error("simulated transport error AFTER commit") end
        end
        return copy(nextValue), code
    end
    return db
end
local function acquire(db, token, now, lease, options)
    if db.generations[token] == nil then
        db.generations[token] = db.value and db.value.generation or 0
    end
    local expected = db.generations[token]
    return db:update(function(record) return Policy.acquire(record, token, now, lease or 120, expected) end, options)
end
local function write(db, token, revision, id, amount, now, options)
    return db:update(function(record) return Policy.write(record, token, revision, id, profile(amount), now, 120) end, options)
end
local function release(db, token, now)
    return db:update(function(record) return Policy.release(record, token, now) end)
end
local function rejected(value, code)
    assert(value == nil and type(code) == "string", "operation must cancel with decision")
end

test("historical blind callback reference loses confirmed progress", function()

    local saved = profile(80)
    local a, b = copy(saved), copy(saved)
    local function historicalBlindSave(snapshot)
        local function oldTransform(_current) return copy(snapshot) end
        saved = oldTransform(copy(saved))
    end
    a.coins = 150
    historicalBlindSave(a)
    assert(saved.coins == 150)
    historicalBlindSave(b)
    assert(saved.coins == 80, "historical B snapshot overwrites A's 150")
end)

test("two servers exclusion, renewal and stale revision", function()
    local db = store()
    local a = assert(acquire(db, "A", 0))
    assert(a.revision == 0 and a.session.token == "A")
    rejected(acquire(db, "B", 1))
    assert(write(db, "A", 0, "a1", 100, 2))
    local before = copy(db.value)
    local renewed = assert(acquire(db, "A", 30))
    assert(renewed.revision == 1 and renewed.generation == before.generation
        and renewed.profile.coins == 100 and renewed.session.expiresAt > before.session.expiresAt)
    rejected(write(db, "A", 0, "a2", 85, 31))
    assert(db.value.profile.coins == 100 and db.value.revision == 1)
    rejected(release(db, "B", 32))
end)

test("callback reevaluation is pure and increments only once", function()
    local db = store()
    assert(acquire(db, "A", 0, 120, { repeatCallback = true }))
    assert(write(db, "A", 0, "a1", 10, 1, { repeatCallback = true }))
    assert(db.value.revision == 1 and db.callbacks == 4 and db.commits == 2)
end)

test("conflicting commit between callback evaluations cancels stale operation", function()
    local db = store()
    assert(acquire(db, "A", 0))
    rejected(write(db, "A", 0, "slow", 85, 1, { interleave = function(current)
        assert(write(current, "A", 0, "fast", 100, 1))
    end }))
    assert(db.value.revision == 1 and db.value.profile.coins == 100)
end)

test("commit then lost acknowledgement retries idempotently", function()
    local db = store()
    assert(acquire(db, "A", 0))
    local ok = pcall(function() write(db, "A", 0, "stable-id", 100, 1, { loseAcknowledgement = true }) end)
    assert(not ok and db.value.revision == 1 and db.value.profile.coins == 100)
    local again, code = write(db, "A", 0, "stable-id", 999, 2)
    assert(code == "already_applied")
    assert(db.value.revision == 1 and db.value.profile.coins == 100, "duplicate must not reapply altered snapshot")
    assert(again ~= nil and again.session.expiresAt == 121, "retry acknowledges without renewing lease")
end)

test("expiry and takeover fence old server before and after new release", function()
    local db = store()
    assert(acquire(db, "A", 0))
    assert(write(db, "A", 0, "a1", 100, 1))
    local expiry = db.value.session.expiresAt
    rejected(write(db, "A", 1, "late", 85, expiry))
    rejected(acquire(db, "A", expiry))
    local b = assert(acquire(db, "B", expiry))
    assert(b.profile.coins == 100 and b.revision == 1)
    rejected(write(db, "A", 1, "late", 85, expiry + 1))
    rejected(release(db, "A", expiry + 1))
    assert(write(db, "B", 1, "b1", 120, expiry + 2))
    assert(release(db, "B", expiry + 3))
    assert(db.value.session == nil and db.value.profile.coins == 120 and db.value.revision == 2)
    rejected(write(db, "A", 2, "late", 85, expiry + 4))
    rejected(release(db, "A", expiry + 4))
    assert(db.value.profile.coins == 120)
end)

test("historical duplicate never grants ownership or changes a new lease", function()
    local db = store()
    assert(acquire(db, "A", 0))
    assert(write(db, "A", 0, "a1", 100, 1))
    local expiry = db.value.session.expiresAt
    assert(acquire(db, "B", expiry))
    local before = copy(db.value)
    local _, code = write(db, "A", 0, "a1", 999, expiry + 1)
    assert(code == "already_applied", "historical confirmation must be distinguishable")
    assert(same(db.value, before), "historical retry must not alter B's lease/profile/revision")
    assert(release(db, "B", expiry + 2))
    before = copy(db.value)
    write(db, "A", 0, "a1", 999, expiry + 3)
    assert(same(db.value, before) and db.value.session == nil)
end)

test("generation fence rejects old acquire token after intervening lease is released", function()
    local db = store()
    assert(acquire(db, "A", 0))
    assert(acquire(db, "B", 120))
    assert(release(db, "B", 121))
    local old, code = acquire(db, "A", 122)
    assert(old == nil and code == "generation_conflict")
    assert(db.value.session == nil and db.value.generation == 2)
    local fresh = assert(acquire(db, "C", 123))
    assert(fresh.session.token == "C" and fresh.generation == 3)
end)

test("acquire callback reevaluation observes changed generation and cancels", function()
    local db = store()
    assert(acquire(db, "A", 0))
    assert(release(db, "A", 1))
    rejected(acquire(db, "C", 2, 120, { interleave = function(current)
        assert(acquire(current, "B", 2))
        assert(release(current, "B", 3))
    end }))
    assert(db.value.generation == 2 and db.value.session == nil)
end)

test("lost acquire acknowledgement reuses token and expected generation", function()
    local db = store()
    local ok = pcall(function() acquire(db, "A", 0, 120, { loseAcknowledgement = true }) end)
    assert(not ok and db.value.generation == 1)
    assert(acquire(db, "A", 1))
    assert(db.value.generation == 1 and db.value.revision == 0)
    assert(release(db, "A", 2))
    rejected(acquire(db, "A", 3))
end)

test("record and supplied profile tables remain isolated", function()
    local initial = assert(Policy.acquire(nil, "A", 0, 120, 0))
    local initialCopy, supplied = copy(initial), profile(100)
    local result = assert(Policy.write(initial, "A", 0, "a1", supplied, 1, 120))
    assert(same(initial, initialCopy), "write mutated input record")
    supplied.inventory.basic, supplied.tool = false, "changed"
    assert(result.profile.inventory.basic and result.profile.tool == "basic", "profile argument aliased")
    local renewed = assert(Policy.acquire(result, "A", 2, 120, 0))
    renewed.profile.inventory.basic = false
    renewed.session.token = "mutated"
    assert(result.profile.inventory.basic and result.session.token == "A", "acquire result aliased")
    local released = assert(Policy.release(result, "A", 2))
    released.profile.tool = "changed"
    assert(result.profile.tool == "basic" and result.session.token == "A", "release mutated/aliased input")
end)

test("invalid records and arguments cancel without throwing or mutation", function()
    local good = assert(Policy.acquire(nil, "A", 0, 120, 0))
    local invalidRecords = { false, 3, "bad", {}, { policyVersion = 2 }, { policyVersion = 1, profile = {}, revision = -1 } }
    for _, bad in ipairs(invalidRecords) do
        local before = copy(bad)
        rejected(Policy.acquire(bad, "A", 0, 120, 0))
        rejected(Policy.write(bad, "A", 0, "a1", {}, 0, 120))
        rejected(Policy.release(bad, "A", 0))
        assert(same(bad, before))
    end
    rejected(Policy.acquire(good, "", 0, 120, 0))
    rejected(Policy.acquire(good, "A", 0 / 0, 120, 0))
    rejected(Policy.acquire(good, "A", 0, 0, 0))
    rejected(Policy.acquire(good, "A", 0, math.huge, 0))
    rejected(Policy.acquire(good, "A", 0, 120, -1))
    rejected(Policy.acquire(good, "A", 0, 120, 0.5))
    rejected(Policy.acquire(good, "A", 0, 120, 9007199254740992))
    rejected(Policy.acquire(good, "A", 0, 120))
    rejected(Policy.write(good, "A", -1, "a1", {}, 1, 120))
    rejected(Policy.write(good, "A", 0.5, "a1", {}, 1, 120))
    rejected(Policy.write(good, "A", 0, "", {}, 1, 120))
    rejected(Policy.write(good, "A", 0, "a1", false, 1, 120))
    rejected(Policy.release(good, "A", math.huge))
    local cyclic = {}; cyclic.self = cyclic
    for _, badProfile in ipairs({ cyclic, setmetatable({}, {}), { [2] = "sparse" },
        { [1] = "mixed", key = true }, { nested = { invalid = math.huge } }, { fn = function() end } }) do
        rejected(Policy.write(good, "A", 0, "a1", badProfile, 1, 120))
    end
end)

test("revision and generation overflow fail explicitly", function()
    local good = assert(Policy.acquire(nil, "A", 0, 120, 0))
    good.revision = 9007199254740991
    local value, code = Policy.write(good, "A", good.revision, "a1", {}, 1, 120)
    assert(value == nil and code == "revision_exhausted")
    good.session, good.generation = nil, 9007199254740991
    value, code = Policy.acquire(good, "B", 1, 120, good.generation)
    assert(value == nil and code == "generation_exhausted")
end)

print("PASS: " .. tests .. " deterministic session-policy scenarios; no Roblox services used")
