-- Deterministic virtual-time scheduler, adapted from the source lifecycle harness.
local Scheduler = {}
function Scheduler.new()
    local s = { now = 0, jobs = {}, sequence = 0 }
    function s.spawn(fn)
        s.sequence = s.sequence + 1
        s.jobs[#s.jobs + 1] = { thread = coroutine.create(fn), at = s.now, order = s.sequence }
    end
    function s.wait(seconds) return coroutine.yield(seconds or 0.1) end
    function s.run(untilTime)
        assert(untilTime >= s.now, "virtual time cannot go backwards")
        local steps = 0
        while #s.jobs > 0 do
            table.sort(s.jobs, function(a, b)
                return a.at < b.at or (a.at == b.at and a.order < b.order)
            end)
            local job = s.jobs[1]
            if job.at > untilTime then break end
            table.remove(s.jobs, 1)
            s.now = job.at
            local ok, delay = coroutine.resume(job.thread)
            assert(ok, tostring(delay))
            if coroutine.status(job.thread) ~= "dead" then
                assert(delay == nil or (type(delay) == "number" and delay == delay
                    and delay >= 0 and delay < math.huge), "invalid wait")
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
return Scheduler
