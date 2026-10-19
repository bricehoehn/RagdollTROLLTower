---
name: emulator-off-after-tests
description: Turn Studio's device emulator off (StopSimulationAsync) as soon as a phone / device test is done; Brice doesn't want it left on his screen
metadata:
  type: feedback
  verified: 2026-10-12
---

When a test used Studio's device emulator (StudioDeviceSimulatorService: phone sizes, "HD 1080"...), turn it off
right after the test with `StudioDeviceSimulatorService:StopSimulationAsync()` in Edit (setters fail during Play:
stop Play first if it's a session you started). Check: `workspace.CurrentCamera.ViewportSize` goes back to his
window size.
Brice, 2026-10-12 (screenshot of the emulator bar showing "HD 1080" in his Blocky Wheels Studio): "when done using
emulators for testing remove it from my screen so i dont have to see it".

**Why:** he works in those Studio windows himself; a leftover emulator bar and resized viewport get in his way.

**How to apply:** every game, every Studio window you emulated in; part of the test cleanup (with Dev attributes,
camera back to Custom). Related: [[no-obby-bot-tests]].
