#!/usr/bin/env bash
# =============================================================================
# patch-for-termux.sh
# 为 DeepSeek-TUI 在 Android/Termux 环境下的编译打依赖补丁
#
# 用法：bash scripts/patch-for-termux.sh
# 需要先执行过 `cargo fetch` 或在项目目录中，确保 Cargo 注册表已下载。
#
# 所有补丁文件存储在项目的 patches/ 目录下，脚本本身不包含内联数据。
# =============================================================================
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_DIR="$(cd "${SCRIPT_DIR}/.." && pwd)"
PATCHES_DIR="${PROJECT_DIR}/patches"

# ---- 自动检测 Cargo 注册表路径 ----
REGISTRY=""
for candidate in \
    "${CARGO_HOME:-${HOME}/.cargo}/registry/src" \
    "${HOME}/.cargo/registry/src"; do
    if [ -d "${candidate}" ]; then
        # 找到 crates.io 索引目录（名称可能因 Rust 版本而异）
        for idx in "${candidate}"/index.crates.io-*; do
            if [ -d "${idx}" ]; then
                REGISTRY="${idx}"
                break 2
            fi
        done
    fi
done

if [ -z "${REGISTRY}" ]; then
    echo "==> 错误：未找到 Cargo 注册表"
    echo "    请先执行: cargo fetch"
    echo "    或确保已安装 Rust 并至少运行过一次 cargo build"
    exit 1
fi

ARBOARD_DIR="${REGISTRY}/arboard-3.6.1/src/platform/linux"
RUSTLS_DIR="${REGISTRY}/rustls-platform-verifier-0.6.2/src/verification"

echo "==> Termux/Android 依赖补丁脚本"
echo "    Cargo 注册表: ${REGISTRY}"
echo "    补丁文件目录: ${PATCHES_DIR}"
echo ""

# ---- 补丁 1: arboard x11.rs ----
echo "[1/3] 修补 arboard x11.rs (替换为 Android 桩实现) ..."

if [ ! -d "${ARBOARD_DIR}" ]; then
    echo "      错误: 找不到 arboard 目录: ${ARBOARD_DIR}"
    echo "      请先执行: cargo fetch"
    exit 1
fi

PATCH_X11="${PATCHES_DIR}/arboard-x11.rs"
if [ ! -f "${PATCH_X11}" ]; then
    echo "      错误: 找不到补丁文件: ${PATCH_X11}"
    exit 1
fi

# 幂等性：已打过补丁则跳过
if [ -f "${ARBOARD_DIR}/x11.rs.bak" ]; then
    echo "      已修补（存在 .bak），跳过"
else
    cp "${ARBOARD_DIR}/x11.rs" "${ARBOARD_DIR}/x11.rs.bak"
    echo "      已备份: x11.rs.bak"
    cp "${PATCH_X11}" "${ARBOARD_DIR}/x11.rs"
    echo "      已应用补丁: patches/arboard-x11.rs"
fi

# ---- 补丁 2: arboard mod.rs ----
echo "[2/3] 修补 arboard mod.rs (添加 cfg 守卫) ..."

AB_MOD="${ARBOARD_DIR}/mod.rs"
if [ ! -f "${AB_MOD}" ]; then
    echo "      错误: 找不到文件: ${AB_MOD}"
    exit 1
fi

if [ ! -f "${AB_MOD}.bak" ]; then
    cp "${AB_MOD}" "${AB_MOD}.bak"
    echo "      已备份: mod.rs.bak"
fi

# 幂等性检查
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

if [ ! -d "${RUSTLS_DIR}" ]; then
    echo "      错误: 找不到 rustls-platform-verifier 目录: ${RUSTLS_DIR}"
    echo "      请先执行: cargo fetch"
    exit 1
fi

RV_MOD="${RUSTLS_DIR}/mod.rs"
if [ ! -f "${RV_MOD}" ]; then
    echo "      错误: 找不到文件: ${RV_MOD}"
    exit 1
fi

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
