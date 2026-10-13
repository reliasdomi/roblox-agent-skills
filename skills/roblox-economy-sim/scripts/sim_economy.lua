-- Run from kit root; actual bundled economy on a virtual clock.

local helpers = assert(loadfile("skills/roblox-economy-sim/scripts/test_economy.lua"))("helpers")
local Economy, Catalog = helpers.Economy, helpers.Catalog
local names = { "First token", "First earned upgrade", "First reset", "Second reset", "Content complete" }

local function simulate(allPasses)
    local profile, ctx = helpers.fresh(), { passes = {}, boostActive = false }
    if allPasses then
        for _, pass in ipairs(Catalog.Passes) do ctx.passes[pass.key] = true end
        for _, tool in ipairs(Catalog.Tools) do
            if tool.pass == "starterPack" then profile.inventory[tool.id] = true; profile.tool = tool.id end
        end
        profile.boostUntil = 3600
    end
    local finalTool
    for _, tool in ipairs(Catalog.Tools) do
        if tool.price and (not finalTool or tool.price > finalTool.price) then finalTool = tool end
    end
    assert(finalTool and finalTool.zone == #Catalog.Zones)
    local now, marks, purchases = 0, {}, {}
    local purchaseAt, priorPurchaseSpan = nil, nil
    local levelAt, priorLevelSpan = 0, nil
    local worstPurchase, worstLevel = 0, 0
    local violations = {}
    local function compare(span, prior, label)
        if not prior then return 0 end
        local ratio = span / prior
        if ratio > 3 + 1e-8 then
            violations[#violations + 1] = string.format("%s: %.3fs / %.3fs = %.3fx", label, span, prior, ratio)
        end
        return ratio
    end
    while not marks[5] and now < 12 * 3600 do
        local start = now

        local duration = Economy.actionSeconds(Economy.baseScore(profile)) + 0.5
        now = now + duration
        ctx.boostActive = profile.boostUntil > now
        local result = Economy.perform(profile, ctx, 3)
        local level, into, needed = Economy.levelProgress(profile.coins)
        local nextBoundary = profile.coins - into + needed

        while nextBoundary <= profile.coins + result.coins do
            local crossedAt = start + duration * (nextBoundary - profile.coins) / result.coins
            local span = crossedAt - levelAt
            worstLevel = math.max(worstLevel, compare(span, priorLevelSpan, "level " .. (level + 1)))
            priorLevelSpan, levelAt = span, crossedAt
            level, into, needed = Economy.levelProgress(nextBoundary)
            nextBoundary = nextBoundary - into + needed
        end
        Economy.apply(profile, result)
        if not marks[1] and result.tokens > 0 then marks[1] = now end
        local best
        for _, tool in ipairs(Catalog.Tools) do
            if Economy.canBuyTool(profile, tool.id) and (not best or tool.price > best.price) then best = tool end
        end
        if best then
            assert(Economy.buyTool(profile, best.id))
            if best.price > 0 and not marks[2] then marks[2] = now end

            if purchaseAt then
                local span = now - purchaseAt
                worstPurchase = math.max(worstPurchase, compare(span, priorPurchaseSpan, "purchase " .. best.id))
                priorPurchaseSpan = span
            end
            purchaseAt = now
            purchases[#purchases + 1] = string.format("%s@%.1fs", best.id, now)
        end
        if Economy.canRebirth(profile) then
            local oldZone = Economy.zone(profile.rebirths)
            Economy.rebirth(profile)
            if profile.rebirths == 1 then marks[3] = now end
            if profile.rebirths == 2 then marks[4] = now end

            levelAt, priorLevelSpan = now, nil
            if Economy.zone(profile.rebirths) ~= oldZone then purchaseAt, priorPurchaseSpan = nil, nil end
        end
        if profile.inventory[finalTool.id] and Economy.zone(profile.rebirths) == #Catalog.Zones then marks[5] = now end
    end
    return { marks = marks, violations = violations, worstPurchase = worstPurchase, worstLevel = worstLevel, purchases = purchases }
end

local baseline, premium = simulate(false), simulate(true)
print(string.format("%-24s %14s %16s %s", "Milestone", "No passes (s)", "All passes (s)", "Baseline target"))
local limits = { "< 60 s", "< 180 s", "600..900 s", "1.5..3 x first reset", "10800..28800 s" }
for index, name in ipairs(names) do
    local function formatTime(value) return value and string.format("%.2f", value) or "NOT REACHED" end
    print(string.format("%-24s %14s %16s %s", name, formatTime(baseline.marks[index]), formatTime(premium.marks[index]), limits[index]))
end
local m = baseline.marks
local failures = {}
local function check(ok, message) if not ok then failures[#failures + 1] = message end end
check(m[1] and m[1] < 60, "First token outside target")
check(m[2] and m[2] < 180, "First earned upgrade outside target")
check(m[3] and m[3] >= 600 and m[3] <= 900, "First reset outside target")
check(m[3] and m[4] and m[4] >= 1.5 * m[3] and m[4] <= 3 * m[3], "Second reset outside target")
check(m[5] and m[5] >= 10800 and m[5] <= 28800, "Fin del contenido outside target")
for index, run in ipairs({ baseline, premium }) do
    local label = index == 1 and "No passes" or "All passes"
    print(string.format("%s: largest interval ratio, purchases %.3fx; levels %.3fx", label, run.worstPurchase, run.worstLevel))
    print(label .. ": " .. table.concat(run.purchases, ", "))
    for _, violation in ipairs(run.violations) do failures[#failures + 1] = label .. ": " .. violation end
end
assert(#failures == 0, table.concat(failures, "\n"))
print("PASS: five baseline milestones and consecutive intervals <= 3x; all passes are a pacing comparison only")
