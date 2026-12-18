# CPU performance: why macOS runs at "normal mode"

**Summary:** macOS runs this Core 5 220H at the EC's default ("normal") power profile: about 26–28 W package under all-core load and Geekbench 6 ≈ 1200 single / 5500 multi. On the same machine Windows in 狂暴 (Turbo) mode reaches ≈ 2500 / 11000. The gap is not a macOS configuration mistake — the high-power profiles are applied by Xiaomi's EC service plus the Intel DPTF driver, and macOS has neither.

## Measurements

| Test | Result |
|---|---|
| Geekbench 6, macOS, AC power, default profile | 1201 / 5529 |
| Geekbench 6, macOS, after SMBIOS MacBookPro16,1 (45 W profile) | 1269 / 5440 (no change) |
| Geekbench 6, Windows, normal mode | ≈ identical to macOS |
| Geekbench 6, Windows, 狂暴 mode | ≈ 2500 / 11000 |
| Package power under all-core load, macOS | 26–28 W |
| Package power under all-core load, Windows normal | correspondingly low |

The Xiaomi PC Manager exposes four modes: 静谧 / 普通 / 性能 / 狂暴. The mode resets on boot, and a warm reboot from Windows (with 狂暴 selected) does not carry it into macOS (measured back at ~26 W).

## MSR readings (all fine, nothing is limiting here)

Read with a temporary user client in a diagnostic kext:

| MSR | Value | Meaning |
|---|---|---|
| `0x610` PKG_POWER_LIMIT | `0x42839800df8230` | PL1 70 W, PL2 115 W |
| `0x1AD` TURBO_RATIO_LIMIT | `0x2f2f2f2f2f2f3131` | allows 4.9 GHz (1–2 cores) / 4.7 GHz (all) |
| `0x1A0` MISC_ENABLE | `0x850089` | bit 38 = 0, turbo not disabled |
| `0x774` HWP_REQUEST | `0x80243104` | max perf 0x31 = 4.9 GHz, EPP 0x80 |
| `0x771` HWP_CAPABILITIES | `0x111233f` | read-only capability register |

The SMBIOS (MacBookPro16,2 vs 16,1) makes no difference. `ProvideCurrentCpuInfo=True` alone made the score *worse* (950 / 4156) and was reverted. `CpuTopologyRebuild.kext` (both `ctrsmt=full` and `ctrsmt=off`) hangs OpenCore at startup on this Raptor Lake-H Refresh (CPUID model 0xBA). So macOS also exposes only 12 CPUs (the 4 P-core SMT siblings are not brought up), which contributes to the multi-core gap.

## What was tried

- **ACPI WMI mode switch** — `WMID.WMAA(0xFB00, 0x0800, FUN3)` sets the EC state (verified through the kext), but TDP does not change. The DSDT's `NTDP` method only stores a value and `Notify (IETM, 0x88)`; on Windows, the Intel DPTF driver listening on `IETM` applies the actual power limits.
- **Warm reboot from Windows 狂暴 mode** — EC state is cleared; macOS is back at 26 W.
- **SMBIOS 16,1** — no difference.
- **Topology rebuild** — hangs boot (see above).
- **MSR writes** — not usable: writing the HWP capability register caused a kernel crash; the whole MSR/MMIO diagnostic interface was removed afterwards for safety.
- **Windows-identification (`_OSI → XOSI`, SSDT-XOSI)** — already enabled in the config; no extra effect (the firmware already takes the Windows path).

## Conclusion

To match Windows 狂暴 mode on macOS, someone would have to implement the EC/DPTF policy layer on macOS (or replicate the exact EC/MMIO writes that DPTF performs in that mode). This repository does not do that; macOS remains at the normal-mode profile.

The tools and command used for the investigation are kept in `wmi-keys/` (outside this repo) — the shipped `WMIKeys.kext` 1.6.0 only handles hotkeys and has no MSR/MMIO access.
