-- Generalized template; headless Lua 5.1 logic with explicit adapters.

local SaveLifecycle = {}
SaveLifecycle.__index = SaveLifecycle

local function normalize(result)
	if type(result) == "table" then
		return result
	end
	return { ok = result == true, code = result == true and "saved" or "attempt_failed", retryable = result ~= true }
end

function SaveLifecycle.new(write, options)
	local self = setmetatable({}, SaveLifecycle)
	self.write, self.prepare, self.onResult = write, options.prepare, options.onResult
	self.clock, self.wait, self.spawn, self.log = options.clock, options.wait, options.spawn, options.log
	self.timeout, self.maxAttempts, self.maxPending = options.timeout or 25, options.maxAttempts or 3, options.maxPending or 256
	self.records = {}
	return self
end

function SaveLifecycle:_notify(userId, result, session)
	if self.onResult then
		local ok = pcall(self.onResult, userId, result, session)
		if not ok then
			self.log(userId, "result_handler_failed")
		end
	end
end

function SaveLifecycle:_start(userId, record)
	if record.busy or not record.pending then
		return
	end
	record.busy = true
	self.spawn(function()
		local deadline, attempts = self.clock() + self.timeout, 0
		while record.pending and attempts < self.maxAttempts and self.clock() < deadline do
			if not record.inFlight then
				record.inFlight = { sequence = record.sequence, snapshot = record.snapshot, session = record.session, final = record.final }
			end
			local job, result = record.inFlight, nil
			attempts = attempts + 1
			if self.prepare and not job.operation then
				local ok, operation, prepared = pcall(self.prepare, userId, job.snapshot, job.session, job.final)
				if ok and operation then
					job.operation = operation
				else
					result = ok and normalize(prepared) or { ok = false, code = "prepare_exception", retryable = true }
				end
			end
			if not result then
				local ok, committed = pcall(self.write, userId, job.snapshot, job.session, job.operation)
				result = ok and normalize(committed) or { ok = false, code = "commit_exception", retryable = true }
			end
			record.lastResult = result
			self:_notify(userId, result, job.session)
			if result.ok then
				record.saved = job.sequence
				record.inFlight = nil
				local status = "saved"
				if self.clock() >= deadline then
					status = "saved_after_deadline"
				end
				self.log(userId, status)
				if job.final or record.sequence == job.sequence then
					record.pending = false
				end
			elseif result.terminal or result.retryable == false then
				record.terminal = result
				self.failed = true
				record.pending = false
				self.log(userId, "terminal:" .. tostring(result.code))
			else
				self.log(userId, "attempt_failed")
			end
			if record.pending and attempts < self.maxAttempts and self.clock() < deadline then
				self.wait(math.min(1, deadline - self.clock()))
			end
		end
		record.busy = false
		if record.pending then
			local status = "pending_attempts"
			if self.clock() >= deadline then
				status = "pending_deadline"
			end
			self.log(userId, status)
		else
			self.records[userId] = nil
		end
	end)
end

function SaveLifecycle:queue(userId, snapshot, session, final)
	local record = self.records[userId]
	if record then
		if record.session ~= session then
			self.log(userId, "context_conflict")
			return nil, "context_conflict"
		end
		if record.final then
			self:_start(userId, record)
			return { record = record, sequence = record.sequence }
		end
	else
		local count = 0
		for _ in pairs(self.records) do
			count = count + 1
		end
		if count >= self.maxPending then
			self.failed = true
			self.log(userId, "queue_full")
			return nil, "queue_full"
		end
		record = { sequence = 0, saved = 0, pending = false, busy = false, session = session }
		self.records[userId] = record
	end
	record.sequence = record.sequence + 1
	record.snapshot, record.final, record.pending = snapshot, final == true, true
	local ticket = { record = record, sequence = record.sequence }
	self:_start(userId, record)
	return ticket
end

function SaveLifecycle:awaitTicket(ticket, seconds)
	if not ticket then
		return false, "queue_rejected"
	end
	local deadline = self.clock() + seconds
	while self.clock() < deadline do
		if ticket.record.saved >= ticket.sequence then
			return true, "saved"
		elseif ticket.record.terminal then
			return false, ticket.record.terminal.code
		elseif not ticket.record.busy then
			return false, "pending_attempts"
		end
		self.wait(0.1)
	end
	return false, "deadline"
end

function SaveLifecycle:awaitClear(userId, seconds)
	local record = self.records[userId]
	if record then
		self:_start(userId, record)
	end
	local deadline = self.clock() + seconds
	while self.clock() < deadline do
		if not self.records[userId] then
			return true
		end
		self.wait(0.1)
	end
	self.log(userId, "reentry_blocked_pending")
	return false
end

function SaveLifecycle:drain(seconds)
	local tracked = {}
	for userId, record in pairs(self.records) do
		tracked[#tracked + 1] = record
		self:_start(userId, record)
	end
	local deadline = self.clock() + seconds
	while self.clock() < deadline do
		if next(self.records) == nil then
			for _, record in ipairs(tracked) do
				if record.terminal then
					return false
				end
			end
			return not self.failed
		end
		self.wait(0.1)
	end
	for userId in pairs(self.records) do
		self.log(userId, "shutdown_pending_deadline")
	end
	return false
end

return SaveLifecycle
