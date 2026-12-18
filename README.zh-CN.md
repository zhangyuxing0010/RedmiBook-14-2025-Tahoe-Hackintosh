# RedmiBook 14 2025（Core 5 220H）— macOS Tahoe 26.7.3 黑苹果

Xiaomi **RedmiBook 14 2025（2.8K）** 的 OpenCore 配置。Intel **Core 5 220H**（Raptor Lake-H Refresh），核显 **A7AA**（Iris Xe），系统为 **macOS Tahoe 26.7.3（25G342）**，**Metal 2 已开启**。

本仓库记录这台机器哪些能用、哪些不能用，以及让内屏 + Xe 核显在 Tahoe 上跑起来的完整配置。**仓库不打包任何第三方或苹果 kext 二进制**，下载清单见 [docs/KEXTS.md](docs/KEXTS.md)。为这台机器写的两个自制件（小米 WMI 热键、Apple Music 沙箱启动器）源码放在 [extras/](extras/)。

> English: [README.md](README.md)

## 机型

| 项目 | 值 |
|---|---|
| 型号 | 小米 RedmiBook 14 2025（2.8K） |
| CPU | Intel Core 5 220H（Raptor Lake-H Refresh，12C/16T） |
| 核显 | Intel Iris Xe（80 EU），PCI `8086:A7AA` rev `0x04`，子系统 `1d72:2413` |
| 屏幕 | 仅内屏 eDP，`TL140ADXP21-0`，2880×1800 |
| 音频 | Realtek ALC256（`0x10EC0256`），HDA `8086:51CA`；DMIC 走 Intel SST |
| Wi-Fi / 蓝牙 | Intel AX211 CNVi（`8086:51F1`，蓝牙走 USB） |
| 指纹 | FPC 传感器（`10A5:9201`，Windows Hello 类） |
| 存储 | NVMe，APFS |
| SMBIOS | `MacBookPro16,2` |
| 引导 | OpenCore 1.0.x |

## 状态

| 功能 | 状态 |
|---|---|
| 内屏 eDP + Metal 2 | ✅ 1536 MB 显存，`AppleIntelFramebufferController` + `IntelAccelerator` 均在 |
| Wi-Fi（原生栈） | ✅ ForbiddenItlwm Tahoe 构建 |
| 蓝牙 | ✅ IntelBluetoothFirmware + BlueToolFixup |
| 隔空投送 / AWDL | ✅ `awdl0`，监听 149 信道 |
| 音频输出 / 输入设备 | ✅ SimpleHDA + AppleALC（ALC256） |
| 内置麦克风 | ⚠️ 用 `HP250Dmic` kext 可录，但它需要 4GB 以下连续 DMA 内存，长时间运行后可能分配失败（设备在、引擎起不来）；重启恢复 |
| 小米 WMI 热键 | ✅ F6 上一首 / F7 播放暂停 / F8 下一首 / F9 Siri / 右上角 控制中心（自制 kext + 守护进程） |
| CPU 性能 | ⚠️ 只能跑 EC「普通模式」水平（约为 Windows 性能模式的一半），见 [docs/CPU-PERFORMANCE.md](docs/CPU-PERFORMANCE.md) |
| Apple Music 流媒体 | ✅ 需用沙箱启动器，见 [docs/APPLE-MUSIC-DRM.md](docs/APPLE-MUSIC-DRM.md) |
| 指纹 / Touch ID | ❌ FPC 传感器，macOS 无 SEP 之外的指纹接口 |
| iPhone 镜像 | ❌ 需要 Apple 芯片或 T2 |
| 关机断电 | ⚠️ 会关机但可能黑屏不断电（需长按电源键）；见 [docs/KNOWN-ISSUES.md](docs/KNOWN-ISSUES.md) |
| 摄像头 | ✅ UVC（`XiaoMi Webcam`，SunplusIT `2B7E:C900`） |
| 触控板 | ✅ VoodooI2C HID（轮询模式，见注意事项） |

## 备注

- **内置麦克风**：硬件是 PDM 数字麦（DMIC），接在 Intel SST（智音技术）上，不是 ALC256 的模拟输入。专门的 `HP250Dmic.kext`（显示为 `HP 250 G10 Internal Microphone`）能驱动它；能工作时录音正常，但它的 DSP 环形缓冲要求物理地址在 4GB 以下且连续，长时间运行后可能分不到（`BootResult = FAIL DMA alloc (<4GB contiguous)`、`kernel start failed 0xe00002c0` → 应用录出 0 秒）。**重启即恢复**。
- Apple Music **流媒体**要用 [docs/APPLE-MUSIC-DRM.md](docs/APPLE-MUSIC-DRM.md) 里的沙箱启动器（无损也能播）；直接开 Music 会因 FairPlay 取密钥失败（本地文件、Safari 正常）。
- **小米热键**见 [docs/HOTKEYS.md](docs/HOTKEYS.md)。
- 指纹、iPhone 镜像需要 Apple 的安全隔区（T2/SEP），本机无解。

## 截图

本机「关于本机」（序列号已打码）：

![关于本机 — macOS Tahoe，Intel Graphics 1536 MB](images/about-tahoe.png)

## 仓库内容

```
EFI/OC/config.plist        已脱敏的 OpenCore 配置（三码已替换）
EFI/OC/ACPI/*.aml          本机使用的 ACPI 表（14 个，含 SSDT-REVF、SSDT-PTSWAK）
docs/KEXTS.md              所有 kext 的版本与下载链接
docs/TAHOE-NOTES.md        Tahoe 升级踩坑记录（Graphics、音频、Wi-Fi）
docs/KNOWN-ISSUES.md       硬件/DRM 限制及原因
docs/APPLE-MUSIC-DRM.md    Apple Music 流媒体修复（沙箱启动器）
docs/HOTKEYS.md            小米 WMI 热键（kext、REVF SSDT、守护进程）
docs/CPU-PERFORMANCE.md    CPU 性能调查（为什么 macOS 只有普通模式）
extras/music-novagva.sb    让 Music 看不到 TGL VA 驱动的沙箱配置
extras/build-app.sh        构建「音乐.app」启动器
extras/wmi-keys/           WMIKeys kext + 守护进程源码与构建说明
```

## 这台机器怎么跑出 Metal

**官方 WhateverXe 在这块主板上都不行**：

| 版本 | 结果 |
|---|---|
| 官方 0.8.3 + Graphics 0.4.4 | 能启动但只有 FB：`IONDRVFramebuffer`、19 MB、无 Metal（`N97NativePreflight = No`、`ADLPFBTCUnavailable = Yes`） |
| 官方 0.9.0 + Graphics 0.4.6 | 苹果标志后**黑屏** |
| `jkbuha/WhateverXe` 的 `xps-unified` 分支（0.8.3 + RPL-P/ADL-H eDP 补丁，上游 #78/#125）+ Graphics 0.4.4 + `-wex-edp-keep` | ✅ Metal 2、1536 MB、内屏 2880×1800 |

出 Metal 的三步：

1. **让 `PciRoot(0x0)/Pci(0x2,0x0)` 的 DeviceProperties 真正生效**：`framebuffer-patch-enable = 01000000`、`framebuffer-stolenmem = 0000C003`。原配置里整个键名前面有个 `#`，OpenCore 会直接忽略它。
2. **用 `jkbuha/WhateverXe` 的 `xps-unified` 分支自编译**（0.8.3 + RPL-P/ADL-H 内屏准入补丁），boot-args 加 **`-wex-edp-keep`**。
3. **搭配 Graphics 0.4.4**；系统更新后如果内屏黑屏/掉 Metal，重装 `WhateverXe-Graphics-0.4.4.pkg`（重建 AuxKC）。

做完这三步，闸门会变成 `N97NativePreflight = Yes`、`WEXDisplay13TCHooksReady = Yes`、`N97FramebufferBackendReady = Yes`。

相关上游 issue：[#103](https://github.com/b00t0x/WhateverXe/issues/103)（最早的 A7AA 报告）、[#357](https://github.com/b00t0x/WhateverXe/issues/357)（0.9.0 / jkbuha 对比的新报告）。

## 启动参数

```
debug=0x100 keepsyms=1 ctrsmt=full -igfxdvmt -allow3d -disablegfxfirmware
-btleadv -itlawdlcoexprobe -itlawdliface -itlawdlnativeup -itlawdlcoexrx
-itlawdlcoextx -itlawdlcoexmulti -itlawdlcoexdata -itlawdlmitx -itlawdlelicit
-itlawdlcaps -itlawdlsvcmerge -itlawdlawsync itlawdlintcoal=4 -itlawdlcoexbatx
-itlawdlcoexpeerpause -itlawdlcoexbatrace itlawdltxqueue=4096
-wex-tc-bootstrap -wex-edp-keep -vi2c-force-polling
```

- `-itlawdl*` / `-btleadv`：ForbiddenItlwm 的 AWDL/隔空投送参数集（见其 BOOT-FLAGS.md）。
- `-wex-edp-keep`：jkbuha 补丁版的内屏保持；不加会黑屏。
- `-vi2c-force-polling`：这块 Goodix 触控板在 GPIO/APIC 中断模式下会断触，轮询才稳定。
- `-disablegfxfirmware`：WhateverXe 要求。

## 使用方法

1. 按 [docs/KEXTS.md](docs/KEXTS.md) 把 kext 放进 `EFI/OC/Kexts`。
2. 把 `EFI/OC/config.plist` 和 `EFI/OC/ACPI/*.aml` 拷到 ESP。
3. **自己生成三码**：`PlatformInfo > Generic` 里序列号是占位符（`XXXXXXXXXXXX`），用 GenSMBIOS 生成 `MacBookPro16,2` 的三码。
4. 小米热键、Apple Music 启动器分别按 [docs/HOTKEYS.md](docs/HOTKEYS.md) 和 [docs/APPLE-MUSIC-DRM.md](docs/APPLE-MUSIC-DRM.md) 安装。
5. 每次 macOS 更新后：如果内屏黑屏 / 掉 Metal，重装 `WhateverXe-Graphics-0.4.4.pkg`。
6. 首次启动：配置默认直接进 macOS；需要菜单时开机按住 `Esc`。

## 致谢

- [b00t0x/WhateverXe](https://github.com/b00t0x/WhateverXe) 与 [WhateverXe-Graphics](https://github.com/b00t0x/WhateverXe-Graphics) — Intel Xe 驱动
- [jkbuha/WhateverXe](https://github.com/jkbuha/WhateverXe) — RPL-P/ADL-H 内屏补丁（`xps-unified`）
- [retropineaple/ForbiddenItlwm](https://github.com/retropineaple/ForbiddenItlwm) — 支持 AWDL/隔空投送的 AirportItlwm 分支
- [laobamac/SimpleHDA](https://github.com/laobamac/SimpleHDA) — 在 Tahoe 上恢复 AppleHDA
- [acidanthera](https://github.com/acidanthera) — OpenCore、Lilu、VirtualSMC、AppleALC、BlueToolFixup
- [OpenIntelWireless](https://github.com/OpenIntelWireless) — IntelBluetoothFirmware
- [alexandred/VoodooI2C](https://github.com/VoodooI2C)、[acidanthera/VoodooPS2](https://github.com/acidanthera/VoodooPS2)
- `HP250Dmic` kext（tarekwasfy；基于 TGLDmic / LatSOFAudio）— DMIC on Intel SST

## 许可

本仓库的文档与配置：MIT。第三方 kext 遵循各自许可，见 [docs/KEXTS.md](docs/KEXTS.md)。`extras/` 下的自制源码同为 MIT。
