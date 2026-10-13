# Capture a falsifiable input result

Example commands, with a selected pre-existing emulator and output directory:

```sh
sh skills/roblox-mobile-touch-qa/scripts/device.sh size
sh skills/roblox-mobile-touch-qa/scripts/device.sh shot artifacts/before.png
sh skills/roblox-mobile-touch-qa/scripts/device.sh tap 400 200
sh skills/roblox-mobile-touch-qa/scripts/device.sh hold 200 250 260 250 1000
sh skills/roblox-mobile-touch-qa/scripts/device.sh shot artifacts/after.png
sh skills/roblox-mobile-touch-qa/scripts/device.sh rec artifacts/input.mp4 10
sh skills/roblox-mobile-touch-qa/scripts/device.sh frames > artifacts/frame-stats.txt
```

Coordinates are demonstration values, not targets for any particular screen. Measure
actual resolution, scaling, orientation and target bounds before sending input.
Recordings occupy the foreground command while capturing; issue input from a separate
terminal during recording. The owned remote recording is removed after pull or failure.

`dumpsys gfxinfo` reports Android UI rendering statistics exposed for that package.
It may not describe the Roblox engine's entire render loop. Do not convert its output
into an unsupported game FPS claim. Attach the raw output and identify the observed
scene, window and activity. A launcher screenshot cannot validate the Roblox app.

Record: setup/build, foreground package/activity, initial state, action coordinates,
duration, expected game result, observed result and artifact paths. A blocked app launch,
login requirement or unsupported graphics environment remains `Unverified` for gameplay.
Multi-touch needs a separately authorized tool/device and scenario; this kit supplies
no multi-touch injector.
