# DeepSeek TUI Termux

> 原生 [DeepSeek TUI][upstream] **Termux / Android ARM64** 移植版。

[upstream]: https://github.com/Hmbown/DeepSeek-TUI

此 fork 跟踪上游 DeepSeek TUI，仅携带在 ARM64 Android 设备上编译和运行
所需的 Android/Termux 兼容性补丁。

[![latest release](https://img.shields.io/github/v/release/whao22/DeepSeek-TUI-termux?style=flat-square)](https://github.com/whao22/DeepSeek-TUI-termux)
[![license](https://img.shields.io/github/license/whao22/DeepSeek-TUI-termux?style=flat-square)](./LICENSE)

## 环境要求

- Android 7+ / API 24+
- ARM64 设备 (aarch64, 在Xiaomi 15上进行了测试)
- [Termux](https://termux.dev/)（推荐从 F-Droid 安装）
- Rust 工具链 (rustc >= 1.88, cargo)
- Git, make, binutils, pkg-config, OpenSSL

## 安装

### 从源码编译（推荐）

```bash
# 1. 安装编译依赖
pkg update && pkg upgrade -y
pkg install -y git rust binutils make pkg-config openssl-tool dbus

# 2. 克隆仓库
git clone https://github.com/whao22/DeepSeek-TUI-termux.git
cd DeepSeek-TUI-termux

# 3. 编译（仓库已通过 [patch.crates-io] 包含必要补丁）
cargo build --release

# 4. 验证
./target/release/deepseek --version
./target/release/deepseek exec "你好世界"
```

### 安装到系统路径（可选）

```bash
cp target/release/deepseek target/release/deepseek-tui target/release/deepseek-app-server $PREFIX/bin/
deepseek --version
```

## 项目范围

**此 fork 做什么：**

- 紧密跟踪上游 [Hmbown/DeepSeek-TUI][upstream]
- 仅应用上游未提供的 Android/Termux 兼容性补丁
- 在 `patches/` 中保持干净的 `[patch.crates-io]` 差异，使 `cargo build` 开箱即用
- 构建原生 `aarch64-linux-android` 二进制文件

**此 fork 不做什么：**

- 维护大规模功能分支
- 替代上游 DeepSeek TUI
- 携带与 Termux 兼容性无关的 fork 专属功能

## 当前 Termux 适配补丁

通过 [Cargo.toml](./Cargo.toml) 中的 `[patch.crates-io]` 对三个 crate 进行补丁：

| Crate | 问题 | 修复 |
|-------|------|------|
| `termios` v0.2.2 | 缺少 `target_os = "android"` 条件编译 | 在 `linux` 基础上添加 `android` 支持（[patches/termios](./patches/termios/src/os/mod.rs)） |
| `arboard` v3.6.1 | 剪贴板 crate 排除了 Android；X11/wayland 不可用 | 移除 Android 排除项，提供空 x11.rs 桩实现（[patches/arboard](./patches/arboard/)） |
| `rustls-platform-verifier` v0.6.2 | Android 上依赖 JNI（Termux 中不可用）；`rustls_native_certs` 未为 Android 编译 | 将 Android 切换到 webpki 验证器，内联实现从 Termux 路径加载 PEM CA 证书（[patches/rustls-platform-verifier](./patches/rustls-platform-verifier/)） |

## 配置

编译完成后，设置您的 DeepSeek API 密钥：

```bash
mkdir -p ~/.deepseek
cat > ~/.deepseek/config.toml << EOF
api_key = "sk-your-api-key-here"
model = "deepseek-chat"
EOF
```

在 Termux 上如需指定 CA 证书路径：

```bash
export SSL_CERT_FILE=/data/data/com.termux/files/usr/etc/tls/cert.pem
```

## 文档

- [上游 README][upstream]
- [上游安装指南](https://github.com/Hmbown/DeepSeek-TUI/blob/main/docs/INSTALL.md)
- [中文 README](./README.zh.md)

## 联系方式

这是由 [whao22](https://github.com/whao22) 维护的 Termux/Android 专用 fork。

- Fork 相关问题（编译、打包、Termux 特有 bug）：请在 [本仓库](https://github.com/whao22/DeepSeek-TUI-termux/issues) 提交 Issue

对于非 Termux/Android 特定的上游相关问题，请提交至
[Hmbown/DeepSeek-TUI](https://github.com/Hmbown/DeepSeek-TUI)。

## 许可证

本项目沿用上游 DeepSeek TUI 的 MIT 许可证。

- 原作：[Hmbown](https://github.com/Hmbown) 及贡献者
- Termux 移植：最小化 Android 兼容性补丁

详见 [LICENSE](./LICENSE)。
