# DeepSeek TUI Termux

> Native [DeepSeek TUI][upstream] for **Termux / Android ARM64**.

[upstream]: https://github.com/Hmbown/DeepSeek-TUI

This fork tracks upstream DeepSeek TUI and carries only the Android/Termux
compatibility delta needed to build and run it on ARM64 Android devices.

[![latest release](https://img.shields.io/github/v/release/whao22/DeepSeek-TUI-termux?style=flat-square)](https://github.com/whao22/DeepSeek-TUI-termux)
[![license](https://img.shields.io/github/license/whao22/DeepSeek-TUI-termux?style=flat-square)](./LICENSE)

## Requirements

- Android 7+ / API 24+
- ARM64 device (aarch64, test on Xiaomi 15)
- [Termux](https://termux.dev/) (latest from F-Droid)
- Rust toolchain (rustc >= 1.88, cargo)
- Git, make, binutils, pkg-config, OpenSSL

## Install

### Build from source (recommended)

```bash
# 1. Install build dependencies
pkg update && pkg upgrade -y
pkg install -y git rust binutils make pkg-config openssl-tool dbus

# 2. Clone this repo
git clone https://github.com/whao22/DeepSeek-TUI-termux.git
cd DeepSeek-TUI-termux

# 3. Build (the repo includes the necessary patches via [patch.crates-io])
cargo build --release

# 4. Verify
./target/release/deepseek --version
./target/release/deepseek exec "hello world"
```

### Install system-wide (optional)

```bash
cp target/release/deepseek target/release/deepseek-tui target/release/deepseek-app-server $PREFIX/bin/
deepseek --version
```

## Scope

**What this fork does:**

- tracks upstream [Hmbown/DeepSeek-TUI][upstream] closely
- applies only the compatibility patches upstream does not ship for Android/Termux
- keeps a clean `[patch.crates-io]` delta in `patches/` so `cargo build` works out of the box
- builds native `aarch64-linux-android` binaries

**What this fork does not do:**

- maintain a broad feature fork
- replace upstream DeepSeek TUI
- carry fork-only product features unrelated to Termux compatibility

## Current Termux Delta

Three crates are patched via `[patch.crates-io]` in [Cargo.toml](./Cargo.toml):

| Crate | Issue | Fix |
|-------|-------|-----|
| `termios` v0.2.2 | Missing `target_os = "android"` gate | Added `android` alongside `linux` in [patches/termios](./patches/termios/src/os/mod.rs) |
| `arboard` v3.6.1 | Clipboard crate excludes Android; X11/wayland not available | Removed Android exclusion, provided empty x11.rs stub in [patches/arboard](./patches/arboard/) |
| `rustls-platform-verifier` v0.6.2 | Relies on JNI on Android (not available in Termux); `rustls_native_certs` crate not compiled for Android | Switched Android to webpki verifier, inlined PEM CA certificate loading from Termux paths in [patches/rustls-platform-verifier](./patches/rustls-platform-verifier/) |

## Configuration

After building, set up your DeepSeek API key:

```bash
mkdir -p ~/.deepseek
cat > ~/.deepseek/config.toml << EOF
api_key = "sk-your-api-key-here"
model = "deepseek-chat"
EOF
```

For CA certificates on Termux, set `SSL_CERT_FILE` if needed:

```bash
export SSL_CERT_FILE=/data/data/com.termux/files/usr/etc/tls/cert.pem
```

## Documentation

- [Upstream README][upstream]
- [Upstream install docs](https://github.com/Hmbown/DeepSeek-TUI/blob/main/docs/INSTALL.md)

## Contact

This is a Termux/Android-focused fork maintained by [whao22](https://github.com/whao22).

- Fork issues (build, packaging, Termux-specific bugs): open an issue on [this repo](https://github.com/whao22/DeepSeek-TUI-termux/issues)

For upstream-relevant issues that are not Termux/Android specific, please open them on
[Hmbown/DeepSeek-TUI](https://github.com/Hmbown/DeepSeek-TUI).

## License

This project remains under the MIT License inherited from upstream DeepSeek TUI.

- Original work: [Hmbown](https://github.com/Hmbown) and contributors
- Termux port: minimal Android compatibility patches

See [LICENSE](./LICENSE).
