-- Safe batched Redis command calls for Redis Lua scripts.
-- Compatibility target: Redis embedded Lua 5.1 and local Lua 5.1-compatible runners.

local function unpack_values(values, first_index, last_index)
  first_index = first_index or 1
  last_index = last_index or #values

  if first_index > last_index then
    return
  end

  return values[first_index], unpack_values(values, first_index + 1, last_index)
end

local DEFAULT_CHUNK_SIZE = 4000

local VALID_REDUCERS = {
  concat = true,
  sum = true,
  status = true,
  last = true,
  collect = true,
}

local function fail(message)
  error('redis_call_batched: ' .. message)
end

local function append_range(dst, src, first_index, last_index)
  for i = first_index, last_index do
    dst[#dst + 1] = src[i]
  end
end

local function assert_table(name, value)
  if type(value) ~= 'table' then
    fail(name .. ' must be a table')
  end
end

local function assert_positive_integer(name, value)
  if type(value) ~= 'number' or value < 1 or math.floor(value) ~= value then
    fail(name .. ' must be a positive integer')
  end
end

local function validate_command(command)
  if type(command) ~= 'string' or command == '' then
    fail('command must be a non-empty string')
  end
end

local function normalize_options(options)
  if options == nil then
    options = {}
  end

  if type(options) ~= 'table' then
    fail('options must be a table when provided')
  end

  local chunk_size = options.chunk_size
  if chunk_size == nil then
    chunk_size = DEFAULT_CHUNK_SIZE
  end

  local group_size = options.group_size
  if group_size == nil then
    group_size = 1
  end

  local reducer = options.reducer
  if reducer == nil then
    reducer = 'concat'
  end

  local allow_empty = options.allow_empty
  if allow_empty == nil then
    allow_empty = false
  end

  assert_positive_integer('chunk_size', chunk_size)
  assert_positive_integer('group_size', group_size)

  if type(reducer) ~= 'string' or VALID_REDUCERS[reducer] ~= true then
    fail('unsupported reducer: ' .. tostring(reducer))
  end

  if type(allow_empty) ~= 'boolean' then
    fail('allow_empty must be a boolean')
  end

  local aligned_chunk_size = chunk_size - (chunk_size % group_size)

  if aligned_chunk_size < group_size then
    fail('chunk_size must be at least group_size after alignment')
  end

  return {
    chunk_size = aligned_chunk_size,
    group_size = group_size,
    reducer = reducer,
    allow_empty = allow_empty,
  }
end

local function initial_state_for(reducer)
  if reducer == 'concat' then
    return {}
  end

  if reducer == 'sum' then
    return 0
  end

  if reducer == 'collect' then
    return {}
  end

  if reducer == 'status' or reducer == 'last' then
    return nil
  end

  fail('unsupported reducer: ' .. tostring(reducer))
end

local function empty_result_for(reducer)
  if reducer == 'concat' then
    return {}
  end

  if reducer == 'sum' then
    return 0
  end

  if reducer == 'collect' then
    return {}
  end

  fail('no neutral empty result for reducer ' .. tostring(reducer))
end

local function reduce_reply(state, reply, reducer)
  if reducer == 'concat' then
    if type(reply) ~= 'table' or reply.ok ~= nil or reply.err ~= nil then
      fail('concat reducer expects an array reply')
    end

    append_range(state, reply, 1, #reply)
    return state
  end

  if reducer == 'sum' then
    if type(reply) ~= 'number' or math.floor(reply) ~= reply then
      fail('sum reducer expects an integer reply')
    end

    return state + reply
  end

  if reducer == 'status' then
    if type(reply) == 'table' and reply.ok == 'OK' then
      return { ok = 'OK' }
    end

    if type(reply) == 'table' and reply.ok ~= nil then
      fail('status reducer expects exactly OK status reply, got: ' .. tostring(reply.ok))
    end

    fail('status reducer expects exactly OK status reply')
  end

  if reducer == 'last' then
    return reply
  end

  if reducer == 'collect' then
    state[#state + 1] = reply
    return state
  end

  fail('unsupported reducer: ' .. tostring(reducer))
end

local function redis_call_batched(command, fixed_args, batched_args, options)
  validate_command(command)

  if fixed_args == nil then
    fixed_args = {}
  end

  assert_table('fixed_args', fixed_args)
  assert_table('batched_args', batched_args)

  local normalized = normalize_options(options)
  local chunk_size = normalized.chunk_size
  local group_size = normalized.group_size
  local reducer = normalized.reducer
  local batched_len = #batched_args

  if batched_len == 0 then
    if not normalized.allow_empty then
      fail('batched_args must not be empty unless options.allow_empty is true')
    end

    return empty_result_for(reducer)
  end

  if batched_len % group_size ~= 0 then
    fail('batched_args length must be divisible by group_size')
  end

  local final_reply = initial_state_for(reducer)

  for first_index = 1, batched_len, chunk_size do
    local last_index = math.min(first_index + chunk_size - 1, batched_len)
    local call_args = {}

    append_range(call_args, fixed_args, 1, #fixed_args)
    append_range(call_args, batched_args, first_index, last_index)

    local batch_reply = redis.call(command, unpack_values(call_args))
    final_reply = reduce_reply(final_reply, batch_reply, reducer)
  end

  return final_reply
end
-- Usage after build:
-- redis-cli --eval dist/examples/eval/mset_batched.lua key1 key2 key3 , value1 value2 value3

local function interleave_keys_and_values(keys, values)
  if #keys == 0 then
    error('mset_batched: at least one key/value pair must be provided')
  end

  if #keys ~= #values then
    error('mset_batched: number of keys must equal number of values')
  end

  local out = {}

  for i = 1, #keys do
    out[#out + 1] = keys[i]
    out[#out + 1] = values[i]
  end

  return out
end

local key_value_args = interleave_keys_and_values(KEYS, ARGV)

return redis_call_batched('MSET', {}, key_value_args, {
  chunk_size = 4000,
  group_size = 2,
  reducer = 'status',
})
