#!/usr/bin/env bash
# =============================================================================
# patch-for-termux.sh
# 为 DeepSeek-TUI 在 Android/Termux 环境下的编译打依赖补丁
#
# 用法：bash scripts/patch-for-termux.sh
# 需要先执行过 `cargo fetch` 或在项目目录中，确保 Cargo 注册表已下载。
# =============================================================================
set -euo pipefail

REGISTRY="${HOME}/.cargo/registry/src/index.crates.io-1949cf8c6b5b557f"
ARBOARD_DIR="${REGISTRY}/arboard-3.6.1/src/platform/linux"
RUSTLS_DIR="${REGISTRY}/rustls-platform-verifier-0.6.2/src/verification"

echo "==> Termux/Android 依赖补丁脚本"
echo "    Cargo 注册表: ${REGISTRY}"
echo ""

# ---- 补丁 1: arboard x11.rs ----
echo "[1/3] 修补 arboard x11.rs (替换为 Android 桩实现) ..."
if [ ! -f "${ARBOARD_DIR}/x11.rs.bak" ]; then
    cp "${ARBOARD_DIR}/x11.rs" "${ARBOARD_DIR}/x11.rs.bak"
    echo "      已备份: x11.rs.bak"
fi

cat > "${ARBOARD_DIR}/x11.rs" << 'XEOF'
use std::borrow::Cow;
use std::path::{Path, PathBuf};
use crate::Error;
use super::{LinuxClipboardKind, WaitConfig};

#[derive(Debug)]
pub(crate) struct Clipboard;

impl Clipboard {
    pub(crate) fn new() -> Result<Self, Error> {
        Ok(Self)
    }
    pub(crate) fn get_text(&self, _selection: LinuxClipboardKind) -> Result<String, Error> {
        Err(Error::Unknown { description: "X11 clipboard not available on Android".into() })
    }
    #[cfg(feature = "image-data")]
    pub(crate) fn get_image(&self, _selection: LinuxClipboardKind) -> Result<crate::ImageData<'static>, Error> {
        Err(Error::Unknown { description: "X11 clipboard not available on Android".into() })
    }
    pub(crate) fn get_html(&self, _selection: LinuxClipboardKind) -> Result<String, Error> {
        Err(Error::Unknown { description: "X11 clipboard not available on Android".into() })
    }
    pub(crate) fn get_file_list(&self, _selection: LinuxClipboardKind) -> Result<Vec<PathBuf>, Error> {
        Err(Error::Unknown { description: "X11 clipboard not available on Android".into() })
    }
    pub(crate) fn set_text(&self, _text: Cow<str>, _selection: LinuxClipboardKind, _wait: WaitConfig, _exclude: bool) -> Result<(), Error> {
        Err(Error::Unknown { description: "X11 clipboard not available on Android".into() })
    }
    pub(crate) fn set_html(&self, _html: Cow<str>, _alt: Option<Cow<str>>, _selection: LinuxClipboardKind, _wait: WaitConfig, _exclude: bool) -> Result<(), Error> {
        Err(Error::Unknown { description: "X11 clipboard not available on Android".into() })
    }
    #[cfg(feature = "image-data")]
    pub(crate) fn set_image(&self, _image: crate::ImageData<'_>, _selection: LinuxClipboardKind, _wait: WaitConfig, _exclude: bool) -> Result<(), Error> {
        Err(Error::Unknown { description: "X11 clipboard not available on Android".into() })
    }
    pub(crate) fn set_file_list(&self, _file_list: &[impl AsRef<Path>], _selection: LinuxClipboardKind, _wait: WaitConfig, _exclude: bool) -> Result<(), Error> {
        Err(Error::Unknown { description: "X11 clipboard not available on Android".into() })
    }
    pub(crate) fn clear(&self, _selection: LinuxClipboardKind) -> Result<(), Error> {
        Err(Error::Unknown { description: "X11 clipboard not available on Android".into() })
    }
}
XEOF
echo "      完成"


# ---- 补丁 2: arboard mod.rs ----
echo "[2/3] 修补 arboard mod.rs (添加 cfg 守卫) ..."
AB_MOD="${ARBOARD_DIR}/mod.rs"
if [ ! -f "${AB_MOD}.bak" ]; then
    cp "${AB_MOD}" "${AB_MOD}.bak"
    echo "      已备份: mod.rs.bak"
fi

# 仅在尚未修补时执行
if grep -q 'cfg(not(target_os = "android"))' "${AB_MOD}"; then
    echo "      已修补，跳过"
else
    # 包装 percent_encoding 导入
    sed -i 's|^use percent_encoding|#[cfg(not(target_os = "android"))]\nuse percent_encoding|' "${AB_MOD}"
    # 包装 image:: 导入
    sed -i 's|^    use image::|    #[cfg(not(target_os = "android"))]\n    use image::|' "${AB_MOD}"
    # 包装 encode_as_png 函数
    sed -i 's|^fn encode_as_png|#[cfg(not(target_os = "android"))]\nfn encode_as_png|' "${AB_MOD}"
    # 包装 paths_from_uri_list 函数
    sed -i 's|^fn paths_from_uri_list|#[cfg(not(target_os = "android"))]\nfn paths_from_uri_list|' "${AB_MOD}"
    # 包装 paths_to_uri_list 函数
    sed -i 's|^fn paths_to_uri_list|#[cfg(not(target_os = "android"))]\nfn paths_to_uri_list|' "${AB_MOD}"
    echo "      完成"
fi


# ---- 补丁 3: rustls-platform-verifier ----
echo "[3/3] 修补 rustls-platform-verifier (启用通用验证器) ..."
RV_MOD="${RUSTLS_DIR}/mod.rs"
if [ ! -f "${RV_MOD}.bak" ]; then
    cp "${RV_MOD}" "${RV_MOD}.bak"
    echo "      已备份: mod.rs.bak"
fi

if grep -q '\[Android patched for Termux\]' "${RV_MOD}"; then
    echo "      已修补，跳过"
else
    # 移除 others 模块 cfg 中的 not(target_os = "android")
    sed -i 's|not(target_os = "android"),||g' "${RV_MOD}"
    # 注释掉 Android 验证器
    sed -i 's|^pub(crate) mod android;|// [Android patched for Termux] pub(crate) mod android;|' "${RV_MOD}"
    sed -i 's|^pub use android::Verifier;|// [Android patched for Termux] pub use android::Verifier;|' "${RV_MOD}"
    echo "      完成"
fi

echo ""
echo "==== 全部补丁应用完成 ===="
echo "现在可以执行: cargo build --release"
