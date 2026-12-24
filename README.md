# FlClash 定制版

基于 FlClash 0.9.6 和 Concord 核心，加入了双数据源出口 IP 报告、节点评分和批量检测。

- ProxyCheck 展示风险评分与检测标记，IPNet 展示纯净度、网络信息和 DNS 检测。
- 仪表盘显示当前出口评分，代理组可批量检测节点并按当前数据源评分排序。
- 报告随应用语言切换。ProxyCheck 查询使用你在本机配置的密钥。

## 下载安装

登录 GitHub 后，前往 [本项目的发行版](https://github.com/jyfjyta/FlClash/releases)。

**安卓手机优先下载 [ARM64 手机版](https://github.com/jyfjyta/FlClash/releases/download/v0.9.6/FlClash-0.9.6-android-arm64.apk)**，适用于 iQOO 15 等搭载现代骁龙处理器的手机。请按设备选择，附件列表的顺序不代表推荐顺序。

| 系统 | 处理器 | 安装包后缀 |
| --- | --- | --- |
| Windows | Intel 或 AMD 64 位 | `windows-amd64-setup.exe` |
| Windows | ARM64，例如 Snapdragon | `windows-arm64-setup.exe` |
| macOS | Apple 芯片，例如 M1、M2 | `macos-arm64.dmg` |
| macOS | Intel 芯片 | `macos-amd64.dmg` |
| Android | ARM64 手机（iQOO 15 等） | `android-arm64.apk` |
| Android | 仅支持 32 位 ARM 的旧设备 | `android-armv7.apk` |
| Android | Intel / AMD 架构的 x86_64 设备或模拟器 | `android-amd64.apk` |

Windows 可在「设置 → 系统 → 关于」查看系统类型，Mac 可在「关于本机」查看芯片或处理器。发行版附带 SHA-256 校验文件。请通过 GitHub 发行页手动更新，目前应用内更新仍使用此前配置的 Gitee 地址。

## 源码构建

递归克隆以获取 Concord 和 Prism UI。使用 Flutter 3.50.2、Go 1.27.3 和 Concord 锁定的 Rust 工具链。

```bash
git clone --recursive https://github.com/jyfjyta/FlClash.git
cd FlClash
flutter pub get
dart tool/package.dart macos --arch arm64 --targets dmg
```

Intel Mac 将 `--arch` 改成 `amd64`。Windows 在对应架构的 Windows 主机安装 Inno Setup 后运行 `dart tool/package.dart windows --targets exe`。产物位于 `dist/`。

上游项目为 [Concord Net / FlClash](https://github.com/concord-net/FlClash)。本项目遵循 [GPL-3.0](LICENSE)。
