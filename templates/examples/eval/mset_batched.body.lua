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
