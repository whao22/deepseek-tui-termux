# DeepSeek TUI Termux

> [DeepSeek TUI][upstream] を **Termux / Android ARM64** 向けに移植。

[upstream]: https://github.com/Hmbown/DeepSeek-TUI

このフォークは上流の DeepSeek TUI を追跡し、ARM64 Android デバイス上で
ビルド・実行するために必要な Android/Termux 互換性パッチのみを適用しています。

[![latest release](https://img.shields.io/github/v/release/whao22/DeepSeek-TUI-termux?style=flat-square)](https://github.com/whao22/DeepSeek-TUI-termux)
[![license](https://img.shields.io/github/license/whao22/DeepSeek-TUI-termux?style=flat-square)](./LICENSE)

## 必要条件

- Android 7 以上 / API 24+
- ARM64 デバイス (aarch64, Xiaomi 15 でテスト済み)
- [Termux](https://termux.dev/)（F-Droid 版推奨）
- Rust ツールチェイン (rustc >= 1.88, cargo)
- Git, make, binutils, pkg-config, OpenSSL

## インストール

### ソースからビルド（推奨）

```bash
# 1. ビルド依存パッケージのインストール
pkg update && pkg upgrade -y
pkg install -y git rust binutils make pkg-config openssl-tool dbus

# 2. リポジトリのクローン
git clone https://github.com/whao22/DeepSeek-TUI-termux.git
cd DeepSeek-TUI-termux

# 3. ビルド（必要なパッチは [patch.crates-io] で適用済み）
cargo build --release

# 4. 動作確認
./target/release/deepseek --version
./target/release/deepseek exec "こんにちは"
```

### システム全体にインストール（任意）

```bash
cp target/release/deepseek target/release/deepseek-tui target/release/deepseek-app-server $PREFIX/bin/
deepseek --version
```

## 対象範囲

**このフォークが行うこと:**

- 上流 [Hmbown/DeepSeek-TUI][upstream] を密に追跡
- Android/Termux 向けに上流が提供していない互換性パッチのみを適用
- `patches/` ディレクトリに `[patch.crates-io]` 差分を保持し、`cargo build` がそのまま動作
- ネイティブ `aarch64-linux-android` バイナリをビルド

**このフォークが行わないこと:**

- 広範な機能フォークの維持
- 上流 DeepSeek TUI の置き換え
- Termux 互換性と無関係なフォーク固有機能の追加

## 現在の Termux 向け差分

[Cargo.toml](./Cargo.toml) の `[patch.crates-io]` により3つのクレートにパッチを適用：

| クレート | 問題 | 修正内容 |
|----------|------|----------|
| `termios` v0.2.2 | `target_os = "android"` ゲートが欠落 | `linux` に加えて `android` を追加（[patches/termios](./patches/termios/src/os/mod.rs)） |
| `arboard` v3.6.1 | クリップボードクレートが Android を除外; X11/wayland 未対応 | Android 除外を削除、空の x11.rs スタブを提供（[patches/arboard](./patches/arboard/)） |
| `rustls-platform-verifier` v0.6.2 | Android で JNI に依存（Termux では利用不可）; `rustls_native_certs` が Android 向け未コンパイル | Android を webpki 検証器に切り替え、Termux パスから PEM CA 証明書読み込みをインライン実装（[patches/rustls-platform-verifier](./patches/rustls-platform-verifier/)） |

## 設定

ビルド後、DeepSeek API キーを設定してください：

```bash
mkdir -p ~/.deepseek
cat > ~/.deepseek/config.toml << EOF
api_key = "sk-your-api-key-here"
model = "deepseek-chat"
EOF
```

Termux 上で CA 証明書が必要な場合は `SSL_CERT_FILE` を設定：

```bash
export SSL_CERT_FILE=/data/data/com.termux/files/usr/etc/tls/cert.pem
```

## ドキュメント

- [上流 README][upstream]
- [上流インストールガイド](https://github.com/Hmbown/DeepSeek-TUI/blob/main/docs/INSTALL.md)
- [日本語 README](./README.ja.md)

## 連絡先

このフォークは [whao22](https://github.com/whao22) によってメンテナンスされている Termux/Android 向けフォークです。

- フォークの Issue（ビルド、パッケージング、Termux 固有のバグ）: [このリポジトリの Issue](https://github.com/whao22/DeepSeek-TUI-termux/issues) を作成してください

Termux/Android 固有でない上流に関連する Issue については、
[Hmbown/DeepSeek-TUI](https://github.com/Hmbown/DeepSeek-TUI) に作成してください。

## ライセンス

このプロジェクトは上流 DeepSeek TUI から継承した MIT ライセンスの下にあります。

- 原作: [Hmbown](https://github.com/Hmbown) およびコントリビューター
- Termux 移植: 最小限の Android 互換性パッチ

[LICENSE](./LICENSE) を参照してください。
