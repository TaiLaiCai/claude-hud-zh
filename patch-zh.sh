#!/usr/bin/env bash
# patch-zh.sh — 将 claude-hud 状态栏汉化
# 每次 claude-hud 插件更新后自动重新应用

set -euo pipefail

PLUGIN_CACHE="$HOME/.claude/plugins/cache/claude-hud/claude-hud"
MARKER_PREFIX="$HOME/.claude/plugins/cache/claude-hud/.zh_patched"
FORCE="${1:-}"

# 找到最新安装的版本目录
if [ ! -d "$PLUGIN_CACHE" ]; then
  echo "[claude-hud-zh] 插件目录不存在: $PLUGIN_CACHE" >&2
  exit 1
fi

VERSION_DIR=$(ls -d "$PLUGIN_CACHE"/*/dist 2>/dev/null | head -1 | xargs dirname)
if [ -z "$VERSION_DIR" ]; then
  echo "[claude-hud-zh] 未找到 claude-hud 安装版本" >&2
  exit 1
fi

VERSION=$(basename "$VERSION_DIR")
MARKER="${MARKER_PREFIX}_${VERSION}"
DIST="$VERSION_DIR/dist"

# 已打过补丁且非强制模式则跳过
if [ -f "$MARKER" ] && [ "$FORCE" != "--force" ]; then
  exit 0
fi

echo "[claude-hud-zh] 正在汉化 claude-hud v${VERSION} ..."

# 用 Python 做字符串替换（避免 sed/perl 转义问题）
python3 - "$DIST" <<'PYEOF'
import sys, os, re

dist = sys.argv[1]

# 每条规则: (文件相对路径, 原始字符串, 替换字符串)
patches = [
    # identity.js
    ("render/lines/identity.js", "label('Context',",          "label('上下文',"),
    ("render/lines/identity.js", "(in: ${input}, cache: ${cache})", "(输入: ${input}, 缓存: ${cache})"),

    # usage.js
    ("render/lines/usage.js",    "label('Usage',",            "label('用量',"),
    ("render/lines/usage.js",    "⚠ Limit reached",           "⚠ 已达上限"),
    ("render/lines/usage.js",    "resets ${resetTime})",      "${resetTime}后重置)"),
    ("render/lines/usage.js",    "resets in ${reset})",       "${reset}后重置)"),
    ("render/lines/usage.js",    "resets in ${reset}`",       "${reset}后重置`"),

    # environment.js
    ("render/lines/environment.js", "} rules`",               "} 规则`"),
    ("render/lines/environment.js", "} hooks`",               "} 钩子`"),

    # todos-line.js
    ("render/todos-line.js",     "All todos complete",        "所有任务已完成"),

    # project.js
    ("render/lines/project.js",  "out: ${speed.toFixed(1)} tok/s", "输出: ${speed.toFixed(1)} 词/秒"),

    # memory.js
    ("render/lines/memory.js",   "label('Approx RAM',",      "label('约内存使用',"),
]

for rel_path, old, new in patches:
    fpath = os.path.join(dist, rel_path)
    if not os.path.exists(fpath):
        print(f"  [警告] 文件不存在: {rel_path}", flush=True)
        continue
    with open(fpath, "r", encoding="utf-8") as f:
        content = f.read()
    if old not in content:
        # 可能已经打过补丁，跳过
        continue
    content = content.replace(old, new)
    with open(fpath, "w", encoding="utf-8") as f:
        f.write(content)

print("  替换完成", flush=True)
PYEOF

# 写入补丁标记（移除旧版标记）
rm -f "${MARKER_PREFIX}"_*
touch "$MARKER"

echo "[claude-hud-zh] ✓ 汉化完成 (v${VERSION})"
