-- Generalized template; headless Lua 5.1 logic with explicit adapters.

local Policy = require(script.Parent.SessionPolicy)
local Data = {}
local Contract = require(script.Parent.Defaults)

local function normalizer(defaults)
    local template, valid = Policy.copyProfile(defaults)
    assert(valid, "invalid profile defaults")
    return function(profile)
        local result, serializable = Policy.copyProfile(profile == nil and template or profile)
        if not serializable then
            return nil
        end
        for key in pairs(result) do
            if type(key) ~= "string" then
                return nil
            end
        end
        if result.v ~= nil and result.v ~= template.v then
            return nil
        end
        for key, value in pairs(template) do
            local current = result[key]
            if current == nil then
                if type(value) == "table" then
                    result[key] = Policy.copyProfile(value)
                else
                    result[key] = value
                end
            elseif type(current) ~= type(value) then
                return nil
            elseif type(value) == "number" and (current < 0 or current % 1 ~= 0) then
                return nil
            end
        end
        return result
    end
end

local function copy(value)
    if value == nil then
        return nil
    end
    local result, valid = Policy.copyProfile(value)
    assert(valid, "invalid stored table")
    return result
end

local function memoryStore()
    local records = {}
    local function keyInfo(entry)
        if not entry then
            return nil
        end
        return {
            GetUserIds = function() return copy(entry.userIds) end,
            GetMetadata = function() return copy(entry.metadata) end,
        }
    end
    return {
        GetAsync = function(_, key)
            local entry = records[key]
            return entry and copy(entry.value), keyInfo(entry)
        end,
        UpdateAsync = function(_, key, transform)
            local entry = records[key]
            local value, userIds, metadata = transform(entry and copy(entry.value), keyInfo(entry))
            if value == nil then
                return nil
            end
            entry = { value = copy(value), userIds = copy(userIds or {}), metadata = copy(metadata or {}) }
            records[key] = entry
            return copy(value), keyInfo(entry)
        end,
    }
end

local function result(ok, code, session, retryable)
    return { ok = ok, code = code, retryable = retryable == true,
        terminal = not ok and retryable ~= true, session = session }
end

function Data.new(options)
    options = options or {}
    local defaults = copy(options.defaults or Contract.DEFAULT_PROFILE)
    assert(type(defaults) == "table", "defaults must be a table")
    local normalizeProfile = options.normalize or normalizer(defaults)
    assert(type(normalizeProfile) == "function", "normalize must be a function")
    local function normalize(profile)
        local normalized = normalizeProfile(profile == nil and copy(defaults) or profile)
        local snapshot, valid = Policy.copyProfile(normalized)
        return valid and snapshot or nil
    end
    local api = { mode = options.mode or "datastore", leaseSeconds = options.leaseSeconds or 120,
        renewSeconds = options.renewSeconds or 30, pauseMargin = options.pauseMargin or 15 }
    local clock = assert(options.clock, "inject a UTC clock")
    local guid = assert(options.guid, "inject a unique ID generator")
    local wait = assert(options.wait, "inject wait")
    local attempts = options.attempts or 4
    local retryDelay = options.retryDelay or 1
    local maxPendingClaims = options.maxPendingClaims or 256
    assert(type(maxPendingClaims) == "number" and maxPendingClaims > 0
        and maxPendingClaims < math.huge and maxPendingClaims % 1 == 0, "invalid pending claim limit")
    local store = options.store
    if api.mode == "memory" then
        store = store or memoryStore()
    end
    local readOptions = options.readOptions
    assert(readOptions, "inject uncached read options")
    assert(readOptions.UseCache == false, "session reads must bypass cache")
    local contexts = setmetatable({}, { __mode = "k" })
    local operations = setmetatable({}, { __mode = "k" })
    local claims, admitted, loading = {}, {}, {}
    local claimCount = 0
    local loadingCount = 0
    local function clearClaim(userId)
        if claims[userId] then
            claims[userId] = nil
            claimCount = claimCount - 1
        end
    end

    local function read(target, key)
        if not target then
            return false, nil, nil
        end
        for attempt = 1, attempts do
            local ok, value, info = pcall(target.GetAsync, target, key, readOptions)
            if ok then
                return true, value, info
            end
            if attempt < attempts then
                wait(attempt * retryDelay)
            end
        end
        return false, nil, nil
    end

    local function attributes(info, userId)
        local selected = info
        if selected then
            return selected:GetUserIds(), selected:GetMetadata()
        end
        return { userId }, {}
    end

    function api.status(session)
        if not contexts[session] then
            return "lost"
        end
        if session.state == "released" or session.state == "lost" then
            if admitted[session.userId] == session then
                admitted[session.userId] = nil
            end
            return session.state
        end
        local current = clock()
        if current >= session.expiresAt then
            session.state = "lost"
            if admitted[session.userId] == session then
                admitted[session.userId] = nil
            end
        elseif session.state ~= "closing" and session.state ~= "paused" then
            session.state = current >= session.expiresAt - api.pauseMargin and "paused" or "active"
        end
        return session.state
    end

    local function lose(session, code)
        session.state = "lost"
        if admitted[session.userId] == session then
            admitted[session.userId] = nil
        end
        return result(false, code, session, false)
    end

    local function adopt(session, record)
        local wasLost = session.state == "lost"
        session.revision = record.revision
        if record.session and record.session.token == session.token then
            session.expiresAt = record.session.expiresAt
            if session.state ~= "closing" then
                session.state = "active"
            end
            api.status(session)
            if wasLost then
                session.state = "lost"
            end
        else
            session.state = "lost"
        end
    end

    local function load(userId)
        if type(userId) ~= "number" or userId % 1 ~= 0 or userId == math.huge or userId == -math.huge then
            return nil, result(false, "invalid_user", nil, false)
        end
        if not store then
            return nil, result(false, "store_unavailable", nil, true)
        end
        if admitted[userId] and api.status(admitted[userId]) ~= "released" and api.status(admitted[userId]) ~= "lost" then
            return nil, result(false, "already_loaded", admitted[userId], false)
        end
        local key = "u" .. userId
        local claim = claims[userId]
        if not claim then
            if claimCount >= maxPendingClaims then
                return nil, result(false, "claim_capacity", nil, true)
            end
            local ok, existing = read(store, key)
            if not ok then
                return nil, result(false, "read_failed", nil, true)
            end
            if existing ~= nil and type(existing) ~= "table" then
                return nil, result(false, "invalid_record", nil, false)
            end
            local initial = normalize(existing and existing.profile)
            if not initial or (existing ~= nil and existing.profile == nil) then
                return nil, result(false, "invalid_profile", nil, false)
            end
            local token = guid()
            local expected = existing and existing.generation or 0

            local checked, decision = Policy.acquire(existing, token, clock(), api.leaseSeconds, expected)
            if not checked then
                return nil, result(false, decision, nil, false)
            end
            claim = { token = token, expected = expected, initial = initial }
            claims[userId] = claim
            claimCount = claimCount + 1
        end
        for attempt = 1, attempts do
            local decision
            local ok, record = pcall(store.UpdateAsync, store, key, function(current, info)
                local currentProfile
                if current ~= nil then
                    if type(current) ~= "table" then
                        decision = "invalid_record"
                        return nil
                    end
                    currentProfile = normalize(current.profile)
                    if not currentProfile or current.profile == nil then
                        decision = "invalid_profile"
                        return nil
                    end
                else
                    currentProfile = claim.initial
                end
                local nextRecord
                nextRecord, decision = Policy.acquire(current, claim.token, clock(), api.leaseSeconds, claim.expected)
                if not nextRecord then
                    return nil
                end
                nextRecord.profile = currentProfile
                local userIds, metadata = attributes(info, userId)
                return nextRecord, userIds, metadata
            end)
            if not ok then
                local verified, value = read(store, key)
                local checked = verified and value ~= nil and Policy.copyRecord(value)
                if verified and value ~= nil and (not checked or not normalize(checked.profile)) then
                    clearClaim(userId)
                    return nil, result(false, "invalid_record", nil, false)
                end
                if checked and checked.session
                    and checked.session.token == claim.token and checked.generation == claim.expected + 1 then
                    record, ok = checked, true
                end
            end
            if ok then
                clearClaim(userId)
                if record == nil then
                    return nil, result(false, decision or "claim_cancelled", nil, false)
                end
                record = Policy.copyRecord(record)
                if not record then
                    return nil, result(false, "invalid_record", nil, false)
                end
                local profile = normalize(record.profile)
                if not profile or not record.session or record.session.token ~= claim.token then
                    return nil, result(false, "claim_lost", nil, false)
                end
                local session = { userId = userId, token = claim.token, expectedGeneration = claim.expected,
                    revision = record.revision, expiresAt = record.session.expiresAt, state = "active" }
                contexts[session] = { pending = nil }
                adopt(session, record)
                if api.status(session) ~= "active" then
                    return nil, lose(session, "claim_expired")
                end
                admitted[userId] = session
                return profile, result(true, "acquired", session, false)
            end
            if attempt < attempts then
                wait(attempt * retryDelay)
            end
        end

        return nil, result(false, "claim_ambiguous", nil, true)
    end

    function api.load(userId)
        if type(userId) ~= "number" or userId % 1 ~= 0 or userId == math.huge or userId == -math.huge then
            return nil, result(false, "invalid_user", nil, false)
        end
        if loading[userId] then
            return nil, result(false, "load_in_progress", nil, true)
        end
        if not claims[userId] and claimCount + loadingCount >= maxPendingClaims then
            return nil, result(false, "claim_capacity", nil, true)
        end
        loading[userId] = true
        loadingCount = loadingCount + 1
        local ok, profile, outcome = pcall(load, userId)
        loading[userId] = nil
        loadingCount = loadingCount - 1
        if not ok then
            return nil, result(false, "load_error", nil, true)
        end
        return profile, outcome
    end

    function api.prepare(userId, profile, session, final)
        local context = contexts[session]
        if not context then
            return nil, result(false, "invalid_session", session, false)
        end
        if session.userId ~= userId then
            return nil, lose(session, "invalid_session")
        end
        if context.pending then
            return nil, result(false, "operation_pending", session, true)
        end
        local state = api.status(session)
        if state ~= "active" and state ~= "paused" then
            return nil, result(false, "session_" .. state, session, false)
        end
        local snapshot = type(profile) == "table" and normalize(profile)
        if not snapshot then
            return nil, lose(session, "invalid_profile")
        end
        local operation = { id = guid(), final = final == true }
        operations[operation] = { userId = userId, key = "u" .. userId, token = session.token,
            expectedRevision = session.revision, id = operation.id, snapshot = snapshot,
            final = operation.final, session = session }
        context.pending = operation
        if operation.final then
            session.state = "closing"
        end
        return operation, result(true, "prepared", session, false)
    end

    function api.commit(operation)
        local op = operations[operation]
        if not op then
            return result(false, "invalid_operation", nil, false)
        end
        if op.completed then
            return op.completed
        end
        local session = op.session
        local decision
        local ok, record = pcall(store.UpdateAsync, store, op.key, function(current, info)

            if type(current) ~= "table" or not normalize(current.profile) or current.profile == nil then
                decision = "invalid_profile"
                return nil
            end
            local nextRecord
            local now = clock()
            nextRecord, decision = Policy.write(current, op.token, op.expectedRevision, op.id, op.snapshot, now, api.leaseSeconds)
            if not nextRecord then
                return nil
            end
            if op.final and decision ~= "already_applied" then
                nextRecord, decision = Policy.release(nextRecord, op.token, now)
                if not nextRecord then
                    return nil
                end
                decision = "final_written"
            end
            local userIds, metadata = attributes(info, op.userId)
            return nextRecord, userIds, metadata
        end)
        if not ok then

            local verified, value = read(store, op.key)
            local checked = verified and value ~= nil and Policy.copyRecord(value)
            if verified and value ~= nil and (not checked or not normalize(checked.profile)) then
                contexts[session].pending = nil
                op.completed = lose(session, "invalid_record")
                return op.completed
            end
            if checked and checked.lastWrite
                and checked.lastWrite.token == op.token and checked.lastWrite.operationId == op.id then
                record, ok, decision = checked, true, "already_applied"
            end
        end
        if not ok then
            api.status(session)
            return result(false, "commit_ambiguous", session, true)
        end
        local outcome
        if record == nil then
            outcome = lose(session, decision or "write_cancelled")
        else
            record = Policy.copyRecord(record)
            local confirmed = record and normalize(record.profile) and record.lastWrite
                and record.lastWrite.token == op.token and record.lastWrite.operationId == op.id
            if not confirmed then
                outcome = lose(session, "unconfirmed_write")
            else
                if op.final then
                    session.revision = record.revision
                    session.state = "released"
                    if admitted[session.userId] == session then
                        admitted[session.userId] = nil
                    end
                else
                    adopt(session, record)
                end
                outcome = result(true, decision or "written", session, false)
            end
        end
        contexts[session].pending = nil
        op.completed = outcome
        return outcome
    end

    return api
end

function Data.selftest()
    local tick, serial = 0, 0
    local isolated = Data.new({ mode = "memory", clock = function() return tick end,
        guid = function()
            serial = serial + 1
            return "selftest-" .. serial
        end,
        wait = function() end, readOptions = { UseCache = false } })
    local profile, loaded = isolated.load(1)
    assert(loaded.ok and profile.coins == 0, "fresh profile admission")
    profile.coins, profile.inventory.test_item = 40, true
    local op = assert(isolated.prepare(1, profile, loaded.session, true), "prepare final")
    assert(isolated.commit(op).ok and isolated.status(loaded.session) == "released", "atomic final release")
    profile.coins, profile.inventory.test_item = 0, false
    tick = 1
    local reloaded, admittedResult = isolated.load(1)
    assert(admittedResult.ok and reloaded.coins == 40 and reloaded.inventory.test_item, "roundtrip isolation")
    return "Data selftest OK"
end

return Data
