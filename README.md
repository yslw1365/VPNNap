# VPNNap

一个原生 macOS 菜单栏工具，用两个独立开关控制 Clash Verge 的自动断开和 Mac 合盖保活。

![菜单栏在浅色和深色背景下的四种状态](docs/status-icons.png)

从左到右依次是全部关闭、仅自动断开、仅合盖保活、全部开启。

- **闪电盾**表示自动断开是否启用。开启后，SleepWatcher 在睡眠时尝试关闭系统代理和 TUN，唤醒 5 秒后再试一次。图标不显示 VPN 的实时连接状态。
- **咖啡杯**表示系统是否禁用睡眠。开启合盖保活需要管理员授权。关闭开关、退出 VPNNap 或使用电池且电量降至 15% 及以下时，应用会尝试恢复睡眠。

合盖保活期间请先锁屏，将电脑放在通风的桌面上，勿放入包内。

## 构建与测试

在装有 Swift 6 和 macOS SDK 的 Mac 上，从项目根目录执行以下命令。

```sh
zsh build.sh
python3 test.py
```

构建脚本生成本地签名的 `VPNNap.app`。测试需要图形登录会话，使用临时目录和模拟电源命令，覆盖图标、开关和保活退出逻辑。实际合盖、代理切换及睡眠唤醒需另行验证。

首次使用时，将 `VPNNap.app` 复制到 `~/Applications`，从该位置打开后再按需启用「登录时启动 VPNNap」。合盖保活可以单独使用。

## 配置自动断开

此功能依赖以当前用户身份运行的 SleepWatcher。构建或启动应用不会安装睡眠脚本。

1. 先备份已有的 `~/.sleep` 和 `~/.wakeup`。如果已有其他自动任务，请手工合并，避免覆盖。
2. 核对 `hooks/` 中两个脚本的环境设置。默认网络服务为 `Wi-Fi`，Clash Verge 的系统代理和 TUN 快捷键分别为 ⌘U 和 ⌘T，Mihomo 控制套接字为 `/tmp/verge/verge-mihomo.sock`。快捷键由 System Events 发送，需要相应的辅助功能权限。
3. 将 `hooks/sleep.zsh` 和 `hooks/wakeup.zsh` 分别安装到 `~/.sleep` 和 `~/.wakeup`，确保当前用户可以执行，并配置 SleepWatcher 调用它们。

脚本会关闭 Wi-Fi 的 HTTP、HTTPS 和 SOCKS 代理。若其他工具也依赖这些设置，请先核对配置。仅退出菜单栏应用不会暂停 SleepWatcher，停用自动断开请先关闭对应开关。

开关通过 `~/.clash-sleep-disconnect.disabled` 文件标记暂停状态。运行日志位于 `~/.clash-sleep-disconnect.log`，可从菜单栏打开。
