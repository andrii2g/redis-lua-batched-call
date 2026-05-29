-- Usage after build:
-- redis-cli --eval dist/examples/eval/hmget_batched.lua my_hash , field1 field2 field3

if #KEYS ~= 1 then
  error('hmget_batched: exactly one hash key must be passed through KEYS')
end

if #ARGV == 0 then
  error('hmget_batched: at least one field must be provided')
end

return redis_call_batched('HMGET', { KEYS[1] }, ARGV, {
  chunk_size = 4000,
  group_size = 1,
  reducer = 'concat',
})
