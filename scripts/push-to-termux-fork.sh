#!/usr/bin/env bash
# =============================================================================
# push-to-termux-fork.sh
# 将 DeepSeek-TUI 代码推送到 whao22/deepseek-tui-termux GitHub 仓库
#
# 用法：bash scripts/push-to-termux-fork.sh
# =============================================================================
set -euo pipefail

REPO_DIR="${HOME}/DeepSeek-TUI"
NEW_REMOTE="https://github.com/whao22/deepseek-tui-termux.git"

echo "==> DeepSeek-TUI Termux Fork 推送脚本"
echo "    仓库: ${NEW_REMOTE}"
echo ""

cd "${REPO_DIR}"

# 1. 检查当前状态
echo "[1/4] 检查当前状态 ..."
if [ -n "$(git status --porcelain 2>/dev/null)" ]; then
    echo "    未提交的变更："
    git status --short
    echo ""
    echo "    正在添加新增文件..."
    git add docs/ANDROID_TERMUX_PATCHES.md
    git add scripts/patch-for-termux.sh
    git add scripts/push-to-termux-fork.sh
    git commit -m "docs: 添加 Android/Termux 适配文档和补丁脚本"
    echo "    已提交"
else
    echo "    工作区干净"
fi

# 2. 设置远程仓库
echo "[2/4] 配置远程仓库 ..."
if git remote get-url termux-fork &>/dev/null; then
    git remote set-url termux-fork "${NEW_REMOTE}"
    echo "    已更新远程: termux-fork -> ${NEW_REMOTE}"
else
    git remote add termux-fork "${NEW_REMOTE}"
    echo "    已添加远程: termux-fork -> ${NEW_REMOTE}"
fi

# 3. 列出将被推送的文件（用于确认）
echo ""
echo "[3/4] 将被推送的文件（排除 .gitignore 内容）："
git ls-files | head -40
echo "    ... (共 $(git ls-files | wc -l) 个文件)"

# 4. 推送
echo ""
echo "[4/4] 推送到 termux-fork ..."
git push -u termux-fork main

echo ""
echo "==== 推送完成 ===="
echo "仓库地址: ${NEW_REMOTE}"
echo ""
echo "如需强制推送（覆盖远程），请使用:"
echo "  git push -f termux-fork main"
