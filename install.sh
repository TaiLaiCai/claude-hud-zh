#!/usr/bin/env bash
# install.sh — 安装 claude-hud 自动汉化
# 1. 立即应用汉化补丁
# 2. 注册 launchd 任务，监控插件更新并自动重新汉化

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PATCH_SCRIPT="$SCRIPT_DIR/patch-zh.sh"
PLIST_LABEL="com.sandlabs.claude-hud-zh"
PLIST_PATH="$HOME/Library/LaunchAgents/${PLIST_LABEL}.plist"
WATCH_DIR="$HOME/.claude/plugins/cache/claude-hud/claude-hud"

chmod +x "$PATCH_SCRIPT"

# 立即应用补丁
"$PATCH_SCRIPT" --force

# 写入 launchd plist（每 5 分钟检查一次）
cat > "$PLIST_PATH" <<EOF
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN"
  "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
  <key>Label</key>
  <string>${PLIST_LABEL}</string>
  <key>ProgramArguments</key>
  <array>
    <string>${PATCH_SCRIPT}</string>
  </array>
  <key>StartInterval</key>
  <integer>604800</integer>
  <key>RunAtLoad</key>
  <true/>
  <key>StandardOutPath</key>
  <string>${HOME}/.claude/plugins/cache/claude-hud/.zh_patch.log</string>
  <key>StandardErrorPath</key>
  <string>${HOME}/.claude/plugins/cache/claude-hud/.zh_patch.log</string>
</dict>
</plist>
EOF

# 加载（如果已存在先卸载）
launchctl unload "$PLIST_PATH" 2>/dev/null || true
launchctl load -w "$PLIST_PATH"

echo ""
echo "✓ 安装完成"
echo "  补丁脚本: $PATCH_SCRIPT"
echo "  launchd 任务: $PLIST_LABEL (每 7 天检查一次更新)"
echo ""
echo "卸载方法:"
echo "  launchctl unload $PLIST_PATH && rm $PLIST_PATH"
