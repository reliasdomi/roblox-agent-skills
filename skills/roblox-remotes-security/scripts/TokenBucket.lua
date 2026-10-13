-- Local policy values are supplied by the game, not platform limits.
local Bucket = {}
local function positive(value)
    return type(value) == "number" and value == value and value > 0 and value < math.huge
end
function Bucket.new(clock, capacity, perSecond)
    assert(type(clock) == "function" and positive(capacity) and positive(perSecond))
    local records, api = {}, {}
    function api.allow(key, cost)
        cost = cost or 1
        if not positive(cost) or cost > capacity then return false end
        local now = clock()
        if type(now) ~= "number" or now ~= now or math.abs(now) == math.huge then return false end
        local r = records[key] or { tokens = capacity, at = now }
        records[key] = r
        r.tokens = math.min(capacity, r.tokens + math.max(0, now - r.at) * perSecond)
        r.at = math.max(r.at, now)
        if r.tokens < cost then return false end
        r.tokens = r.tokens - cost
        return true
    end
    function api.forget(key) records[key] = nil end
    return api
end
return Bucket
