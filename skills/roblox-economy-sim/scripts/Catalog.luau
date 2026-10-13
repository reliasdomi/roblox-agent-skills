-- Generic incremental example; all pacing constants are design choices.

local Catalog = {}

Catalog.Zones = {
    { id = "zone_1", name = "Zone One", layers = {
        { score = 24, tokens = 1 }, { score = 36, tokens = 1 },
        { score = 50, tokens = 2 }, { score = 68, tokens = 2 }, { score = 86, tokens = 3 },
    } },
    { id = "zone_2", name = "Zone Two", layers = {
        { score = 30, tokens = 2 }, { score = 46, tokens = 3 },
        { score = 64, tokens = 4 }, { score = 84, tokens = 6 }, { score = 108, tokens = 8 },
    } },
    { id = "zone_3", name = "Zone Three", layers = {
        { score = 36, tokens = 4 }, { score = 56, tokens = 6 },
        { score = 80, tokens = 9 }, { score = 108, tokens = 13 }, { score = 140, tokens = 18 },
    } },
}

Catalog.Tools = {
    { id = "basic", name = "Basic Tool", price = 0, mult = 1, zone = 1 },
    { id = "tool_2", name = "Tool Two", price = 40, mult = 1.2, zone = 1 },
    { id = "tool_3", name = "Tool Three", price = 500, mult = 1.5, zone = 1 },
    { id = "tool_4", name = "Tool Four", price = 2000, mult = 1.9, zone = 2 },
    { id = "tool_5", name = "Tool Five", price = 6500, mult = 2.4, zone = 2 },
    { id = "tool_6", name = "Tool Six", price = 20000, mult = 3, zone = 3 },
    { id = "tool_7", name = "Tool Seven", price = 55000, mult = 3.8, zone = 3 },
    { id = "tool_8", name = "Tool Eight", price = 140000, mult = 4.8, zone = 3 },
    { id = "bonus_tool", name = "Bonus Tool", pass = "starterPack", mult = 1.35, zone = 1 },
}

Catalog.Passes = {
    { key = "offline3x", id = 0, name = "Offline x3", desc = "Earn three times as many Coins while away." },
    { key = "autoAction", id = 0, name = "Auto Action", desc = "Action again automatically after each flight." },
    { key = "starterPack", id = 0, name = "Starter Pack", desc = "Unlock Golden Bloom and one hour of double Coins." },
    { key = "coins2x", id = 0, name = "Double Coins", desc = "Earn twice as many Coins." },
    { key = "tokens2x", id = 0, name = "Double Tokens", desc = "Earn twice as many Tokens from zone layers." },
    { key = "premiumArea", id = 0, name = "Golden Pad", desc = "Earn 1.5x Coins with a golden pad and trail." },
}

Catalog.Products = {
    { key = "boost15", id = 0, name = "15 Minute Boost", desc = "Double Coins for 15 minutes. Time stacks.", seconds = 900 },
    { key = "boost60", id = 0, name = "60 Minute Boost", desc = "Double Coins for 60 minutes. Time stacks.", seconds = 3600 },
    { key = "skipRebirth", id = 0, name = "Instant Rebirth", desc = "Rebirth now without the level requirement." },
}

local function find(entries, field, value)
    for _, entry in ipairs(entries) do
        if entry[field] == value then return entry end
    end
    return nil
end

function Catalog.tool(id)
    return find(Catalog.Tools, "id", id)
end
function Catalog.pass(key)
    return find(Catalog.Passes, "key", key)
end
function Catalog.product(key)
    return find(Catalog.Products, "key", key)
end

function Catalog.productById(id)
    if type(id) ~= "number" or id <= 0 or id % 1 ~= 0 then return nil end
    return find(Catalog.Products, "id", id)
end

function Catalog.passById(id)
    if type(id) ~= "number" or id <= 0 or id % 1 ~= 0 then return nil end
    return find(Catalog.Passes, "id", id)
end

return Catalog
