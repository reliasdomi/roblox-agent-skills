local h = assert(loadfile("skills/roblox-datastore-sessions/scripts/test_sessions.lua"))("helpers")
local w = h.world()
local data = w:server("custom", { normalize = function(profile) return profile end })
local p, loaded = data.load(1)
assert(loaded.ok)
p.coins = 20
p.inventory.nested = { label = "captured" }
local operation = assert(data.prepare(1, p, loaded.session, false))
p.coins = 99; p.inventory.nested.label = "changed"
assert(data.commit(operation).ok)
assert(w.store.records.u1.value.profile.coins == 20, "injected normalizer must not alias prepared snapshot")
assert(w.store.records.u1.value.profile.inventory.nested.label == "captured")
local sourceDefaults = { v = 1, coins = 3, inventory = { basic = true } }
local other = h.world():server("defaults", { defaults = sourceDefaults })
sourceDefaults.coins = 100; sourceDefaults.inventory.basic = false
local q, result = other.load(2)
assert(result.ok and q.coins == 3 and q.inventory.basic, "constructor must capture defaults")
print("PASS: injected normalizer snapshot isolation and constructor defaults isolation")
