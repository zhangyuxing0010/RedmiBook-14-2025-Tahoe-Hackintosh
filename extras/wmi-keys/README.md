# WMIKeys — Xiaomi WMI hotkeys for RedmiBook 14 2025

Sources for the pieces described in [docs/HOTKEYS.md](../../docs/HOTKEYS.md).

| File | Purpose |
|---|---|
| `WMIKeys.cpp`, `kmod_info.cpp` | Kernel extension source (no MSR/MMIO; only WMID notify + REVF + IORegistry properties) |
| `SSDT-REVF.dsl` | ACPI source for `SSDT-REVF.aml` (`REVF` returns `EVFN`) |
| `WMIKeysDaemon.m` | User-space daemon: polls `WMIKeysCount` and sends media keys / opens Siri / Control Center |
| `clickCC.scpt` | AppleScript used to open Control Center |
| `local.wmikeys.daemon.plist` | LaunchAgent template — replace `/Users/yourname` with your home path |

## Build the kext

Needs [MacKernelSDK](https://github.com/acidanthera/MacKernelSDK) (clone into `./MacKernelSDK`).

```bash
clang++ -mkernel -nostdinc -nostdinc++ -fno-rtti -fno-exceptions -fno-builtin \
  -I MacKernelSDK/Headers -DKERNEL -D__KERNEL__ -c WMIKeys.cpp -o WMIKeys.o
clang++ -mkernel -nostdinc -nostdinc++ -fno-rtti -fno-exceptions -fno-builtin \
  -I MacKernelSDK/Headers -DKERNEL -D__KERNEL__ -c kmod_info.cpp -o kmod_info.o
clang++ -mkernel -nostdlib -Wl,-kext -o WMIKeys.kext/Contents/MacOS/WMIKeys \
  WMIKeys.o kmod_info.o -L MacKernelSDK/Library/x86_64 -lkmod
codesign -s - -f WMIKeys.kext/Contents/MacOS/WMIKeys
```

`WMIKeys.kext/Contents/Info.plist` needs `CFBundleIdentifier local.zyx.WMIKeys`,
`OSBundleLibraries` containing `com.apple.iokit.IOACPIFamily` (1.4) and the KPI
libraries, and an `IOKitPersonalities` entry with `IOProviderClass
IOACPIPlatformDevice`, `IOClass WMIKeys`, `IOProbeScore 1000`. (The kext scans all
ACPI devices and accepts only `_UID == "MIFS"`.)

Compile the SSDT with iasl (MaciASL bundles one):

```bash
iasl -p SSDT-REVF.aml SSDT-REVF.dsl
```

## Build and install the daemon

```bash
clang -fobjc-arc -O2 -framework Foundation -framework IOKit -o WMIKeysDaemon WMIKeysDaemon.m
mkdir -p "$HOME/Library/Application Support/WMIKeys"
cp WMIKeysDaemon clickCC.scpt "$HOME/Library/Application Support/WMIKeys/"
sed "s|/Users/yourname|$HOME|" local.wmikeys.daemon.plist > "$HOME/Library/LaunchAgents/local.wmikeys.daemon.plist"
launchctl bootstrap gui/$(id -u) "$HOME/Library/LaunchAgents/local.wmikeys.daemon.plist"
```

The daemon needs Accessibility permission for the Control Center AppleScript
(System Settings → Privacy & Security → Accessibility → add `WMIKeysDaemon`).

## Debug

```bash
ioreg -l -w0 -n WMID | grep WMIKeys
```
