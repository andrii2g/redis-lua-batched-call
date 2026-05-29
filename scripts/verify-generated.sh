#!/usr/bin/env bash
set -euo pipefail

./scripts/build-inline.sh

required_paths=(
  dist/redis_call_batched.inline.lua
  compat/executeRedisCommandInChunks.lua
  dist/compat/executeRedisCommandInChunks.inline.lua
  dist/examples/eval/hmget_batched.lua
  dist/examples/eval/mget_batched.lua
  dist/examples/eval/del_batched.lua
  dist/examples/eval/hset_batched.lua
  dist/examples/eval/mset_batched.lua
  dist/examples/functions/redis_batch.lua
)

for path in "${required_paths[@]}"; do
  git ls-files --error-unmatch "$path" >/dev/null
done

git diff --exit-code -- \
  dist/redis_call_batched.inline.lua \
  compat/executeRedisCommandInChunks.lua \
  dist/compat/executeRedisCommandInChunks.inline.lua \
  dist/examples/eval \
  dist/examples/functions

test -z "$(git status --porcelain --untracked-files=all -- "${required_paths[@]}")"
