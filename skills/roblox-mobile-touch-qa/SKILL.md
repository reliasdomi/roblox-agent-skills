---
name: roblox-mobile-touch-qa
description: "Drive single-touch Android emulator QA with adb taps, drags, captures, recordings and frame stats; use to collect device-input evidence distinct from Studio simulation."
---
# Android touch QA

## When to use
Use when an Android emulator is already available and the task authorizes operating it. The kit installs neither an SDK nor the Roblox app.

## Rules
- Select an emulator serial explicitly; never accidentally drive an attached physical phone. The helper accepts only emulator serials.
- Label evidence `Android emulator`, including image/API level, resolution, app version, game build and timestamp. It is not physical-device evidence.
- `adb shell input` provides one touch path. A stationary swipe approximates a hold; it does not prove multi-touch, two-finger gestures or joystick-plus-jump.
- Booting the Android launcher proves emulator/control plumbing only. Confirm the foreground Roblox app and an observable game-state change before reporting in-app touch success.
- UI screenshots establish visual state; tap/drag plus postcondition establishes input. Record before/after and distinguish a sent command from accepted input.

## Procedure
1. Set `ANDROID_HOME`, `QA_AVD` and `ANDROID_SERIAL` for a pre-existing emulator. Use [device.sh](scripts/device.sh) `boot`; it waits for boot completion within a bounded loop.
2. Run `ready`, `foreground` and `size`. Launch a user-supplied test-place link only after authorization; never embed identifiers in shared artifacts.
3. Tap a measured target, drag/hold through a scroll/joystick scenario, and assert the game result. Capture with `shot` and `rec`.
4. Collect `frames` for the selected package. Read [evidence.md](references/evidence.md) before interpreting Android frame statistics.
5. Exercise small landscape/portrait layouts, safe insets, menus, disabled controls and respawn/reopen. Mark unavailable cases separately.

## How to verify
`sh -n` checks helper syntax. Source executions verified boot, tap, drag, screenshot and recording on an emulator **showing the Android launcher**. Repeating these inside Roblox with a recorded game-state change is a separate required check.

## Verification status
- **Verified**: source helper boot/tap/drag/screenshot/recording on the Android launcher.
- **Automated only**: generalized helper argument/refusal checks and shell syntax.
- **Unverified**: Roblox running and accepting adb input inside the emulator, multi-touch, physical-device performance and generalized helper against a real emulator.
