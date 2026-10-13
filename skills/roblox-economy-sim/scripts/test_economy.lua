-- Run from kit root; actual bundled economy on a virtual clock.

local Contract = dofile("skills/roblox-economy-sim/scripts/Contract.luau")
local Catalog = dofile("skills/roblox-economy-sim/scripts/Catalog.luau")
local chunk = assert(loadfile("skills/roblox-economy-sim/scripts/Economy.luau"))
setfenv(chunk, setmetatable({ script = { Parent = { Catalog = "catalog" } }, require = function(name)
    assert(name == "catalog", "Economy only requires Catalog")
    return Catalog
end }, { __index = _G }))
local Economy = chunk()
local function copy(value)
    if type(value) ~= "table" then return value end
    local result = {}
    for key, item in pairs(value) do result[key] = copy(item) end
    return result
end
local function equal(a, b)
    if type(a) ~= "table" then return a == b end
    if type(b) ~= "table" then return false end
    for key, value in pairs(a) do if not equal(value, b[key]) then return false end end
    for key in pairs(b) do if a[key] == nil then return false end end
    return true
end
local function fresh() return copy(Contract.DEFAULT_PROFILE) end
local defaultsBefore = copy(Contract.DEFAULT_PROFILE)
local function integer(value)
    assert(type(value) == "number" and value >= 0 and value < math.huge and value % 1 == 0, tostring(value))
end
local function integers(profile)
    for _, value in pairs(profile) do if type(value) == "number" then integer(value) end end
end

if ... == "helpers" then return { Economy = Economy, Catalog = Catalog, Contract = Contract, fresh = fresh } end

assert(#Catalog.Zones == 3 and #Catalog.Tools == 9 and #Catalog.Passes == 6 and #Catalog.Products == 3)
local ids = {}
for zoneIndex, zone in ipairs(Catalog.Zones) do
    assert(#zone.layers == 5 and type(zone.name) == "string" and not ids[zone.id])
    ids[zone.id] = true
    local previousScore, previousTokens = 0, 0
    for layerIndex, layer in ipairs(zone.layers) do
        integer(layer.score); integer(layer.tokens)
        assert(layer.score > previousScore and layer.tokens >= previousTokens)
        if zoneIndex > 1 then
            local prior = Catalog.Zones[zoneIndex - 1].layers[layerIndex]
            assert(layer.score >= prior.score and layer.tokens >= prior.tokens)
        end
        previousScore, previousTokens = layer.score, layer.tokens
    end
end
local paid, exclusive, lastPrice, lastMult = 0, 0, -1, 0
for _, tool in ipairs(Catalog.Tools) do
    assert(not ids[tool.id] and Catalog.tool(tool.id) == tool)
    ids[tool.id] = true
    integer(tool.zone); assert(tool.zone >= 1 and tool.zone <= #Catalog.Zones and tool.mult >= 1)
    if tool.price ~= nil then
        integer(tool.price)
        assert(tool.price > lastPrice and tool.mult > lastMult)
        lastPrice, lastMult = tool.price, tool.mult
        if tool.price > 0 then paid = paid + 1 end
    else
        exclusive = exclusive + 1
        assert(tool.pass == Contract.Pass.starterPack)
    end

end
assert(paid == 7 and exclusive == 1 and Catalog.tool("basic").price == 0)
for _, spec in ipairs({ { Catalog.Passes, Contract.Pass, Catalog.pass, Catalog.passById },
    { Catalog.Products, Contract.Product, Catalog.product, Catalog.productById } }) do
    local seen = {}
    for index, entry in ipairs(spec[1]) do
        assert(spec[2][entry.key] and not seen[entry.key] and entry.id == 0 and spec[3](entry.key) == entry)
        assert(type(entry.name) == "string" and type(entry.desc) == "string")
        seen[entry.key] = true
        entry.id = 100 + index
        assert(spec[4](entry.id) == entry)
        entry.id = 0
    end
    for key in pairs(spec[2]) do assert(seen[key]) end
    assert(spec[3]("missing") == nil and spec[4](0) == nil and spec[4](-1) == nil)
    assert(spec[4]("1") == nil and spec[4](0 / 0) == nil and spec[4](1.5) == nil)
end
assert(Catalog.product("boost15").seconds == 900 and Catalog.product("boost60").seconds == 3600)
assert(Catalog.product("skipRebirth").seconds == nil and Catalog.tool("missing") == nil)

local p = fresh()
local level, into, needed = Economy.levelProgress(0)
assert(level == 1 and into == 0 and needed > 0 and Economy.zone(0) == 1)
assert(Economy.zone(1) == 2 and Economy.zone(2) == 3 and Economy.zone(100) == 3)
assert(Economy.baseScore(p) == 10 and Economy.coinMultiplier(p, {}) == 1)
local result = Economy.perform(p, {}, 0)
assert(result.score == 10 and result.coins == 10 and result.tokens == 0 and result.layers == 0)
assert(not Economy.apply(p, result))
assert(Economy.apply(p, Economy.perform(p, {}, 3)))
assert(p.actions == 2 and p.totalCoins == p.coins and p.bestScore == 16)
integers(p)

local boundary, previousScore, previousDuration = 0, 0, 0
for expectedLevel = 1, 2000 do
    level, into, needed = Economy.levelProgress(boundary)
    assert(level == expectedLevel and into == 0 and needed > 0)
    integer(level); integer(into); integer(needed)
    assert(Economy.level(boundary + needed - 1) == level and Economy.level(boundary + needed) == level + 1)
    p.coins = boundary
    local score = Economy.baseScore(p)
    local duration = Economy.actionSeconds(score)
    assert(score >= previousScore and duration >= previousDuration and duration >= 2 and duration <= 3)
    previousScore, previousDuration = score, duration
    boundary = boundary + needed
end
assert(Economy.actionSeconds(0) == 2 and Economy.actionSeconds(1e12) <= 3)

p = fresh()
local cap = Contract.Limits.tapsPerAction
local capped = Economy.perform(p, {}, cap)
assert(capped.score == Economy.baseScore(p) + 2 * cap)
assert(Economy.perform(p, {}, cap - 1).score < capped.score)
for _, taps in ipairs({ cap + 1, 1e9, math.huge }) do assert(equal(capped, Economy.perform(p, {}, taps))) end
for _, taps in ipairs({ -1, -math.huge, "3", false, 0 / 0 }) do
    assert(equal(Economy.perform(p, {}, 0), Economy.perform(p, {}, taps)))
end
assert(equal(Economy.perform(p, {}, nil), Economy.perform(p, {}, 0)))
assert(equal(Economy.perform(p, {}, 3.9), Economy.perform(p, {}, 3)))

for zoneIndex, zone in ipairs(Catalog.Zones) do
    p = fresh(); p.rebirths = zoneIndex - 1
    local sum = 0
    for index, layer in ipairs(zone.layers) do
        p.coins = 0
        while Economy.baseScore(p) < layer.score do
            local _, progress, cost = Economy.levelProgress(p.coins)
            p.coins = p.coins + cost - progress
        end
        assert(Economy.baseScore(p) == layer.score)
        result = Economy.perform(p, {}, 0)
        sum = sum + layer.tokens
        assert(result.layers == index and result.tokens == sum)
        p.coins = p.coins - 1
        assert(Economy.perform(p, {}, 0).tokens == sum - layer.tokens)
    end
end

for mask = 0, 127 do
    p = fresh(); p.coins = 100000; p.rebirths = 2
    local ctx = { passes = {}, boostActive = math.floor(mask / 64) % 2 == 1 }
    for index, pass in ipairs(Catalog.Passes) do ctx.passes[pass.key] = math.floor(mask / 2 ^ (index - 1)) % 2 == 1 end
    if ctx.passes.starterPack then
        p.inventory.bonus_tool = true; p.tool = "bonus_tool"
    end
    local multiplier = Catalog.tool(p.tool).mult * 2
    if ctx.passes.coins2x then multiplier = multiplier * 2 end
    if ctx.passes.premiumArea then multiplier = multiplier * 1.5 end
    if ctx.boostActive then multiplier = multiplier * 2 end
    assert(Economy.coinMultiplier(p, ctx) == multiplier)
    local before, beforeCtx = copy(p), copy(ctx)
    result = Economy.perform(p, ctx, 3)
    assert(equal(p, before) and equal(ctx, beforeCtx), "action mutated inputs")
    assert(result.coins == math.floor(result.score * multiplier))
    assert(result.tokens == 50 * (ctx.passes.tokens2x and 2 or 1))
    integers(result)
    assert(type(Economy.apply(p, result)) == "boolean"); integers(p)
    assert(p.totalCoins == before.totalCoins + result.coins and p.tokens == before.tokens + result.tokens)
    p.lastSeen = 100
    local seconds, coins = Economy.offline(p, ctx, 137)
    assert(seconds == 37 and coins == 3 * Economy.perform(p, ctx, 3).coins * (ctx.passes.offline3x and 3 or 1))
    integer(seconds); integer(coins)
end

p = fresh()
for _, case in ipairs({ { "missing", "unknown" }, { false, "unknown" }, { "basic", "owned" },
    { "bonus_tool", "locked" }, { "tool_4", "locked" }, { "tool_2", "tokens" } }) do
    local before = copy(p)
    local ok, reason = Economy.canBuyTool(p, case[1])
    assert(not ok and reason == case[2])
    ok, reason = Economy.buyTool(p, case[1])
    assert(not ok and reason == case[2] and equal(p, before))
end
local tool = Catalog.tool("tool_2")
p.tokens = tool.price - 1
assert(not Economy.canBuyTool(p, tool.id))
p.tokens = tool.price
local ok, reason = Economy.canBuyTool(p, tool.id)
assert(ok and reason == nil and Economy.buyTool(p, tool.id))
assert(p.tokens == 0 and p.tool == tool.id and p.inventory[tool.id]); integers(p)
p.rebirths = 1; p.tokens = Catalog.tool("tool_4").price
assert(Economy.buyTool(p, "tool_4")); integers(p)

for rebirths = 0, 5 do
    p = fresh(); p.rebirths = rebirths
    local required = Economy.rebirthLevel(rebirths)
    integer(required)
    p.coins = 0
    while Economy.level(p.coins) < required do
        local _, progress, cost = Economy.levelProgress(p.coins)
        p.coins = p.coins + cost - progress
    end
    assert(Economy.canRebirth(p))
    p.coins = p.coins - 1; assert(not Economy.canRebirth(p))
    p.coins = p.coins + 1; assert(Economy.canRebirth(p))
    p.tokens = 123; p.inventory.tool_2 = true; p.tool = "tool_2"; p.totalCoins = p.coins
    local before = copy(p)
    Economy.rebirth(p)
    before.coins = 0; before.rebirths = rebirths + 1
    assert(equal(p, before)); integers(p)
end

p = fresh()
local seconds, coins = Economy.offline(p, {}, 1e9)
assert(seconds == 0 and coins == 0)
p.lastSeen = 100
for _, case in ipairs({ { 90, 0, 0 }, { 100, 0, 0 }, { 109.9, 9, 0 }, { 110, 10, 1 },
    { 137.8, 37, 3 }, { 7300, 7200, 720 }, { 1e9, 7200, 720 } }) do
    local before = copy(p)
    seconds, coins = Economy.offline(p, {}, case[1])
    assert(seconds == case[2] and coins == case[3] * Economy.perform(p, {}, 3).coins)
    integer(seconds); integer(coins); assert(equal(p, before))
end

assert(Economy.coinMultiplier(fresh(), { passes = { starterPack = true, autoAction = true, offline3x = true, tokens2x = true } }) == 1)
assert(Economy.selftest() == "Economy selftest OK")
assert(Economy.selftest() == "Economy selftest OK")
assert(equal(Contract.DEFAULT_PROFILE, defaultsBefore), "defaults were mutated")
print("PASS: Catalog, level boundaries, integer rewards, tap cap, 128 modifier combinations, tool rejections, rebirth, offline, perform immutability, selftest")
