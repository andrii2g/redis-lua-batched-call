# redis-lua-batched-call

Safe batched `redis.call(...)` execution for Redis Lua scripts and Redis Functions.

This project is a maintained refactor of an old gist named `executeRedisCommandInChunks.lua`. The original snippet avoided Lua `unpack(...)` failures by splitting large Redis command argument lists into smaller batches. This repository keeps that idea, but turns it into a tested helper with command-specific reducers, pair-safe batching, generated self-contained examples, strict OK status semantics, and Redis Functions support.

## Why batching is needed

Redis Lua scripts often call Redis commands with many arguments. Expanding a large Lua table with `unpack(...)` can hit argument or stack limits inside Redis's embedded Lua 5.1 runtime. This helper avoids that by splitting one large logical call into multiple bounded `redis.call(...)` invocations and then combining the replies in a command-aware way.

Batching solves argument expansion limits. It does not make large scripts asynchronous or non-blocking.

## Quick start

For a large `HMGET`:

```lua
return redis_call_batched('HMGET', { KEYS[1] }, ARGV, {
  reducer = 'concat',
})
```

Generated copy-paste-ready examples live under `dist/examples/`.

## API

```lua
local reply = redis_call_batched(command, fixed_args, batched_args, options)
```

- `command`: non-empty Redis command string.
- `fixed_args`: table of arguments prepended to every batch.
- `batched_args`: table of arguments to split into batches.
- `options.chunk_size`: maximum batched arguments per call, default `4000`.
- `options.group_size`: adjacent items that must stay together, default `1`.
- `options.reducer`: `concat`, `sum`, `status`, `last`, or `collect`, default `concat`.
- `options.allow_empty`: default `false`. When `true`, only `concat`, `sum`, and `collect` may return neutral empty values.

## Reducers

| Reducer | Use for | Result |
|---|---|---|
| `concat` | Array replies such as `HMGET`, `MGET` | One combined array |
| `sum` | Integer replies such as `DEL`, `UNLINK`, `HSET`, `SADD` | Sum of batch replies |
| `status` | Status replies such as `MSET` | Exact `{ ok = 'OK' }` internally; Redis-visible final status |
| `last` | Commands where only the final reply matters | Last batch reply |
| `collect` | Debugging or custom post-processing | Array of batch replies |

## Empty input policy

Empty `batched_args` is an error by default. This avoids silently claiming success for commands like `MSET` where no Redis call would actually run.

Only enable `allow_empty = true` when an application intentionally treats an empty read list as an empty result:

```lua
return redis_call_batched('MGET', {}, KEYS, {
  reducer = 'concat',
  allow_empty = true,
})
```

Do not use `allow_empty = true` to fake success for write commands.

## Examples

- `dist/examples/eval/hmget_batched.lua`
- `dist/examples/eval/mget_batched.lua`
- `dist/examples/eval/del_batched.lua`
- `dist/examples/eval/hset_batched.lua`
- `dist/examples/eval/mset_batched.lua`
- `dist/examples/functions/redis_batch.lua`

## Redis scripting safety notes

### Keys must be declared as keys

Pass Redis keys through `KEYS`, not `ARGV` or nested structures.

Good:

```lua
redis_call_batched('MGET', {}, KEYS, { reducer = 'concat' })
```

Risky:

```lua
redis_call_batched('MGET', {}, ARGV, { reducer = 'concat' })
```

### Scripts block Redis while running

Batching avoids `unpack(...)` overflow. It does not make a script non-blocking.

### Validate before writing

For write commands, validate input lengths and grouping before the first `redis.call(...)`. Redis script atomicity is not SQL-style rollback.

### Choose reducers by command reply type

Use `concat` for array replies, `sum` for integer replies, and `status` for commands that return OK.

## Compatibility wrapper

The deprecated gist-style API remains available through the generated compatibility wrapper:

- `compat/executeRedisCommandInChunks.lua`
- `dist/compat/executeRedisCommandInChunks.inline.lua`

It is suitable for array-returning commands such as `HMGET` and `MGET`. It is not appropriate for integer- or status-returning commands without rewriting the reducer choice.

## Build

```bash
./scripts/build-inline.sh
./scripts/verify-generated.sh
```

## Testing

Start Redis locally, then run:

```bash
./scripts/build-inline.sh
python -m pytest tests
```

The test suite is Redis-backed only. It verifies the generated inline helper and generated examples through real `EVAL` calls.

### Docker Compose / WSL

For a containerized test run from WSL:

```bash
docker compose up --build tests
```

This starts:

- `redis`: Redis 7 with a health check
- `tests`: a Python 3.12 container that mounts the repository, builds generated Lua artifacts, and runs `pytest`

If you want Redis to stay running separately:

```bash
docker compose up -d redis
docker compose run --rm tests
```

The Redis container is exposed on host port `6380` to avoid conflicts with an existing local Redis on `6379`.

## Origin and references

- Original gist: <https://gist.github.com/Andrey2G/2497e4057da3774d3b8de2e1991502ab>
- Redis Lua scripting intro: <https://redis.io/docs/latest/develop/programmability/eval-intro/>
- Redis Lua API: <https://redis.io/docs/latest/develop/programmability/lua-api/>
- Redis EVAL: <https://redis.io/docs/latest/commands/eval/>
- Redis Functions intro: <https://redis.io/docs/latest/develop/programmability/functions-intro/>
- Lua 5.1 manual: <https://www.lua.org/manual/5.1/>
