-- Usage after build:
-- redis-cli --eval dist/examples/eval/hset_batched.lua my_hash , field1 value1 field2 value2

if #KEYS ~= 1 then
  error('hset_batched: exactly one hash key must be passed through KEYS')
end

if #ARGV == 0 then
  error('hset_batched: at least one field/value pair must be provided')
end

if #ARGV % 2 ~= 0 then
  error('hset_batched: ARGV must contain field/value pairs')
end

return redis_call_batched('HSET', { KEYS[1] }, ARGV, {
  chunk_size = 4000,
  group_size = 2,
  reducer = 'sum',
})
