-- Run from the kit root; loads the shipped modules, no Roblox connection.


local Lifecycle = dofile("skills/roblox-datastore-sessions/scripts/SaveLifecycle.luau")
local function scheduler()
    local s = { now = 0, jobs = {} }
    function s.spawn(fn)
        s.jobs[#s.jobs + 1] = { thread = coroutine.create(fn), at = s.now }
    end
    function s.wait(seconds) return coroutine.yield(seconds or 0.1) end
    function s.run(untilTime)
        local steps = 0
        while #s.jobs > 0 do
            table.sort(s.jobs, function(a, b) return a.at < b.at end)
            local job = s.jobs[1]
            if job.at > untilTime then break end
            table.remove(s.jobs, 1)
            s.now = job.at
            local ok, delay = coroutine.resume(job.thread)
            assert(ok, tostring(delay))
            if coroutine.status(job.thread) ~= "dead" then
                job.at = s.now + math.max(delay or 0.1, 0.001)
                s.jobs[#s.jobs + 1] = job
            end
            steps = steps + 1
            assert(steps < 10000, "scheduler did not settle")
        end
        s.now = untilTime
    end
    return s
end
local function setup(write, config)
    local s, logs = scheduler(), {}
    local options = { clock = function() return s.now end, wait = s.wait, spawn = s.spawn,
        log = function(id, status) logs[#logs + 1] = { id, status } end }
    for k, v in pairs(config or {}) do options[k] = v end
    local q = Lifecycle.new(function(id, snapshot) return write(s, id, snapshot) end, options)
    return s, q, logs
end

do
    local recovered, calls = false, 0
    local s, q = setup(function(clock)
        calls = calls + 1
        clock.wait(0.2)
        return recovered
    end)
    q:queue(77, { coins = 42 }); s.run(4)
    assert(q.records[77] and not q.records[77].busy, "failed departure was discarded")
    recovered = true
    local result
    s.spawn(function() result = q:drain(5) end); s.run(10)
    assert(result == true and calls == 4 and q.records[77] == nil, "close must retry absent player")
end

do
    local s, q, logs = setup(function(clock) clock.wait(20); return true end, { timeout = 3 })
    q:queue(88, { coins = 8 }); s.run(0.1)
    local admitted, drained
    s.spawn(function() admitted = q:awaitClear(88, 2) end)
    s.spawn(function() drained = q:drain(2) end)
    s.run(4)
    assert(admitted == false and drained == false, "timeout must not report success")
    assert(q.records[88] and q.records[88].busy, "in-flight barrier must survive timeout")
    s.run(21)
    assert(q.records[88] == nil, "acknowledged late success must release barrier")
    local sawLate = false
    for _, entry in ipairs(logs) do if entry[2] == "saved_after_deadline" then sawLate = true end end
    assert(sawLate, "late completion must be explicit")
end

do
    local s, q = setup(function() return false end, { maxPending = 1 })
    assert(q:queue(1, { coins = 1 }))
    assert(q:queue(2, { coins = 2 }) == nil, "capacity must be enforced")
    assert(q:queue(1, { coins = 3 }), "existing record must accept latest snapshot")
    s.run(4)
    assert(q.records[1].snapshot.coins == 3 and q.records[2] == nil, "bounded latest snapshot")
end
print("PASS: exit retry/recovery, absent-player close, suspended write timeout, late acknowledgment, bounded queue")
