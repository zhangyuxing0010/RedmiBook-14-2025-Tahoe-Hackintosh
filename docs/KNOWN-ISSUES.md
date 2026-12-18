# Known issues on this machine

These are hardware trust-root, DRM or driver limits, not configuration mistakes. They were each verified with logs before being written down.

## Internal microphone — works, but the DMA allocation can fail on long uptime

The built-in mics are PDM digital microphones wired to the Intel Smart Sound DSP, not to the ALC256 codec ADC. Windows shows them as `INTELAUDIO\...&VEN_8086&DEV_AE20&SUBSYS_1D722413` = "Intel Smart Sound Technology for Digital Microphone" (`IntcDMic`), so AppleALC layouts cannot drive them (there is no analog mic on the codec).

The machine-specific `HP250Dmic.kext` (`com.tarekwasfy.HP250Dmic`, built from TGLDmic/LatSOFAudio) publishes `HP 250 G10 Internal Microphone` and does work — after a clean boot, recording succeeds.

Failure mode: the DSP ring buffer must be physically contiguous and below 4 GB. After long uptime that allocation can fail:

```
BootResult = "FAIL DMA alloc (<4GB contiguous) (0x00000000)"
HP250Dmic: kernel start failed 0xe00002c0   (kIOReturnNoDevice)
```

The device remains listed, so apps see a microphone, but starting it fails and Voice Memos records 0 seconds. **A reboot restores it.** Reducing `framebuffer-stolenmem` was considered as a way to free low memory but not applied.

Earlier experiments with TGLDmic on this board (SOF boot, SRST non-latching, capture IPC completes but no data) are reported in `labrouss/TGLDmic` PR #2.

## CPU performance — macOS only gets the "normal mode" power profile

Measured: macOS runs at the EC default ("normal") mode, ~26–28 W package under all-core load, Geekbench 6 ≈ 1200 single / 5500 multi. On the same machine Windows in 狂暴 (performance) mode gets ≈ 2500 / 11000.

Everything on the MSR side is fine — `PKG_POWER_LIMIT` is 70 W/115 W, turbo ratios allow 4.9/4.7 GHz, HWP request max is 4.9 GHz, turbo is not disabled. The boost is applied on Windows by Xiaomi's EC service plus the Intel DPTF driver (ACPI device `IETM`), which macOS does not have. What was tried:

- `WMID.WMAA(0xFB00, 0x0800, mode)` — EC state changes but TDP does not (DPTF is what applies it).
- Switching to 狂暴 in Windows and warm-rebooting into macOS — the EC state is cleared.
- `CpuTopologyRebuild.kext` / `ProvideCurrentCpuInfo` — hangs boot or lowers scores.
- Writing HWP MSRs — not writable (one attempt crashed the kernel).

Full write-up: [CPU-PERFORMANCE.md](CPU-PERFORMANCE.md). Conclusion: macOS stays at normal-mode performance; performance mode is Windows-only unless someone implements the DPTF/EC layer.

## Official WhateverXe 0.9.0 — black screen on A7AA

Official 0.8.3 boots framebuffer-only (19 MB, no Metal); official 0.9.0 + Graphics 0.4.6 shows the Apple logo and then a black screen. Only the `jkbuha/WhateverXe` `xps-unified` build (0.8.3 + RPL-P/ADL-H eDP patches) + `-wex-edp-keep` + Graphics 0.4.4 gives Metal on this panel. Reported in [WhateverXe#357](https://github.com/b00t0x/WhateverXe/issues/357) (follow-up to [#103](https://github.com/b00t0x/WhateverXe/issues/103)).

## Apple Music streaming — workaround required

Local files play, Safari plays, but Apple Music streaming fails with:

```
[com.apple.coremedia:DRM] Key request data generation FAILED
AVFoundationErrorDomain -11800 status -15842
ICSecureKeyDeliveryRequestOperation: [SKD] Failed to generate server playback context data (ICError -7101)
```

On Tahoe the failure is caused by AppleGVA advertising a hardware key-exchange path (`flow_KE1`) through the TGL VA driver, which cannot complete without the media engine (`-disablegfxfirmware`). **Fix:** start Music with the TGL VA driver bundle hidden — see [APPLE-MUSIC-DRM.md](APPLE-MUSIC-DRM.md). Network was ruled out.

## Fingerprint — FPC sensor, no macOS support

USB device: `FPC Sensor Controller L:0001 FW:021.26.2.056`, vendor `10A5`, product `9201`.

macOS has no generic fingerprint API. Touch ID on real Macs goes through the Secure Enclave (T1/T2/SEP) since the very first Touch Bar Mac (2016, T1), so there is no path to hand an FPC result to login/unlock. A kext could read the sensor, but nothing in macOS would trust it.

## iPhone Mirroring — requires Apple silicon or T2

`iPhone Mirroring.app` fails at authentication (`ScreenSharingKit.RemoteAuthenticationError Code=4` on Tahoe; Code=3 on Sequoia) because there is no Secure Enclave to attest the pairing. Third-party mirroring (Wormhole, BLE-HID attempts) is also blocked: Wormhole needs Bluetooth peripheral mode, and macOS CoreBluetooth refuses to publish the HID service UUID (`The specified UUID is not allowed for this operation.`). Not fixable by SMBIOS spoofing.

## GPU hangs and shutdown stalls

- `GPURestartSkipped` / GPU reset loop after a few hours of uptime can freeze WindowServer; a reboot recovers. Related upstream reports: WhateverXe #126 / #137 / #159.
- Shutdown: `SSDT-PTSWAK` plus the `_PTS`/`_WAK` renames are applied and verified against this machine's DSDT, but the machine often stays powered with a black screen. `pmset` records `SMC shutdown cause: 5: Software initiated shutdown`; the shutdown stall shows WindowServer blocked in the display-mode change:

```
CGXShutdownDisplays -> MPSelectMode -> IOFBSetDisplayModeAndDepth
  -> IOGraphicsFamily -> IOAcceleratorFamily2 -> AppleIntelTGLGraphics
```

Long-press the power button to finish shutting down.

## 120 Hz refresh rate

The panel is 2880×1800 @ 120 Hz capable but the machine runs at 60 Hz. Selecting 120 Hz on Sequoia produced a black screen (the setting is stored in `~/Library/Preferences/ByHost/com.apple.windowserver.*.plist` and `/Library/Preferences/com.apple.windowserver.plist`; delete both to recover). Not retested on Tahoe.

## Touchpad

Goodix I2C HID. GPIO/APIC interrupt mode drops touches ("断触") on this board, so the build uses `-vi2c-force-polling`. Polling is stable but may feel slightly less smooth.

## Camera

Works once Metal is available. Photo Booth preview is a `CAMetalLayer`; without Metal it is black and the shutter cannot save.
