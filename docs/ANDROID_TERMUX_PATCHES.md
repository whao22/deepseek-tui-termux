# Android / Termux 适配补丁说明

> 本文档记录 DeepSeek-TUI 在 Android (Termux) 环境下编译所需的依赖补丁，
> 以及与上游 [Hmbown/DeepSeek-TUI](https://github.com/Hmbown/DeepSeek-TUI) 的差异。

## 概述

DeepSeek-TUI 的上游源码本身是跨平台的，可以在 Linux / macOS / Windows 上直接编译。
但在 **Android (Termux)** 环境下，部分依赖 crate 假设了完整 Linux 桌面环境（X11 剪贴板、
Android JNI 证书验证等），这些在 Termux 中不可用，需要打补丁。

**重要：所有补丁打在 Cargo 注册表缓存目录**
(`~/.cargo/registry/src/index.crates.io-*/`) 中的依赖 crate 上，DeepSeek-TUI
自身源码未做任何修改。

## 补丁清单

### 补丁 1：arboard — 剪贴板适配

**涉及文件：**
- `~/.cargo/registry/src/.../arboard-3.6.1/src/platform/linux/x11.rs`
- `~/.cargo/registry/src/.../arboard-3.6.1/src/platform/linux/mod.rs`

**问题：**
`arboard` 是 DeepSeek-TUI 用于系统剪贴板操作的 crate。在 Linux 上它通过 X11 或 Wayland
协议访问剪贴板，但 Android/Termux 环境中没有 X11 服务器，也没有 Wayland compositor。
编译时还会引入 `percent_encoding`、`image` 等仅在桌面环境中有用的依赖，这些依赖在
Android 上编译可能遇到问题（如 `image` crate 的某些特性依赖系统库）。

**修改内容：**

1. **`x11.rs`** — 整体替换为 Android 桩实现：
   - 所有剪贴板方法（`get_text`、`set_text`、`get_image`、`get_file_list` 等）
     返回 `Error::Unknown`，描述信息为 `"X11 clipboard not available on Android"`。
   - 这确保了在 Termux 中运行 DeepSeek-TUI 时，任何剪贴板操作都会优雅失败而非崩溃。

2. **`mod.rs`** — 添加 `#[cfg(not(target_os = "android"))]` 条件编译守卫：
   ```rust
   // 修改前
   use percent_encoding::{...};
   
   // 修改后
   #[cfg(not(target_os = "android"))]
   use percent_encoding::{...};
   ```
   同样方式处理了：
   - `use image::ImageEncoder` → 加 `#[cfg(not(target_os = "android"))]`
   - `fn encode_as_png(...)` → 加 `#[cfg(not(target_os = "android"))]`
   - `fn paths_from_uri_list(...)` → 加 `#[cfg(not(target_os = "android"))]`
   - `fn paths_to_uri_list(...)` → 加 `#[cfg(not(target_os = "android"))]`

**为什么不能通过 feature flag 解决：**
`arboard` 没有提供"禁用剪贴板"或"Android 模式"的 feature。`target_os = "android"`
是 Rust 标准条件编译，但 `arboard` 上游没有针对 Android 做适配。在 Android 上
`target_os` 是 `"android"` 而非 `"linux"`，所以 `arboard` 的 Linux 平台代码根本
不会被编译——但我们仍然需要 x11.rs 这个文件存在（因为 `mod.rs` 中有 `mod x11;`
声明），所以替换为桩实现是最干净的方案。

### 补丁 2：rustls-platform-verifier — TLS 证书验证适配

**涉及文件：**
- `~/.cargo/registry/src/.../rustls-platform-verifier-0.6.2/src/verification/mod.rs`

**问题：**
`rustls-platform-verifier` 是 `reqwest` → `rustls` 的 TLS 证书验证后端，
在不同平台上使用不同的证书存储：
- **Linux**：读取系统 CA 证书包（`/etc/ssl/certs` 等）
- **macOS**：使用 Security.framework
- **Windows**：使用 Windows 证书存储
- **Android**：使用 Android 的 `TrustManager`（通过 JNI 调用 Java API）

在 Termux 中，虽然 `target_os = "android"`，但 Termux **不是**一个完整的 Android
Java 运行时——它没有 JNI/Android SDK 支持，`android.rs` 中依赖的 `jni` crate 无法工作。
Termux 更像一个传统的 Linux 用户空间，它有自己的 CA 证书包
（通常位于 `$PREFIX/etc/tls/cert.pem`）。

**修改内容：**

在 `mod.rs` 中注释掉 Android 专用验证器，使 Android 平台回退到 `others` 通用验证器：

```rust
// 修改前
#[cfg(target_os = "android")]
pub(crate) mod android;

#[cfg(target_os = "android")]
pub use android::Verifier;

// 修改后
#[cfg(target_os = "android")]
// [Android patched for Termux] pub(crate) mod android;

#[cfg(target_os = "android")]
// [Android patched for Termux] pub use android::Verifier;
```

同时需要确保 `others` 模块的 cfg 条件不排除 Android。原代码中 `others` 模块的条件是：
```rust
#[cfg(all(
    any(unix, target_arch = "wasm32"),
    not(target_vendor = "apple"),
    not(target_os = "android"),  // ← 移除这一行
))]
```
通过 `sed` 移除 `not(target_os = "android"),`，使 `others` 模块在 Android 上也被编译。

**效果：**
TLS 验证使用 `rustls-native-certs` 的通用路径，它会尝试从以下位置加载 CA 证书：
1. `SSL_CERT_FILE` 环境变量
2. Termux 的 `$PREFIX/etc/tls/cert.pem`
3. 其他标准 Linux 路径

## 构建步骤

### 前提条件

```bash
# 在 Termux 中安装依赖
pkg install rust binutils make openssl-tool
```

### 步骤

1. **克隆仓库**
   ```bash
   cd ~
   git clone https://github.com/whao22/deepseek-tui-termux.git DeepSeek-TUI
   cd DeepSeek-TUI
   ```

2. **应用依赖补丁**（见 `scripts/patch-for-termux.sh`）
   ```bash
   bash scripts/patch-for-termux.sh
   ```

3. **编译**
   ```bash
   cargo build --release
   ```
   编译产物位于 `target/release/deepseek` 和 `target/release/deepseek-tui`。

4. **验证**
   ```bash
   ./target/release/deepseek --version
   ./target/release/deepseek exec "tell a joke"
   ```

## 技术说明

### 为什么 Termux 中 `target_os` 是 `"android"` 而非 `"linux"`？

Rust 的 `target_os` 由目标三元组决定。Termux 使用 `aarch64-linux-android`
目标（64位 ARM），因此 `target_os = "android"`。虽然 Termux 提供了类似 Linux
的用户空间体验，但从编译目标角度看它仍然是 Android。

### 为什么不在 Cargo.toml 中用 `[patch]` 段？

理论上可以在 `Cargo.toml` 中使用 `[patch.crates-io]` 指向自己 fork 的 arboard、
rustls-platform-verifier。但这需要：
- 维护两个额外的 fork 仓库
- 跟踪上游更新并手动合并

当前的 `sed` 补丁方式更轻量，适合个人使用场景。如果未来要提交到上游，
推荐的方式是向 `arboard` 和 `rustls-platform-verifier` 提交 PR 添加 Android/Termux
支持。

### 兼容性

| 特性 | 桌面 Linux | Termux (Android) |
|------|-----------|-------------------|
| TUI 交互 | ✅ | ✅ |
| API 调用 | ✅ | ✅ |
| 剪贴板读/写 | ✅ | ❌ (优雅降级) |
| 系统证书验证 | ✅ | ✅ (通用路径) |
| 文件操作 | ✅ | ✅ |
| Shell 执行 | ✅ | ✅ |

## 与上游的关系

- **上游仓库**：https://github.com/Hmbown/DeepSeek-TUI（版本 0.8.38）
- **本仓库**：https://github.com/whao22/deepseek-tui-termux（上游镜像 + Termux 适配）
- **源码差异**：DeepSeek-TUI 自身源码与上游完全一致，差异仅在构建脚本和依赖补丁中
- **Cargo.lock**：与上游一致（依赖版本锁定相同）
