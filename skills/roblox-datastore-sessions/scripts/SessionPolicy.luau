-- Generalized template; headless Lua 5.1 logic with explicit adapters.


local Policy = {}
local MAX_INTEGER = 9007199254740991

local function finite(value)
    return type(value) == "number" and value == value
        and value ~= math.huge and value ~= -math.huge
end

local function integer(value)
    return finite(value) and value >= 0 and value <= MAX_INTEGER and value % 1 == 0
end

local function identifier(value)
    return type(value) == "string" and #value > 0
end

local function object(value, fields)
    if type(value) ~= "table" or getmetatable(value) ~= nil then
        return false
    end
    for key in pairs(value) do
        if not fields[key] then
            return false
        end
    end
    return true
end

local function cloneData(value, visiting, depth, budget)
    local kind = type(value)
    budget.count = budget.count + 1
    if budget.count > 10000 or depth > 64 then
        return nil, false
    end
    if kind == "string" or kind == "boolean" then
        return value, true
    elseif kind == "number" then
        return value, finite(value)
    elseif kind ~= "table" or getmetatable(value) ~= nil or visiting[value] then
        return nil, false
    end
    visiting[value] = true
    local copy, count, largest, keyKind = {}, 0, 0, nil
    for key, child in pairs(value) do
        local current = type(key)
        if current ~= "string" and not (current == "number" and integer(key) and key > 0) then
            visiting[value] = nil
            return nil, false
        end
        if keyKind and keyKind ~= current then
            visiting[value] = nil
            return nil, false
        end
        keyKind = current
        if current == "number" then
            count = count + 1
            largest = math.max(largest, key)
        end
        local cloned, valid = cloneData(child, visiting, depth + 1, budget)
        if not valid then
            visiting[value] = nil
            return nil, false
        end
        copy[key] = cloned
    end
    visiting[value] = nil
    if keyKind == "number" and count ~= largest then
        return nil, false
    end
    return copy, true
end

local function cloneProfile(profile)
    if type(profile) ~= "table" then
        return nil, false
    end
    return cloneData(profile, {}, 0, { count = 0 })
end

function Policy.copyProfile(profile)
    return cloneProfile(profile)
end

local function cloneRecord(record)
    if not object(record, { policyVersion = true, profile = true, revision = true, generation = true, session = true, lastWrite = true })
        or record.policyVersion ~= 1 or not integer(record.revision) or not integer(record.generation) then
        return nil
    end
    local profile, valid = cloneProfile(record.profile)
    if not valid then
        return nil
    end
    local result = { policyVersion = 1, profile = profile, revision = record.revision, generation = record.generation }
    if record.session ~= nil then
        local session = record.session
        if not object(session, { token = true, expiresAt = true })
            or not identifier(session.token) or not finite(session.expiresAt)
            or session.expiresAt < 0 or session.expiresAt > MAX_INTEGER then
            return nil
        end
        result.session = { token = session.token, expiresAt = session.expiresAt }
    end
    if record.lastWrite ~= nil then
        local write = record.lastWrite
        if not object(write, { token = true, operationId = true })
            or not identifier(write.token) or not identifier(write.operationId) then
            return nil
        end
        result.lastWrite = { token = write.token, operationId = write.operationId }
    end
    return result
end

function Policy.copyRecord(record)
    return cloneRecord(record)
end

local function validTime(now)
    return finite(now) and now >= 0 and now <= MAX_INTEGER
end

local function validLease(now, leaseSeconds)
    return validTime(now) and finite(leaseSeconds) and leaseSeconds > 0
        and now + leaseSeconds <= MAX_INTEGER and now + leaseSeconds > now
end

function Policy.acquire(record, token, now, leaseSeconds, expectedGeneration)
    if not identifier(token) or not validLease(now, leaseSeconds) or not integer(expectedGeneration) then
        return nil, "invalid_argument"
    end
    local result
    if record == nil then
        result = { policyVersion = 1, profile = {}, revision = 0, generation = 0 }
    else
        result = cloneRecord(record)
        if not result then
            return nil, "invalid_record"
        end
    end
    if result.session and result.session.token == token then
        if expectedGeneration == MAX_INTEGER or result.generation ~= expectedGeneration + 1 then
            return nil, "generation_conflict"
        elseif result.session.expiresAt <= now then
            return nil, "expired_token"
        end
        result.session.expiresAt = math.max(result.session.expiresAt, now + leaseSeconds)
        return result, "renewed"
    end
    if result.generation ~= expectedGeneration then
        return nil, "generation_conflict"
    elseif result.session and result.session.expiresAt > now then
        return nil, "busy"
    elseif result.generation == MAX_INTEGER then
        return nil, "generation_exhausted"
    end
    result.generation = result.generation + 1
    result.session = { token = token, expiresAt = now + leaseSeconds }
    return result, "acquired"
end

function Policy.write(record, token, expectedRevision, operationId, profile, now, leaseSeconds)
    local snapshot, valid = cloneProfile(profile)
    if not identifier(token) or not integer(expectedRevision) or not identifier(operationId)
        or not validLease(now, leaseSeconds) or not valid then
        return nil, "invalid_argument"
    end
    local result = cloneRecord(record)
    if not result then
        return nil, "invalid_record"
    end

    if result.lastWrite and result.lastWrite.token == token and result.lastWrite.operationId == operationId then
        return result, "already_applied"
    end
    if not result.session then
        return nil, "no_session"
    elseif result.session.token ~= token then
        return nil, "not_owner"
    elseif result.session.expiresAt <= now then
        return nil, "expired"
    elseif result.revision ~= expectedRevision then
        return nil, "revision_conflict"
    elseif result.revision == MAX_INTEGER then
        return nil, "revision_exhausted"
    end
    result.profile = snapshot
    result.revision = result.revision + 1
    result.lastWrite = { token = token, operationId = operationId }
    result.session.expiresAt = math.max(result.session.expiresAt, now + leaseSeconds)
    return result, "written"
end

function Policy.release(record, token, now)
    if not identifier(token) or not validTime(now) then
        return nil, "invalid_argument"
    end
    local result = cloneRecord(record)
    if not result then
        return nil, "invalid_record"
    end
    if not result.session then
        return nil, "no_session"
    elseif result.session.token ~= token then
        return nil, "not_owner"
    elseif result.session.expiresAt <= now then
        return nil, "expired"
    end
    result.session = nil
    return result, "released"
end

return Policy
