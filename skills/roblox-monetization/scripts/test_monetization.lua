local M = dofile("skills/roblox-monetization/scripts/Monetization.lua")
local h = assert(loadfile("skills/roblox-datastore-sessions/scripts/test_sessions.lua"))("helpers")
local w = h.world()
local data = w:server("purchase")
local p, admission = data.load(1)
local blocked, queryCount, queryFailure, owned = false, 0, true, false
local m = M.new({ data = data, profile = function(uid)
    if uid == 1 then return p, admission.session end
end, setBlocked = function(_, value) blocked = value end,
clock = function() return 100 end, decisions = { granted = "yes", notProcessed = "later" },
products = { [10] = function(candidate) candidate.coins = candidate.coins + 20 end,
    [11] = function(candidate, now) candidate.boostUntil = math.max(candidate.boostUntil, now) + 60 end,
    [12] = function(candidate) candidate.coins = 999; error("grant fault") end },
marketplace = { UserOwnsGamePassAsync = function()
    queryCount = queryCount + 1
    if queryFailure then error("lookup fault") end
    return owned
end } })
local function receipt(id, product, uid)
    return { PlayerId = uid or 1, ProductId = product or 10, PurchaseId = id }
end
assert(m.processReceipt(receipt("one")) == "yes" and p.coins == 20)
assert(w.store.records.u1.value.profile.receipts.one and w.store.records.u1.value.profile.coins == 20)
assert(m.processReceipt(receipt("one")) == "yes" and p.coins == 20)
assert(m.processReceipt(receipt("absent", 10, 2)) == "later")
assert(m.processReceipt(receipt("unknown", 999)) == "later")
w.store.failBefore, w.store.failReads = 1, 1
assert(m.processReceipt(receipt("retry")) == "later" and p.coins == 20 and blocked)
assert(not p.receipts.retry and m.isPending(1) and not m.forget(1))
assert(m.processReceipt(receipt("other")) == "later", "another receipt cannot replace pending work")
assert(m.processReceipt(receipt("retry")) == "yes" and p.coins == 40 and not blocked)
assert(m.processReceipt(receipt("boost", 11)) == "yes" and p.boostUntil == 160)
assert(m.processReceipt(receipt("boost2", 11)) == "yes" and p.boostUntil == 220)
w.store.failAfter, w.store.failReads = 1, 1
assert(m.processReceipt(receipt("ambiguous")) == "later" and p.coins == 40 and blocked)
assert(w.store.records.u1.value.profile.coins == 60)
local revision = w.store.records.u1.value.revision
assert(m.processReceipt(receipt("ambiguous")) == "yes" and p.coins == 60)
assert(w.store.records.u1.value.revision == revision, "lost ack cannot double-grant")
assert(m.processReceipt(receipt("badgrant", 12)) == "later" and p.coins == 60 and not blocked)
local originalCommit = data.commit
data.commit = function() error("adapter exception") end
assert(m.processReceipt(receipt("exception")) == "later" and p.coins == 60 and blocked)
data.commit = originalCommit
assert(m.processReceipt(receipt("exception")) == "yes" and p.coins == 80)
local value, status = m.pass(1, 20)
assert(not value and status == "retryable")
queryFailure, owned = false, true
assert(m.pass(1, 20) and queryCount == 2)
assert(m.pass(1, 20) and queryCount == 2)
owned = false; m.invalidatePass(1, 20)
assert(not m.pass(1, 20) and queryCount == 3)
assert(not m.pass(1, 0) and queryCount == 3)
assert(m.forget(1)); assert(not m.pass(1, 20) and queryCount == 4)
assert(m.processReceipt({}) == "later")
print("PASS: durable receipts, rollback, duplicate, missing profile/product, ambiguity, exceptions, pass cache")
