# Receipt serialization boundary

```lua
local decisions = {
    granted = Enum.ProductPurchaseDecision.PurchaseGranted,
    notProcessed = Enum.ProductPurchaseDecision.NotProcessedYet,
}
-- adapter is Monetization.new with these decisions and injected server dependencies.
marketplace.ProcessReceipt = function(receipt)
    local ok, decision = pcall(adapter.processReceipt, receipt)
    return ok and decision or decisions.notProcessed
end
```

Use a durable profile restored by a confirmed session load. `receipts` is a map of
PurchaseId to true in this template; migrate other schemas explicitly. An in-memory
marker alone is insufficient. API decision names and receipt semantics are described
**as of 2026-10** in [developer products](https://create.roblox.com/docs/production/monetization/developer-products).

The candidate-copy strategy applies the grant once outside the DataStore transform.
It persists both candidate and receipt through one fixed Data operation. The live
profile remains unchanged until persistence succeeds; failed/ambiguous saves expose
no benefit and retain the same operation for retries. Do not prune receipt IDs here.

`setBlocked(userId, true)` must block **all** mutations and other saves of that profile,
not just purchase remotes. Store the pending receipt input in the profile owner's job
queue so it can retry while the player is present and drain before a final save. Do
not capture a departure snapshot before a pending grant resolves; it would omit it.
After a retryable failure, keep the original grant snapshot. After terminal ownership
loss, quarantine the pending job and end admission; a new server can load the durable
profile and let Roblox redeliver the receipt. Never retry a lost session with a newly
created operation or acknowledge an unconfirmed grant.

The bundled adapter retains pending jobs when `forget` clears the pass cache; its
false return means the caller must still own/drain that pending receipt. It is not a
complete game shutdown controller. Integrating receipts with heartbeat, departure
and the save lifecycle remains a required game-level test.

Pass ownership lookup failures are not cached. Confirmed false values are cached for
the session; invalidate on a server-side purchase-finished event and re-query. For
refund/revocation support choose a bounded revalidation policy. Never call an ownership
update from a client-provided claim. One-time bonus markers and the bonus itself must
be saved atomically; the template's pass cache alone does not implement that bonus.
