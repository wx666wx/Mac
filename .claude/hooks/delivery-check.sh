#!/bin/bash
# ============================================================
# 交付验收检查 | Delivery Acceptance Check Hook
# 作用: Claude Code Stop 事件触发，做交付验收
# 规则:
#   - 修改了代码/配置/文档但未验证 → 阻止结束，要求验证
#   - 已验证或未改相关文件 → 允许结束
# ============================================================

# 注: 不使用 set -euo pipefail，因为 git diff 在发现差异时 exit 1
# 用 || true 保护关键命令即可

# ---- 配置: 检查的文件类型模式 ----
CODE_PATTERNS='\.(java|py|js|ts|jsx|tsx|go|rs|rb|php|c|cpp|cs|swift|kt|scala|sh)$'
CONFIG_PATTERNS='\.(json|ya?ml|xml|toml|ini|cfg|conf|env|properties)$'
DOC_PATTERNS='\.(md|txt|rst|adoc)$'

# ---- 获取当前修改的文件 ----
# 同时检查 unstaged + staged + untracked，排除 hook 自身目录
WORKTREE_CHANGES=$(git diff --name-only 2>/dev/null || true)
STAGED_CHANGES=$(git diff --cached --name-only 2>/dev/null || true)
UNTRACKED=$(git status --porcelain 2>/dev/null | grep '^?' | sed 's/^? //' || true)

ALL_FILES=$(printf "%s\n%s\n%s" "$WORKTREE_CHANGES" "$STAGED_CHANGES" "$UNTRACKED" \
  | grep -v '^\.claude/' | sort -u | sed '/^$/d')

FILECOUNT=$(echo "$ALL_FILES" | wc -l | tr -d ' ')

if [ "$FILECOUNT" -eq 0 ]; then
  echo '{"systemMessage": "交付验收 ✅ 无文件变更，通过"}'
  exit 0
fi

# ---- 分类文件 ----
CODE_FILES=""
CONFIG_FILES=""
DOC_FILES=""

while IFS= read -r file; do
  [ -z "$file" ] && continue
  if echo "$file" | grep -qE "$CODE_PATTERNS"; then
    CODE_FILES="$CODE_FILES $file"
  elif echo "$file" | grep -qE "$CONFIG_PATTERNS"; then
    CONFIG_FILES="$CONFIG_FILES $file"
  elif echo "$file" | grep -qE "$DOC_PATTERNS"; then
    DOC_FILES="$DOC_FILES $file"
  fi
done <<< "$ALL_FILES"

# 无相关类型文件变更 → 允许结束
if [ -z "$CODE_FILES" ] && [ -z "$CONFIG_FILES" ] && [ -z "$DOC_FILES" ]; then
  echo '{"systemMessage": "交付验收 ✅ 未涉及代码/配置/文档变更，通过"}'
  exit 0
fi

# 仅文档变更 → 宽松处理，允许通过
if [ -z "$CODE_FILES" ] && [ -z "$CONFIG_FILES" ] && [ -n "$DOC_FILES" ]; then
  echo '{"systemMessage": "交付验收 ✅ 仅文档变更，无需额外验证，通过"}'
  exit 0
fi

# ---- 检查验证证据 ----
VERIFIED=false

# 方式1: 对 Java 项目，检查 .class 文件是否比源文件新
if [ "$VERIFIED" = false ]; then
  for src_file in $CODE_FILES; do
    if [[ "$src_file" == *.java ]]; then
      class_name="${src_file%.java}.class"
      found=$(find . -name "$class_name" -newer "$src_file" -type f 2>/dev/null | head -1)
      if [ -n "$found" ]; then
        VERIFIED=true
        break
      fi
    fi
  done
fi

# 方式2: 存在 build 输出目录说明项目已有基础构建
if [ "$VERIFIED" = false ]; then
  for dir in target build dist out; do
    if [ -d "$dir" ]; then
      # 检查是否有比源码新的构建产物
      for src_file in $CODE_FILES; do
        newer=$(find "$dir" -newer "$src_file" -type f 2>/dev/null | head -1)
        if [ -n "$newer" ]; then
          VERIFIED=true
          break 2
        fi
      done
      # 目录存在但有内容就算
      if [ "$(find "$dir" -type f 2>/dev/null | head -1)" != "" ]; then
        VERIFIED=true
        break
      fi
    fi
  done
fi

# ---- 结果输出 ----
if [ "$VERIFIED" = true ]; then
  echo '{"systemMessage": "交付验收 ✅ 验证已完成，允许结束"}'
  exit 0
fi

# 阻止结束 - 要求 Claude 完成验证
SUMMARY=""
[ -n "$CODE_FILES" ] && SUMMARY="${SUMMARY}\n📝 代码:${CODE_FILES}"
[ -n "$CONFIG_FILES" ] && SUMMARY="${SUMMARY}\n⚙️ 配置:${CONFIG_FILES}"

REASON="⚠️ 交付验收未通过！"
REASON="${REASON}\n\n本轮修改了以下文件（变更在 .claude/ 外）:${SUMMARY}"
REASON="${REASON}\n\n请完成验证步骤后再结束:"
REASON="${REASON}\n1️⃣ 编译检查 — 确认代码可以正常编译"
REASON="${REASON}\n2️⃣ 运行测试 — 执行现有测试确保功能正常"
REASON="${REASON}\n3️⃣ 功能验证 — 确认修改行为符合预期"
REASON="${REASON}\n\n验证通过后即可结束。"
REASON="${REASON//\"/\\\"}"  # escape double quotes for JSON
REASON="${REASON//$'\n'/\\n}"  # escape newlines for JSON

echo "{\"continue\":false,\"stopReason\":\"${REASON}\"}"
exit 0
