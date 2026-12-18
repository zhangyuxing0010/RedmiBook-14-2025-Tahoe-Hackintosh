# Xiaomi WMI hotkeys

The top-row Xiaomi keys (F6/F7/F8/F9 and the top-right Control Center key) are not PS/2 scan codes. They are ACPI WMI events on the machine's `WMID` device (`PNP0C14`, `_UID "MIFS"`).

## How the firmware reports them

In the DSDT/SSDT-9 namespace:

```
Method (_Q06, 0, NotSerialized) { ^^^WMID.QV20 (One)  }   // ...
Method (_Q09, 0, NotSerialized) { ^^^WMID.QV20 (0x1B) }   // ...

Method (QV20, 1, Serialized) {
    Store (Arg0, EVFN)          // EVFN is a byte field in the XGNS SystemMemory region (0x449C2000 + 0x26)
    Notify (WMID, 0x20)
}
```

So each key press writes a one-byte code into the EVFN field and sends notify `0x20` to `WMID`. macOS has no WMI driver, so the event is dropped.

## What this repo adds

| Piece | Purpose |
|---|---|
| `WMIKeys.kext` (source: `extras/wmi-keys/WMIKeys.cpp`) | Matches `WMID`, receives `kIOACPIMessageDeviceNotification`, evaluates `REVF` and publishes `WMIKeysCount` / `WMIKeysLastEVFN` as IORegistry properties. It does **not** inject input itself. |
| `SSDT-REVF.aml` (source: `extras/wmi-keys/SSDT-REVF.dsl`) | Adds `REVF` inside the `\_SB.PC00.WMID` scope, returning the `EVFN` field. |
| `WMIKeysDaemon` (source: `extras/wmi-keys/WMIKeysDaemon.m`) | Polls `WMIKeysCount` on the ACPI device and performs the action. |
| `clickCC.scpt` | AppleScript that finds the "控制中心 / Control Center" menu bar item and clicks it. |

## Key codes (measured on this machine)

| Key | EVFN sequence | Action |
|---|---|---|
| F6 (two overlapping rectangles) | `0x01` | previous track |
| F7 (key/circle, Xiao Ai) | `0x23` then `0x24` | play/pause (only `0x23` is used) |
| F8 (three rectangles) | `0x03` | next track |
| F9 (gear, Settings) | `0x1B` | open Siri |
| Top-right (right of Delete) | `0x25` then `0x26` | open Control Center (only `0x25` is used) |

Media actions use the private `MediaRemote` framework (`MRMediaRemoteSendCommand`: 5 = previous, 2 = toggle play/pause, 4 = next). Siri is opened with `open -a /System/Library/CoreServices/Siri.app`. Control Center is opened via the AppleScript above (the daemon needs Accessibility permission for that one).

## Installation

1. Copy `WMIKeys.kext` to `EFI/OC/Kexts` and add a `Kernel > Add` entry (`MinKernel 25.0.0`, `MaxKernel 25.99.99`, `Enabled true`). It only needs `IOACPIFamily` / KPI libraries.
2. Copy `SSDT-REVF.aml` to `EFI/OC/ACPI` and add an `ACPI > Add` entry.
3. Build and install the daemon:

```bash
clang -fobjc-arc -O2 -framework Foundation -framework IOKit \
  -o WMIKeysDaemon extras/wmi-keys/WMIKeysDaemon.m
mkdir -p "$HOME/Library/Application Support/WMIKeys"
cp WMIKeysDaemon "$HOME/Library/Application Support/WMIKeys/"
cp extras/wmi-keys/clickCC.scpt "$HOME/Library/Application Support/WMIKeys/"
# LaunchAgent: ~/Library/LaunchAgents/local.wmikeys.daemon.plist
#   ProgramArguments = [<home>/Library/Application Support/WMIKeys/WMIKeysDaemon]
#   RunAtLoad = true, KeepAlive = true
```

## Debugging

After pressing a key, the event value is visible without the daemon:

```bash
ioreg -l -w0 -n WMID | grep -E 'WMIKeys(Attached|Count|LastEVFN)'
```

`WMIKeysCount` increments for every WMI notification and `WMIKeysLastEVFN` shows the last code. If `WMIKeysAttached` is missing, the kext did not match `_UID "MIFS"` or is not loaded.

The daemon only uses IORegistry and user-space APIs — no MSR/MMIO access (those experiment-only interfaces were removed in kext 1.6.0).
