-- Run from the kit root; loads the shipped modules, no Roblox connection.

local helpers = assert(loadfile("skills/roblox-datastore-sessions/scripts/test_sessions.lua"))("helpers")
local Data, copy, world, save = helpers.Data, helpers.copy, helpers.world, helpers.save
local Contract = helpers.Contract
local w = world()
local data = w:server("A", { attempts = 4 })
local p, loaded = data.load(1)
assert(loaded.ok and p.v == 1 and p.coins == 0 and p.tool == "basic", "fresh defaults")
assert(save(data, 1, p, loaded.session, true).ok)

w.store.records.u2 = { value = { policyVersion = 1, revision = 0, generation = 0,
    profile = { coins = 42, extra = { nested = { "preserved" } }, policyVersion = "extension" } },
    userIds = { 2, 99 }, metadata = { source = "fixture" } }
p, loaded = data.load(2)
assert(loaded.ok and p.v == Contract.DEFAULT_PROFILE.v and p.actions == 0 and p.extra.nested[1] == "preserved")
assert(p.inventory.basic and type(p.funnel) == "table" and type(p.receipts) == "table")
assert(p.policyVersion == "extension", "serializable unknown keys must survive")
assert(save(data, 2, p, loaded.session, true).ok)
assert(w.store.records.u2.userIds[2] == 99 and w.store.records.u2.metadata.source == "fixture")

local invalid = { false, 12, "bad", { v = 2 }, { v = "1" }, { coins = -1 }, { tokens = 1.5 },
    { bestScore = math.huge }, { coins = 0 / 0 }, { inventory = false }, { tool = true },
    { tutorialStep = "done" }, { receipts = 1 }, { funnel = function() end }, { [1] = "array-root" },
    { extra = function() end }, { extra = { [2] = "sparse" } }, { extra = { [1] = "mixed", key = true } },
    setmetatable({}, {}) }
local cyclic = {}; cyclic.extra = cyclic
invalid[#invalid + 1] = cyclic

for key, value in pairs(Contract.DEFAULT_PROFILE) do
    local bad = {}; bad[key] = type(value) == "number" and -1 or false
    invalid[#invalid + 1] = bad
    if type(value) == "number" then
        bad = {}; bad[key] = 0.5; invalid[#invalid + 1] = bad
    end
end
for i, broken in ipairs(invalid) do
    local uid = 100 + i

    local rawStore = {
        GetAsync = function() return { policyVersion = 1, revision = 0, generation = 0, profile = broken } end,
        UpdateAsync = function() error("invalid profile must never reach a write") end,
    }
    local isolated = w:server("invalid", { store = rawStore })
    local denied, failure = isolated.load(uid)
    assert(denied == nil and failure.terminal and failure.code == "invalid_profile", "invalid admission " .. i)
    p, loaded = data.load(uid)
    assert(loaded.ok)
    local writes = w.store.writes
    local op, rejected = data.prepare(uid, broken, loaded.session, false)
    assert(op == nil and rejected.code == "invalid_profile" and w.store.writes == writes, "invalid prepare " .. i)
    assert(data.status(loaded.session) == "lost")
end
for i, broken in ipairs({ false, 3, "bad", {}, { profile = {}, generation = 0 } }) do
    local uid = 200 + i
    w.store.records["u" .. uid] = { value = broken, userIds = {}, metadata = {} }
    local writes = w.store.writes
    p, loaded = data.load(uid)
    assert(p == nil and loaded.terminal and w.store.writes == writes, "invalid envelope " .. i)
end
p, loaded = data.load(3)
local op, failure = data.prepare(3, nil, loaded.session, false)
assert(op == nil and not failure.ok)

local fresh = world():server("fresh")
local first, firstResult = fresh.load(1)
local second, secondResult = fresh.load(2)
assert(firstResult.ok and secondResult.ok)
for key, value in pairs(Contract.DEFAULT_PROFILE) do
    if type(value) == "table" then
        assert(first[key] ~= second[key] and first[key] ~= value)
        first[key].test = true
        assert(second[key].test == nil and value.test == nil, "default table shared: " .. key)
    end
end

local defaults = { v = 3, counter = 4, label = "custom", nested = { child = { "seed" } } }
local custom = world():server("custom", { defaults = defaults })
first, firstResult = custom.load(1)
second, secondResult = custom.load(2)
assert(firstResult.ok and secondResult.ok and first.counter == 4 and first.v == 3)
first.nested.child[1] = "changed"
assert(second.nested.child[1] == "seed" and defaults.nested.child[1] == "seed")
local filled, filledResult = custom.load(3)
assert(filledResult.ok)
assert(save(custom, 3, { counter = 9 }, filledResult.session, true).ok)
filled, filledResult = custom.load(3)
assert(filledResult.ok and filled.nested.child[1] == "seed" and filled.v == 3 and filled.counter == 9)
local calls = 0
local injected = world():server("injected", { defaults = defaults, normalize = function(profile)
    calls = calls + 1
    assert(type(profile) == "table", "injected normalizer receives a profile")
    if profile.v ~= 3 or profile.counter == 13 then return nil end
    return copy(profile)
end })
first, firstResult = injected.load(1)
assert(firstResult.ok and first.counter == 4 and calls > 0)
first.counter = 13
assert(injected.prepare(1, first, firstResult.session, false) == nil)
assert(defaults.counter == 4)

local transient = world()
local retrying = transient:server("retry", { attempts = 4 })
transient.store.failReads = 4
p, loaded = retrying.load(1)
assert(p == nil and loaded.retryable and #transient.waits == 3)
assert(transient.waits[1] == 1 and transient.waits[2] == 2 and transient.waits[3] == 3)
transient.store.failReads, transient.waits = 2, {}
p, loaded = retrying.load(1)
assert(loaded.ok and #transient.waits == 2)
local operation = assert(retrying.prepare(1, p, loaded.session, false))
transient.store.failBefore = 1
assert(retrying.commit(operation).retryable)
assert(retrying.commit(operation).ok)

local memory = world():server("memory", { mode = "memory", store = false })
p, loaded = memory.load(5)
p.coins, p.inventory.test_item, p.tool, p.extra = 80, true, "test_item", { nested = { "original" } }
assert(save(memory, 5, p, loaded.session, true).ok)
p.coins, p.inventory.test_item, p.tool, p.extra.nested[1] = 0, false, "changed", "changed"
local q, qResult = memory.load(5)
assert(qResult.ok and q.coins == 80 and q.inventory.test_item and q.tool == "test_item" and q.extra.nested[1] == "original")
local opMemory = assert(memory.prepare(5, q, qResult.session, true))
q.inventory.test_item, q.extra.nested[1] = false, "unsaved"
assert(memory.commit(opMemory).ok)
local again, againResult = memory.load(5)
assert(againResult.ok and again.inventory.test_item and again.extra.nested[1] == "original")
local priorMode, priorRevision = memory.mode, againResult.session.revision
assert(Data.selftest() == "Data selftest OK")
assert(memory.mode == priorMode and againResult.session.revision == priorRevision and memory.status(againResult.session) == "active")
local weak = setmetatable({}, { __mode = "v" })
do
    local gcWorld = world()
    local gcData = gcWorld:server("gc")
    local _, r = gcData.load(8)
    weak[1] = r.session
    gcWorld.time = 120
    assert(gcData.status(r.session) == "lost")
    r = nil
    collectgarbage("collect")
    assert(weak[1] == nil, "lost contexts retained by admitted map")
end

print("PASS: Example defaults, missing fields, " .. #invalid .. " invalid profiles, version, unknown keys, isolated tables, injected defaults/normalize, retry timing, memory isolation, isolated selftest, released references")
