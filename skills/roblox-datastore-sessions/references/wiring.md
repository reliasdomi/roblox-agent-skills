# Adapter and lifecycle integration

`Data` returns a factory, not an automatically initialized service. Construct it once in
server bootstrap. No Roblox services are obtained while loading the template.

```lua
local options = Instance.new("DataStoreGetOptions")
options.UseCache = false
local data = Data.new({
    store = game:GetService("DataStoreService"):GetDataStore(Defaults.STORE),
    defaults = Defaults.DEFAULT_PROFILE,
    clock = function() return DateTime.now().UnixTimestampMillis / 1000 end,
    guid = function() return game:GetService("HttpService"):GenerateGUID(false) end,
    wait = task.wait,
    readOptions = options,
})
local lifecycle = SaveLifecycle.new(function(_, _, _, operation)
    return data.commit(operation)
end, {
    prepare = data.prepare,
    clock = os.clock, wait = task.wait, spawn = task.spawn,
    log = function(userId, status) print("[Save]", userId, status) end,
})
```

UTC is used for shared lease expiry. Monotonic time is used for local retry/deadline
windows. Generate IDs outside callback evaluation. Durations in the template are
example configuration, not platform guarantees.

## Wiring order

1. Track `closing`, departures, loads in flight, admitted profiles/sessions and final tickets.
2. On join, check `closing`, await the old worker's `awaitClear`, then recheck closing
   and player presence because the wait yielded. Register load-in-flight before calling load.
3. Clear that marker after load. Admit only a successful active session. If the player left
   or shutdown started during the load, queue its deep snapshot as final instead of admitting.
4. On every request check active ownership, player presence, departure and closing flags.
5. Periodically queue snapshots for active **and paused** sessions, including clean/idle
   profiles. Check `data.status` regularly; suspend gameplay when the state is not active.
6. On leave, mark departure before capture/yield; reuse an existing final ticket. The
   worker owns its snapshot/session independently of the Player object. Clean player maps
   after waiting without discarding pending workers.
7. In `game:BindToClose`, set closing immediately, capture all admitted final snapshots,
   wait for loads in flight within one local deadline, then drain using the remaining time.
   An unfinished admission or drain is a reported failure. An expired deadline does not
   cancel a suspended platform write.

```lua
local snapshot, valid = SessionPolicy.copyProfile(profile)
assert(valid, "profile cannot be snapshotted")
local ticket, reason = lifecycle:queue(userId, snapshot, session, final)
```

`SaveLifecycle:queue` takes ownership of the supplied snapshot; it does not copy it.
Never pass the mutable gameplay profile. Do not mix currencies, purchase grants and
save workers without one serialized owner per profile. The receipt adapter describes
how to pause that owner while a grant is pending.

## Template limits

The envelope has `policyVersion`, `profile`, `revision`, `generation`, optional
`session` and optional `lastWrite`. `lastWrite` confirms the most recent operation;
retain its pending object until confirmation before starting another write. No
historical operation journal is implied. Do not reset generations or reuse tokens.

The generic normalizer does not deeply validate application-specific schemas, prune
old receipts, migrate versions or enforce gameplay maxima. Add those rules explicitly;
never silently delete receipt identities needed for deduplication. Live tests must
cover conflicting servers, rejoin, failure after commit, departure during admission,
idle renewal, shutdown and metadata preservation in a dedicated test environment.
