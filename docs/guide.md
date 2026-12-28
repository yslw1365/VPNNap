# VPNNap 使用指南

**简体中文** · [English](guide.en.md)

[返回项目首页](../README.md) · [下载与版本说明](https://github.com/yslw1365/VPNNap/releases)

## 安装应用

1. 下载 [VPNNap v1.2.0 通用版（构建 5）](https://github.com/yslw1365/VPNNap/releases/download/v1.2.0/VPNNap-1.2.0-macOS-universal.zip) 和 [SHA-256 校验文件](https://github.com/yslw1365/VPNNap/releases/download/v1.2.0/VPNNap-1.2.0-macOS-universal.zip.sha256)。升级前先退出旧版，退出会结束本次合盖保活。
2. 在两个文件所在的文件夹中打开终端，运行 `shasum -a 256 -c VPNNap-1.2.0-macOS-universal.zip.sha256`。若结果不是 `OK`，请先核对下载文件。
3. 解压，把 `VPNNap.app` 拖入「应用程序」后打开。只有配置手动开关「自动断开 VPN」时才需要解压目录里的 `hooks` 文件夹。
4. 点击菜单栏里的闪电盾和咖啡杯。需要开机自启时，勾选「登录时启动 VPNNap」。

应用采用本地签名，未经 Apple 公证。如果系统提示无法验证开发者，请先核对下载来源和发布页的 SHA-256，再参阅 [Apple 的打开应用说明](https://support.apple.com/zh-cn/102445)。请勿关闭系统安全检查。

## 合盖后继续跑 AI 任务

1. 关闭「Codex 自动模式」和「自动断开 VPN」，确认 Clash Verge 已连通、AI 能正常工作。VPNNap 不会替你连接或重连 VPN。
2. 打开「合盖保持运行」，完成管理员授权，等状态显示「已开启」。
3. 锁屏后再合盖。建议接电，放在平稳、通风的桌面上。**保活期间不要放进包里。** [Apple 散热建议](https://support.apple.com/zh-cn/102336)

保活会临时阻止整台 Mac 睡眠。关闭开关、退出应用，或使用电池且电量降至 **15% 及以下** 时，VPNNap 会尝试恢复系统睡眠。任务结束后需要手动切换开关。

如果想用手机查看任务进度，还需要单独配置远程访问工具。VPNNap 只在 Mac 上运行。

## Codex 自动模式

Codex 工作时，VPNNap 让 Mac 保持运行。任务结束后，VPNNap 根据盖子是否合上处理 VPN 和睡眠。**无需安装 SleepWatcher。**

1. 在 Codex 桌面端设置中开启「运行时防止睡眠」（Prevent sleep while running），确认 VPN 已连接。关闭 VPNNap 的「合盖保持运行」，打开菜单第三行的「Codex 自动模式」并完成管理员授权。
2. 启动 Codex 任务。等 VPNNap 从「待命」变为「工作中」再锁屏合盖。VPNNap 根据 Codex 的防睡眠信号判断任务状态，等待输入时可能误判为空闲。
3. 检测到工作后，信号连续消失 **60 秒** 才会触发下一步。新任务会取消倒计时。

倒计时结束时，如果**盖子已合上**，VPNNap 会尝试断开 VPN 并请求睡眠。如果**盖子开着**，则按「开盖时任务结束后」菜单中的选择执行。

| 开盖选项 | 倒计时结束后 |
| --- | --- |
| 保留 VPN（默认） | 不改代理，只恢复系统睡眠策略 |
| 仅断开 VPN | 尝试断开并恢复系统睡眠策略，不主动请求睡眠 |
| 断开 VPN 并休眠 | 尝试断开并请求睡眠，即使屏幕仍开着 |

图标中间的小圆点表示自动模式已打开。自动模式会暂时接管两个手动开关。关闭模式或退出应用时，VPNNap 会恢复开关原设置并保留开盖选项。每次重启 VPNNap 后，需手动重新开启自动模式。

VPNNap 只读取 Codex 桌面进程的系统防睡眠信号，不读取对话内容，也不会主动连接 VPN。CLI 任务和其他应用不在检测范围内。

自动模式通过 Clash Verge Rev 的 Mihomo 本地 Unix 套接字访问 `/configs`，只处理 TUN 和 `Wi-Fi` 下指向该核心本机端口的 HTTP、HTTPS 和 SOCKS 代理。套接字必须属于当前用户。接口不可用或检测到其他代理时会跳过断开，仍按所选策略处理睡眠。

**断开可能失败或只完成一部分。** 取消后续操作无法撤回已生效的更改。请在「查看运行日志」中核对结果。关闭代理后应用可能直连网络，需要始终通过 VPN 联网时请勿开启自动模式。

## 首次配置自动断开

以下步骤适用于手动开关「自动断开 VPN」。只安装 App 时，闪电盾即使亮起也不会触发睡眠脚本。它显示开关设置，无法反映脚本是否已安装或 VPN 是否连通。

以下配置以 Clash Verge Rev **2.6.0** 和 SleepWatcher **2.2.1** 为例。已有同版脚本的 Mac 无需重复安装。

### 先核对代理设置

- 网络服务名为 `Wi-Fi`。脚本会关闭该服务的 HTTP、HTTPS 和 SOCKS 代理，可能影响其他代理工具。关闭代理后，应用仍可能直连网络。需要始终通过 VPN 联网的设备请勿启用。
- Clash Verge Rev 的全局快捷键分别为 `⌘U`（系统代理）和 `⌘T`（TUN）。请确认快捷键已生效，否则按键可能发给前台应用。模拟按键可能需要辅助功能权限。
- Mihomo 本地控制套接字路径为 `/tmp/verge/verge-mihomo.sock`。设置不同时，请先调整[睡眠脚本](../hooks/sleep.zsh)和[唤醒脚本](../hooks/wakeup.zsh)。

### 安装睡眠脚本

安装 [Homebrew](https://brew.sh/zh-cn/) 后，在解压出的 `VPNNap` 文件夹中打开终端，执行以下命令。已有 SleepWatcher 可跳过第一条。

```sh
brew install sleepwatcher
zsh hooks/install.zsh && brew services start sleepwatcher
```

如果已有 `~/.sleep` 或 `~/.wakeup`，安装脚本会停止并保留原文件。请先备份、手动合并已有任务，确认后再启动服务。

### 检查是否生效

关闭「Codex 自动模式」和「合盖保持运行」，打开「自动断开 VPN」，让 Mac 进入睡眠。唤醒后等几秒，点击「查看运行日志」，对照 Clash Verge 的系统代理和 TUN 开关检查结果。

脚本在系统睡眠时尝试关闭代理和 TUN，唤醒 5 秒后再试一次，防止客户端重新打开代理。下次使用时需要手动连接 VPN。

如果两个手动开关同时开启，或其他程序阻止了睡眠，合盖本身不会触发自动断开。

## 卸载

如已启用「Codex 自动模式」，请先关闭它。关闭两个手动开关，取消「登录时启动 VPNNap」，退出并移除应用。SleepWatcher 会独立运行。请恢复原有的 `~/.sleep`、`~/.wakeup`，或仅移除 VPNNap 添加的内容。

## 测试范围

- 在 M5 MacBook Air（macOS 27.2.1）上，原生 `arm64` 和通过 Rosetta 2 运行的 `x86_64` 版本均通过菜单栏自测。
- 自动模式测试模拟 Codex 工作和空闲、倒计时中恢复工作、合盖和开盖处理，以及 Clash 代理和 TUN 的状态变化。电源恢复和低电量退出也使用模拟测试。
- 模拟测试不会实际合盖、切换代理或让 Mac 睡眠。尚未在 Intel 真机或 macOS 14 上验证。建议先用短任务确认本机表现。

## 从源码构建

在源码仓库根目录运行。需要支持两种 Mac 架构的 Swift 6 工具链和 macOS SDK。测试还需要 Python 3 和图形登录会话。

```sh
zsh build.sh
python3 test.py
```

构建生成 `VPNNap.app`。测试使用临时目录、模拟代理接口和模拟电源命令，不会修改实际代理或睡眠设置。
