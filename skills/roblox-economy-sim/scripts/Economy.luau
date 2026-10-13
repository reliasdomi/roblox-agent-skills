-- Generic incremental example; all pacing constants are design choices.

local Catalog = require(script.Parent.Catalog)
local Economy = {}

local BOOST_TAPS = 12
local LEVEL_COST = 12

local function threshold(level)
    return LEVEL_COST * (level - 1) ^ 2
end

function Economy.level(coins)
    return math.floor(math.sqrt(math.max(0, coins) / LEVEL_COST)) + 1
end

function Economy.levelProgress(coins)
    local level = Economy.level(coins)
    return level, math.max(0, coins) - threshold(level), threshold(level + 1) - threshold(level)
end

function Economy.zone(rebirths)
    return math.min(#Catalog.Zones, math.max(1, math.floor(rebirths) + 1))
end

function Economy.baseScore(profile)
    return 10 + 2 * (Economy.level(profile.coins) - 1)
end

function Economy.actionSeconds(score)
    score = math.max(0, score)
    return 2 + score / (score + 100)
end

function Economy.coinMultiplier(profile, ctx)
    local tool = Catalog.tool(profile.tool) or Catalog.Tools[1]
    local passes = ctx.passes or {}
    local mult = tool.mult * (1 + 0.5 * profile.rebirths)
    if passes.coins2x then
        mult = mult * 2
    end
    if passes.premiumArea then
        mult = mult * 1.5
    end
    if ctx.boostActive then
        mult = mult * 2
    end
    return mult
end

function Economy.perform(profile, ctx, boostTaps)
    local taps = 0
    if type(boostTaps) == "number" and boostTaps == boostTaps then
        taps = math.min(BOOST_TAPS, math.max(0, math.floor(boostTaps)))
    end
    local score = Economy.baseScore(profile) + 2 * taps
    local tokens, layers = 0, 0
    for _, layer in ipairs(Catalog.Zones[Economy.zone(profile.rebirths)].layers) do
        if score >= layer.score then
            tokens = tokens + layer.tokens
            layers = layers + 1
        end
    end
    if ctx.passes and ctx.passes.tokens2x then
        tokens = tokens * 2
    end
    return { score = score, coins = math.floor(score * Economy.coinMultiplier(profile, ctx)),
        tokens = tokens, layers = layers }
end

function Economy.apply(profile, result)
    local before = Economy.level(profile.coins)
    profile.coins = profile.coins + result.coins
    profile.totalCoins = profile.totalCoins + result.coins
    profile.tokens = profile.tokens + result.tokens
    profile.actions = profile.actions + 1
    profile.bestScore = math.max(profile.bestScore, result.score)
    return Economy.level(profile.coins) > before
end

function Economy.rebirthLevel(rebirths)
    return 40 + 60 * rebirths
end

function Economy.canRebirth(profile)
    return Economy.level(profile.coins) >= Economy.rebirthLevel(profile.rebirths)
end

function Economy.rebirth(profile)
    profile.coins = 0
    profile.rebirths = profile.rebirths + 1
end

function Economy.canBuyTool(profile, id)
    local tool = Catalog.tool(id)
    if not tool then return false, "unknown" end
    if profile.inventory[id] then return false, "owned" end
    if tool.price == nil or tool.zone > Economy.zone(profile.rebirths) then return false, "locked" end
    if profile.tokens < tool.price then return false, "tokens" end
    return true, nil
end

function Economy.buyTool(profile, id)
    local ok, reason = Economy.canBuyTool(profile, id)
    if not ok then return false, reason end
    local tool = Catalog.tool(id)
    profile.tokens = profile.tokens - tool.price
    profile.inventory[id] = true
    profile.tool = id
    return true
end

function Economy.offline(profile, ctx, now)
    if profile.lastSeen == 0 then return 0, 0 end
    local seconds = math.min(7200, math.max(0, math.floor(now - profile.lastSeen)))

    local coins = math.floor(seconds / 10) * Economy.perform(profile, ctx, 3).coins
    if ctx.passes and ctx.passes.offline3x then
        coins = coins * 3
    end
    return seconds, coins
end

function Economy.selftest()
    local profile = { coins = 0, tokens = 0, rebirths = 0, actions = 0,
        totalCoins = 0, bestScore = 0, tool = "basic", inventory = { basic = true }, lastSeen = 0 }
    local result = Economy.perform(profile, {}, 3)
    assert(Economy.level(0) == 1 and result.score == 16 and result.coins == 16, "fresh perform")
    assert(profile.coins == 0 and Economy.apply(profile, result), "immutable perform and level up")
    assert(profile.coins == result.coins and profile.actions == 1, "apply reward")
    local seconds, coins = Economy.offline(profile, {}, 7200)
    assert(seconds == 0 and coins == 0, "first session has no offline income")
    assert(not Economy.canRebirth(profile), "rebirth level gate")
    Economy.rebirth(profile)
    assert(profile.coins == 0 and profile.rebirths == 1 and Economy.zone(1) == 2, "rebirth reset")
    return "Economy selftest OK"
end

return Economy
