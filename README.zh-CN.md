<p align="center">
  <img src="Support/AppIcon.png" width="120" alt="VolumeControl 图标">
</p>

<h1 align="center">VolumeControl</h1>

<p align="center">
  一个只做一件事的 macOS 菜单栏小工具：通过 DDC/CI 调节外接显示器的音量。
</p>

<p align="center">
  简体中文 · <a href="README.md">English</a>
</p>

---

VolumeControl 基于 [MonitorControl](https://github.com/MonitorControl/MonitorControl) 精简而来，只保留音量调节功能。亮度、对比度、Gamma 和软件调光都已移除，不再包含任何屏幕亮度相关功能。

## 功能

- 状态栏使用音量图标，不再显示太阳图标。
- 每个支持 DDC 的显示器都有一个音量滑块，也可以合并成一个总滑块。
- 通过 DDC/CI 调节显示器硬件音量和静音。
- 显示接近系统原生的音量 OSD。
- 支持键盘音量键、静音键和精细调节。
- 支持自定义全局快捷键：音量加、音量减、静音。
- 每个显示器可单独设置轮询方式、静音支持、名称、DDC 最小值/最大值、曲线、反转和重映射。
- 设置保持精简：只列出支持 DDC 的外接显示器，高级选项按需显示。
- 支持英文和简体中文界面，自动跟随系统语言。
- 可选开机自动启动。
- 不联网、不收集数据、不包含自动更新和后台服务。

## 系统要求

- macOS 13 Ventura 或更高版本。
- 支持 DDC/CI 音量控制的外接显示器。
- 连接线、扩展坞或转接器需要能透传 DDC/CI。部分 USB-C 扩展坞、DisplayLink 设备、转接器和某些 HDMI 接口不支持。

内置显示器和大多数 Apple 显示器不提供 DDC 音量控制，因此不会出现在可调音量的设备列表中。本应用不会用软件模拟音量来替代硬件控制。

## 安装

可以直接下载适用于 Apple Silicon 的构建版本：[dist/VolumeControl-1.0.0.zip](dist/VolumeControl-1.0.0.zip)。

或者从源码构建：

1. 运行：

   ```sh
   ./build-app.sh
   ```

2. 将 `dist/VolumeControl.app` 移动到 `/Applications`。

3. 打开应用，菜单栏会出现音量图标。

如果 macOS 拦截了未公证的临时签名版本，请右键点击应用并选择“打开”，或在“系统设置 → 隐私与安全性”中允许运行。

### 辅助功能权限

只有使用键盘音量键和静音键时才需要辅助功能权限。自定义快捷键不需要该权限。

如需用键盘控制外接显示器音量，请在“系统设置 → 隐私与安全性 → 辅助功能”中勾选 VolumeControl。

## 使用

- 点击菜单栏的音量图标，显示当前显示器的音量滑块。
- 在“设置…”中调整菜单行为、键盘控制和每个显示器的 DDC 参数。
- 拖动滑块或点击静音按钮来调节显示器音量。
- 使用键盘音量键，或在“设置 → 键盘”中设置自定义快捷键。
- 按住 Option 再按音量键，可以打开系统的“声音”设置，与 macOS 原生行为一致。

## 从源码构建

需要：

- macOS 13 或更高版本。
- Command Line Tools。无需安装 Xcode。

```sh
xcode-select --install   # 仅在未安装命令行工具时需要
./build-app.sh
open dist/VolumeControl.app
```

调试构建：

```sh
swift run VolumeControl
```

Release 版本使用临时签名，只针对执行构建的 Mac 架构编译。

## 常见问题

**菜单里没有显示器**

确认显示器支持 DDC/CI，并检查线材、扩展坞或转接器是否透传 DDC。可以尝试更换接口，或改用 USB-C/DisplayPort 直连。

**滑块能拖动，但显示器音量没有变化**

打开“设置 → 显示器”，选中对应显示器，尝试切换轮询模式。部分显示器需要特定的 DDC 值范围，可以在高级设置中调整最小值、最大值、曲线、反转和重映射。

**音量键仍然调节 Mac 内置扬声器**

请确认 VolumeControl 已获得辅助功能权限。默认行为与 MonitorControl 一致：当当前音频输出设备可以自行调节音量时，应用会把音量键交给 macOS 处理。可以将音频输出切换到对应显示器，或在“设置 → 键盘”中修改多显示器控制方式。

## 致谢

VolumeControl 基于 [MonitorControl](https://github.com/MonitorControl/MonitorControl)，复用了其 DDC、OSD 和键盘处理思路。感谢 MonitorControl 的贡献者、[MediaKeyTap](https://github.com/MonitorControl/MediaKeyTap)、[KeyboardShortcuts](https://github.com/sindresorhus/KeyboardShortcuts)、[ddcctl](https://github.com/kfix/ddcctl)，以及 [@reitermarkus](https://github.com/reitermarkus) 的 Intel DDC 工作。

应用图标来自 MonitorControl 项目素材。

## 许可证

MIT，详见 [License.txt](License.txt) 和 [THIRD_PARTY_NOTICES.md](THIRD_PARTY_NOTICES.md)。
