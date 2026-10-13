-- Run from the kit root; loads the shipped modules, no Roblox connection.

local Lifecycle = dofile("skills/roblox-datastore-sessions/scripts/SaveLifecycle.luau")
local function scheduler()
    local s = { now = 0, jobs = {} }
    function s.spawn(fn) s.jobs[#s.jobs + 1] = { thread = coroutine.create(fn), at = s.now } end
    function s.wait(delay) return coroutine.yield(delay or 0.1) end
    function s.run(untilTime)
        local steps = 0
        while #s.jobs > 0 do
            table.sort(s.jobs, function(a, b) return a.at < b.at end)
            local job = s.jobs[1]
            if job.at > untilTime then break end
            table.remove(s.jobs, 1); s.now = job.at
            local ok, delay = coroutine.resume(job.thread)
            assert(ok, tostring(delay))
            if coroutine.status(job.thread) ~= "dead" then
                job.at = s.now + math.max(delay or 0.1, 0.001)
                s.jobs[#s.jobs + 1] = job
            end
            steps = steps + 1; assert(steps < 10000, "scheduler did not settle")
        end
        s.now = untilTime
    end
    return s
end
local function options(s)
    return { clock = function() return s.now end, wait = s.wait, spawn = s.spawn,
        log = function() end }
end

do
    local s, session, prepared, calls = scheduler(), { revision = 0 }, {}, {}
    local opts = options(s); opts.maxAttempts = 1; opts.timeout = 1
    opts.prepare = function(_, snapshot, context, final)
        assert(context == session)
        local op = { id = #prepared + 1, revision = context.revision, coins = snapshot.coins, final = final }
        prepared[#prepared + 1] = op
        return op, { ok = true }
    end
    local acknowledge = false
    local q = Lifecycle.new(function(_, _, context, op)
        calls[#calls + 1] = op
        if op.id == 1 and not acknowledge then
            return { ok = false, code = "ambiguous", retryable = true }
        end
        context.revision = op.revision + 1
        if op.final then context.state = "released" end
        return { ok = true, code = "saved" }
    end, opts)
    q:queue(1, { coins = 10 }, session, false); s.run(1)
    local initial = prepared[1]
    q:queue(1, { coins = 20 }, session, false); s.run(2)
    local finalTicket = q:queue(1, { coins = 30 }, session, true)
    q:queue(1, { coins = 999 }, session, false)
    local wrong, reason = q:queue(1, { coins = 0 }, {}, true)
    assert(wrong == nil and reason == "context_conflict")
    s.run(3)
    assert(#prepared == 1 and #calls == 3, "retry prepared a new operation")
    for _, op in ipairs(calls) do assert(op == initial and op.coins == 10 and op.revision == 0) end
    acknowledge = true
    q:queue(1, { coins = 999 }, session, false); s.run(4)
    assert(#prepared == 1, "maxAttempts1 must retain next snapshot for next batch")
    q:queue(1, { coins = 999 }, session, false); s.run(5)
    assert(#prepared == 2 and prepared[2].coins == 30 and prepared[2].revision == 1
        and prepared[2].final == true, "final snapshot or next confirmed revision changed")
    assert(session.state == "released" and finalTicket.record.saved == finalTicket.sequence)
    assert(q.records[1] == nil, "completed final must clear queue")
end

do
    local s, attempts, notifications = scheduler(), 0, 0
    local opts = options(s)
    opts.prepare = function() return {}, { ok = true } end
    opts.onResult = function(_, result) assert(result.code == "session_lost"); notifications = notifications + 1 end
    local q = Lifecycle.new(function()
        attempts = attempts + 1
        return { ok = false, code = "session_lost", terminal = true, retryable = false }
    end, opts)
    local ticket = q:queue(1, {}, {})
    local success, reason, drained
    s.spawn(function() success, reason = q:awaitTicket(ticket, 3) end)
    s.run(4)
    s.spawn(function() drained = q:drain(1) end); s.run(6)
    assert(attempts == 1 and notifications == 1 and success == false and reason == "session_lost")
    assert(drained == false and q.records[1] == nil, "terminal failure must not become successful close")
end

do
    local s, ops, stored = scheduler(), {}, {}
    local opts = options(s); opts.timeout = 1
    opts.prepare = function(id, snapshot, session, final)
        local op = { id = id, coins = snapshot.coins, final = final, session = session }
        ops[id] = op; return op, { ok = true }
    end
    local q = Lifecycle.new(function(id, _, _, op)
        if id == 1 then s.wait(5) end
        assert(op == ops[id], "in-flight identity changed")
        stored[id] = op.coins
        return { ok = true, code = "saved" }
    end, opts)
    local first = q:queue(1, { coins = 1 }, {}, true)
    q:queue(2, { coins = 2 }, {}, false)
    local success, reason
    s.spawn(function() success, reason = q:awaitTicket(first, 1) end)
    s.run(2)
    assert(stored[2] == 2 and stored[1] == nil and q.records[1].busy)
    assert(success == false and reason == "deadline")
    s.run(6); assert(stored[1] == 1 and q.records[1] == nil)
end

do
    local helpers = assert(loadfile("skills/roblox-datastore-sessions/scripts/test_sessions.lua"))("helpers")
    local Data, s, serial = helpers.Data, scheduler(), 0
    local data = Data.new({ mode = "memory", clock = function() return s.now end,
        wait = s.wait, readOptions = { UseCache = false },
        guid = function() serial = serial + 1; return "cycle-" .. serial end })
    local profile, admission = data.load(5)
    assert(admission.ok and data.status(admission.session) == "active")
    local opts = options(s); opts.prepare = data.prepare
    local q = Lifecycle.new(function(_, _, _, operation) return data.commit(operation) end, opts)
    profile.coins = 51
    for tick = 30, 300, 30 do
        s.run(tick)
        q:queue(5, profile, admission.session, false)
        s.run(tick + 0.1)
        assert(data.status(admission.session) == "active", "idle heartbeat lost real Data context")
    end
    local final = q:queue(5, profile, admission.session, true)
    s.run(301)
    assert(final.record.saved == final.sequence and data.status(admission.session) == "released")
    local restored, nextAdmission = data.load(5)
    assert(nextAdmission.ok and restored.coins == 51 and nextAdmission.session.token ~= admission.session.token,
        "final write/release must permit a new real Data admission")
end
print("PASS: fixed ambiguous operation, deferred final, terminal result, independent users, deadline, real Data idle renewal/final release")
