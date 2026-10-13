-- Candidate-copy grants: the live profile is changed only after persistence.
-- All external profile mutations/saves must honor the injected blocked flag.
local Monetization = {}
local function copy(value)
    if type(value) ~= "table" then return value end
    local result = {}
    for k, v in pairs(value) do result[k] = copy(v) end
    return result
end
local function positiveInteger(value)
    return type(value) == "number" and value == value and value > 0
        and value < math.huge and value % 1 == 0
end
function Monetization.new(options)
    local data, pending, cache = options.data, {}, {}
    local decisions = options.decisions
    assert(decisions.granted ~= nil and decisions.notProcessed ~= nil)
    local api = {}
    function api.processReceipt(receipt)
        if type(receipt) ~= "table" or not positiveInteger(receipt.PlayerId)
            or not positiveInteger(receipt.ProductId) or type(receipt.PurchaseId) ~= "string"
            or receipt.PurchaseId == "" then return decisions.notProcessed end
        local uid, id = receipt.PlayerId, receipt.PurchaseId
        local profile, session = options.profile(uid)
        if not profile or not session then return decisions.notProcessed end
        local job = pending[uid]
        if job and (job.id ~= id or job.product ~= receipt.ProductId) then return decisions.notProcessed end
        if not job then
            if data.status(session) ~= "active" then return decisions.notProcessed end
            if profile.receipts[id] then return decisions.granted end
            local grant = options.products[receipt.ProductId]
            if not grant then return decisions.notProcessed end
            options.setBlocked(uid, true)
            local candidate = copy(profile)
            local granted = pcall(grant, candidate, options.clock())
            if not granted then options.setBlocked(uid, false); return decisions.notProcessed end
            candidate.receipts[id] = true
            local operation = data.prepare(uid, candidate, session, false)
            if not operation then
                -- A lost session stays blocked; a healthy rejected preparation can retry.
                options.setBlocked(uid, data.status(session) ~= "active")
                return decisions.notProcessed
            end
            job = { id = id, product = receipt.ProductId, candidate = candidate,
                operation = operation, profile = profile, session = session }
            pending[uid] = job
        end
        local ok, result = pcall(data.commit, job.operation)
        if not ok or not result.ok then
            -- Visible rollback is automatic: the original profile was never changed.
            -- Keep the same operation even across thrown/ambiguous responses.
            return decisions.notProcessed
        end
        for key in pairs(job.profile) do job.profile[key] = nil end
        for key, value in pairs(job.candidate) do job.profile[key] = copy(value) end
        pending[uid] = nil
        options.setBlocked(uid, data.status(job.session) ~= "active")
        if options.onGrant then pcall(options.onGrant, uid, id) end
        return decisions.granted
    end
    function api.pass(uid, passId)
        if not positiveInteger(passId) then return false, "unconfigured" end
        cache[uid] = cache[uid] or {}
        if cache[uid][passId] ~= nil then return cache[uid][passId], "cached" end
        local ok, owned = pcall(options.marketplace.UserOwnsGamePassAsync, options.marketplace, uid, passId)
        if not ok or type(owned) ~= "boolean" then return false, "retryable" end
        cache[uid][passId] = owned
        return owned, "confirmed"
    end
    function api.invalidatePass(uid, passId)
        if cache[uid] then cache[uid][passId] = nil end
    end
    function api.forget(uid)
        cache[uid] = nil
        return pending[uid] == nil -- pending grants must not be discarded on leave
    end
    function api.isPending(uid) return pending[uid] ~= nil end
    return api
end
return Monetization
