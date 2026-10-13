# Read the output correctly

The script follows a deterministic reference player: three extra taps per action,
waits through each action plus a short delay, buys the most expensive affordable
upgrade, and resets as soon as eligible. It stops at completion or the virtual horizon.
An all-pass run is a comparison; baseline targets are checked on the no-pass run.
Curve discontinuities are checked for both runs.

Print cumulative times and also the interval between successive milestones. Distinguish
"second reset elapsed time" from "time spent after first reset". Content completion
means the catalog's final earned upgrade in the final zone, not all possible player goals.

Never replace assertions with a pretty table. Never make a failed target pass by silently
changing the target. Record the design decision if targets themselves change. The tests
check pure arithmetic, isolation and acceptance times; no rendering or physics occur.

The offline-income function caps elapsed time using an example game rule and rewards
from the departure profile; it does not simulate upgrades while absent. Entitlements,
clock and validated profile are supplied by the authoritative server. The paid reset
example is a pure effect only; it cannot be invoked by a client without a durable receipt.
