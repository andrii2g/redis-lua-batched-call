#!/usr/bin/env bash
set -euo pipefail

SRC="src/redis_call_batched.lua"
INLINE="dist/redis_call_batched.inline.lua"
COMPAT_BODY="templates/compat/executeRedisCommandInChunks.body.lua"

mkdir -p dist dist/compat dist/examples/eval dist/examples/functions compat

python3 - <<'PYCODE'
from pathlib import Path

src = Path('src/redis_call_batched.lua')
inline = Path('dist/redis_call_batched.inline.lua')

text = src.read_text(encoding='utf-8')
lines = text.splitlines()

if not lines:
    raise SystemExit('src/redis_call_batched.lua is empty')

if lines[-1].strip() != 'return redis_call_batched':
    raise SystemExit('expected final line to be: return redis_call_batched')

inline.write_text('\n'.join(lines[:-1]).rstrip() + '\n', encoding='utf-8')
PYCODE

assemble_eval() {
  local body="$1"
  local out="$2"
  cat "$INLINE" "$body" > "$out"
}

assemble_eval "templates/examples/eval/hmget_batched.body.lua" "dist/examples/eval/hmget_batched.lua"
assemble_eval "templates/examples/eval/mget_batched.body.lua" "dist/examples/eval/mget_batched.lua"
assemble_eval "templates/examples/eval/del_batched.body.lua" "dist/examples/eval/del_batched.lua"
assemble_eval "templates/examples/eval/hset_batched.body.lua" "dist/examples/eval/hset_batched.lua"
assemble_eval "templates/examples/eval/mset_batched.body.lua" "dist/examples/eval/mset_batched.lua"

{
  printf '#!lua name=redis_batch\n\n'
  cat "$INLINE"
  printf '\n'
  cat "templates/examples/functions/redis_batch.body.lua"
} > "dist/examples/functions/redis_batch.lua"

{
  cat "$INLINE"
  printf '\n'
  cat "$COMPAT_BODY"
  printf '\nreturn executeRedisCommandInChunks\n'
} > "compat/executeRedisCommandInChunks.lua"

{
  cat "$INLINE"
  printf '\n'
  cat "$COMPAT_BODY"
} > "dist/compat/executeRedisCommandInChunks.inline.lua"

if grep -R "Inline redis_call_batched helper here\|TODO inline helper\|@include redis_call_batched" dist compat; then
  echo "placeholder text found in generated Lua files" >&2
  exit 1
fi
