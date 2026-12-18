# RedmiBook 14 2025 (Core 5 220H) — macOS Tahoe 26.7.3 Hackintosh

OpenCore configuration for the **Xiaomi RedmiBook 14 2025 (2.8K)**, Intel **Core 5 220H** (Raptor Lake-H Refresh), with the **A7AA** Iris Xe iGPU, running **macOS Tahoe 26.7.3 (25G342)** with working **Metal 2**.

This repository documents what works, what does not, and the exact configuration that gets the internal eDP panel and the Xe iGPU accelerated on Tahoe. It intentionally contains **no third-party or Apple kext binaries** — see [docs/KEXTS.md](docs/KEXTS.md) for the download list. The two custom pieces written for this machine (Xiaomi WMI hotkeys and the Apple Music DRM workaround) include their source under [extras/](extras/).

> 中文说明见 [README.zh-CN.md](README.zh-CN.md)。

## Machine

| Item | Value |
|---|---|
| Model | Xiaomi RedmiBook 14 2025 (2.8K) |
| CPU | Intel Core 5 220H (Raptor Lake-H Refresh, 12C/16T) |
| iGPU | Intel Iris Xe (80 EU), PCI `8086:A7AA` rev `0x04`, subsystem `1d72:2413` |
| Display | Internal eDP only, `TL140ADXP21-0`, 2880×1800 |
| Audio | Realtek ALC256 (`0x10EC0256`), HDA `8086:51CA`; DMIC on Intel SST |
| Wi-Fi / BT | Intel AX211 CNVi (`8086:51F1` / BT on USB) |
| Fingerprint | FPC sensor (`10A5:9201`, Windows Hello class) |
| Storage | NVMe, APFS |
| SMBIOS | `MacBookPro16,2` |
| Bootloader | OpenCore 1.0.x |

## Status

| Feature | State |
|---|---|
| Internal eDP + Metal 2 | ✅ 1536 MB VRAM, `AppleIntelFramebufferController` + `IntelAccelerator` |
| Wi-Fi (native stack) | ✅ ForbiddenItlwm Tahoe build |
| Bluetooth | ✅ IntelBluetoothFirmware + BlueToolFixup |
| AirDrop / AWDL | ✅ `awdl0`, listener on channel 149 |
| Audio output / input devices | ✅ SimpleHDA + AppleALC (ALC256) |
| Internal microphone | ⚠️ Works via the `HP250Dmic` kext, but its <4 GB DMA allocation can fail after long uptime (device visible, engine won't start); reboot restores it |
| Xiaomi WMI hotkeys | ✅ F6 previous / F7 play-pause / F8 next / F9 Siri / top-right Control Center (custom kext + daemon) |
| CPU performance | ⚠️ Runs at the EC "normal mode" level (~half of Windows performance mode); see [docs/CPU-PERFORMANCE.md](docs/CPU-PERFORMANCE.md) |
| Apple Music streaming | ✅ Needs the sandbox launcher, see [docs/APPLE-MUSIC-DRM.md](docs/APPLE-MUSIC-DRM.md) |
| Fingerprint / Touch ID | ❌ FPC sensor, no macOS API outside Apple SEP |
| iPhone Mirroring | ❌ requires Apple silicon / T2 |
| Shutdown power-off | ⚠️ Shuts down but may stay powered with a black screen (needs a long press); see [docs/KNOWN-ISSUES.md](docs/KNOWN-ISSUES.md) |
| Camera | ✅ UVC (`XiaoMi Webcam`, SunplusIT `2B7E:C900`) |
| Trackpad | ✅ VoodooI2C HID (polling mode, see notes) |

## Notes

- **Internal microphone.** It is a PDM digital microphone wired to the Intel Smart Sound DSP, not to the ALC256 codec. A machine-specific `HP250Dmic.kext` (publishes `HP 250 G10 Internal Microphone`) drives it. When it works, recording is fine; its DSP ring needs physically contiguous `<4 GB` memory, which sometimes cannot be allocated after the machine has been up for a long time (`BootResult = FAIL DMA alloc (<4GB contiguous)`, `kernel start failed 0xe00002c0` → apps record 0 seconds). A reboot restores it.
- **Apple Music streaming** needs the sandbox launcher in [docs/APPLE-MUSIC-DRM.md](docs/APPLE-MUSIC-DRM.md) (works with Lossless). Launched normally, FairPlay fails because the TGL VA driver advertises a hardware key-exchange path that cannot complete without the media engine.
- **Xiaomi hotkeys** are described in [docs/HOTKEYS.md](docs/HOTKEYS.md).
- Fingerprint and iPhone Mirroring need Apple's Secure Enclave (T2/SEP) and cannot work here.

## Screenshot

About This Mac on this build (serial number redacted):

![About This Mac — macOS Tahoe, Intel Graphics 1536 MB](images/about-tahoe.png)

## What is in this repo

```
EFI/OC/config.plist        redacted OpenCore config (SMBIOS serials replaced)
EFI/OC/ACPI/*.aml          ACPI tables used by this build (14 tables, incl. SSDT-REVF and SSDT-PTSWAK)
docs/KEXTS.md              every required kext, version and download link
docs/TAHOE-NOTES.md        Tahoe-specific findings (upgrade, Graphics, audio, Wi-Fi)
docs/KNOWN-ISSUES.md       hardware/DRM limits and their causes
docs/APPLE-MUSIC-DRM.md    Apple Music streaming fix (sandbox launcher)
docs/HOTKEYS.md            Xiaomi WMI hotkeys (kext, REVF SSDT, daemon)
docs/CPU-PERFORMANCE.md    CPU performance investigation (why macOS runs at normal mode)
extras/music-novagva.sb    sandbox profile hiding the TGL VA driver from Music
extras/build-app.sh        builds the "音乐.app" launcher
extras/wmi-keys/           WMIKeys kext + daemon source and build notes
```

## How this machine gets Metal

Official WhateverXe releases **do not work on this board**:

| Build | Result |
|---|---|
| Official 0.8.3 + Graphics 0.4.4 | Boots framebuffer-only: `IONDRVFramebuffer`, 19 MB, no Metal (`N97NativePreflight = No`, `ADLPFBTCUnavailable = Yes`) |
| Official 0.9.0 + Graphics 0.4.6 | Apple logo, then **black screen** |
| `jkbuha/WhateverXe` branch `xps-unified` (0.8.3 + RPL-P/ADL-H eDP patches, upstream #78/#125) + Graphics 0.4.4 + `-wex-edp-keep` | ✅ Metal 2, 1536 MB, internal 2880×1800 |

Steps that produce Metal:

1. **Apply the `PciRoot(0x0)/Pci(0x2,0x0)` DeviceProperties** — `framebuffer-patch-enable = 01000000`, `framebuffer-stolenmem = 0000C003`. In the original config the whole key was prefixed with `#`, so OpenCore ignored it.
2. **Use the patched WhateverXe build** from `jkbuha/WhateverXe` branch `xps-unified`, with boot-arg **`-wex-edp-keep`**.
3. **Keep Graphics 0.4.4 installed** with that build. If an OS update leaves the framebuffer dead (black screen), reinstall `WhateverXe-Graphics-0.4.4.pkg` so AuxKC is rebuilt.

With those, the gates flip to `N97NativePreflight = Yes`, `WEXDisplay13TCHooksReady = Yes`, `N97FramebufferBackendReady = Yes`.

Related upstream reports: [#103](https://github.com/b00t0x/WhateverXe/issues/103) (original A7AA report) and [#357](https://github.com/b00t0x/WhateverXe/issues/357) (newer 0.9.0 / jkbuha comparison).

## Boot arguments

```
debug=0x100 keepsyms=1 ctrsmt=full -igfxdvmt -allow3d -disablegfxfirmware
-btleadv -itlawdlcoexprobe -itlawdliface -itlawdlnativeup -itlawdlcoexrx
-itlawdlcoextx -itlawdlcoexmulti -itlawdlcoexdata -itlawdlmitx -itlawdlelicit
-itlawdlcaps -itlawdlsvcmerge -itlawdlawsync itlawdlintcoal=4 -itlawdlcoexbatx
-itlawdlcoexpeerpause -itlawdlcoexbatrace itlawdltxqueue=4096
-wex-tc-bootstrap -wex-edp-keep -vi2c-force-polling
```

- `-itlawdl*` / `-btleadv`: ForbiddenItlwm AWDL/AirDrop set (see its BOOT-FLAGS.md).
- `-wex-edp-keep`: jkbuha eDP keep-alive; without it the panel goes black on the patched build.
- `-vi2c-force-polling`: the Goodix touchpad drops touches in GPIO/APIC mode on this board, polling is stable.
- `-disablegfxfirmware`: required by WhateverXe.

## Usage

1. Install the kexts listed in [docs/KEXTS.md](docs/KEXTS.md) into `EFI/OC/Kexts`.
2. Copy `EFI/OC/config.plist` and `EFI/OC/ACPI/*.aml` into your ESP.
3. **Generate your own SMBIOS**: `PlatformInfo > Generic` serials are placeholders (`XXXXXXXXXXXX`). Use GenSMBIOS for `MacBookPro16,2`.
4. For the Xiaomi hotkeys and the Apple Music launcher, follow [docs/HOTKEYS.md](docs/HOTKEYS.md) and [docs/APPLE-MUSIC-DRM.md](docs/APPLE-MUSIC-DRM.md).
5. After macOS updates: if the display goes black / Metal disappears, reinstall `WhateverXe-Graphics-0.4.4.pkg`.
6. First boot: the config boots macOS directly; hold `Esc` if you need the picker.

## Credits

- [b00t0x/WhateverXe](https://github.com/b00t0x/WhateverXe) and [WhateverXe-Graphics](https://github.com/b00t0x/WhateverXe-Graphics) — Intel Xe drivers.
- [jkbuha/WhateverXe](https://github.com/jkbuha/WhateverXe) — RPL-P/ADL-H internal eDP patches (`xps-unified`).
- [retropineaple/ForbiddenItlwm](https://github.com/retropineaple/ForbiddenItlwm) — AWDL/AirDrop capable AirportItlwm fork.
- [laobamac/SimpleHDA](https://github.com/laobamac/SimpleHDA) — restores AppleHDA on Tahoe.
- [acidanthera](https://github.com/acidanthera) — OpenCore, Lilu, VirtualSMC, AppleALC, BlueToolFixup.
- [OpenIntelWireless](https://github.com/OpenIntelWireless) — IntelBluetoothFirmware.
- [alexandred/VoodooI2C](https://github.com/VoodooI2C), [acidanthera/VoodooPS2](https://github.com/acidanthera/VoodooPS2).
- `HP250Dmic` kext by tarekwasfy (DMIC on Intel SST; derived from TGLDmic / LatSOFAudio).

## License

Documentation and configuration in this repository: MIT. Third-party kexts remain under their own licenses; see [docs/KEXTS.md](docs/KEXTS.md). The custom sources under `extras/` are MIT as well.
