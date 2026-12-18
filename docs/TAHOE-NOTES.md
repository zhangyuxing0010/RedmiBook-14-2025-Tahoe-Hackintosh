# Tahoe notes (15.8.1 → 26.7.1 → 26.7.3)

This machine was upgraded **in place** from Sequoia 15.8.1 (24H32) to Tahoe 26.7.1 (25G241), then to **26.7.3 (25G342)**. Everything below was learned during those upgrades.

## 1. Reinstall WhateverXe Graphics after the upgrade

After the 15 → 26 upgrade, `/Library/Extensions` still had the old `AppleIntelTGL*` kexts but the Auxiliary Kernel Collection had been rebuilt for the new OS, so the framebuffer never started. Symptom with the patched WhateverXe enabled:

- Apple logo appears, then a **black screen**;
- or OpenCore halts with `Image Kexts\WhateverXe.kext\Contents\MacOS\WhateverXe is missing` if the kext folder is incomplete.

Fix: install `WhateverXe-Graphics-0.4.4.pkg` again on Tahoe (it rebuilds AuxKC), then reboot.

The later 26.7.1 → 26.7.3 update did **not** need this: after the update the jkbuha 0.8.3 kext loaded and Metal worked without reinstalling Graphics (AuxKC survived). Reinstalling remains the fallback whenever the display is black after an update.

## 2. Wi-Fi needs the Tahoe build

`ForbiddenItlwm` and `BTLEAdvFixup` are built per macOS family. A Sequoia build on Tahoe simply does not load (no Wi-Fi port at all). Use the `*-Tahoe.zip` assets and limit the config entries by kernel version:

```
ForbiddenItlwm.kext        MinKernel 24.0.0  MaxKernel 24.99.99
ForbiddenItlwm-Tahoe.kext  MinKernel 25.0.0  MaxKernel 25.99.99
BTLEAdvFixup.kext          MinKernel 21.0.0  MaxKernel 24.99.99
BTLEAdvFixup-Tahoe.kext    MinKernel 25.0.0  MaxKernel 25.99.99
```

## 3. Tahoe has no `AppleHDA.kext`

`ls /System/Library/Extensions | grep -i hda` shows only `AppleGFXHDA.kext`. Without AppleHDA there is no audio device at all. Install [SimpleHDA](https://github.com/laobamac/SimpleHDA) 1.0.1 (Tahoe build), placed **after** AppleALC, with `Kernel > Quirks > DisableLinkeditJettison = true`.

After that, `内建输出 / 内建输入` appear again and the ALC256 layout from `DeviceProperties` (`PciRoot(0x0)/Pci(0x1f,0x3)`, `layout-id = 14`) is used.

## 4. Official WhateverXe versions and A7AA

- Official **0.8.3** boots but stays framebuffer-only (19 MB, no Metal; `N97NativePreflight = No`, `ADLPFBTCUnavailable = Yes`).
- Official **0.9.0 + Graphics 0.4.6** gives a **black screen** after the Apple logo on this A7AA panel.
- `jkbuha/WhateverXe` `xps-unified` (0.8.3 + RPL-P/ADL-H eDP admission patches) + **Graphics 0.4.4** + `-wex-edp-keep` gives Metal 2 (1536 MB).

Reported upstream as [#103](https://github.com/b00t0x/WhateverXe/issues/103) and [#357](https://github.com/b00t0x/WhateverXe/issues/357).

## 5. Shutdown patch is applied, but the GPU driver stalls

`SSDT-PTSWAK.aml` plus these ACPI patches survive the upgrades (the DSDT byte patterns were verified against this machine's own dump), but they are **not enough**: shutdown still hangs in the GPU driver, see `docs/KNOWN-ISSUES.md`:

```
_PTS rename: Find 5F50545301 -> Replace 5A50545301   (Method, NotSerialized)
_WAK rename: Find 5F57414B09 -> Replace 5A57414B09   (Method, Serialized)
```

`_TTS` is absent in this DSDT, so no rename is needed.

## 6. Wi-Fi can be off after a reboot

If `en0` is up but unassociated (traffic goes over an iPhone USB tether), check:

```bash
networksetup -getairportpower en0
networksetup -setairportpower en0 on
```

## 7. Boot arguments that matter

- `-wex-edp-keep` — keep the patched WhateverXe's eDP handoff alive; without it the panel goes black.
- `-vi2c-force-polling` — the Goodix touchpad reports dropped touches in GPIO/APIC mode on this board; polling is stable.
- `-disablegfxfirmware` — required by WhateverXe; it leaves the media engine (ME) unloaded, so `AppleGVA` logs `ME not loaded` and Apple Music streaming needs the workaround in [APPLE-MUSIC-DRM.md](APPLE-MUSIC-DRM.md).

## 8. Xiaomi WMI hotkeys

The top-row Xiaomi keys (F6/F7/F8/F9 and the top-right Control Center key) are ACPI WMI events on device `WMID` (`PNP0C14`, `_UID MIFS`). They are decoded by a custom `WMIKeys.kext` plus `SSDT-REVF.aml`, and mapped to media/Siri/Control Center actions by a LaunchAgent. See [HOTKEYS.md](HOTKEYS.md).

## 9. CPU performance

macOS runs this CPU at the EC "normal mode" power profile (~26–28 W all-core) regardless of SMBIOS. Windows 狂暴 mode reaches roughly double the score. Details and everything that was tried are in [CPU-PERFORMANCE.md](CPU-PERFORMANCE.md).
