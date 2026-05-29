-- Usage after build:
-- redis-cli --eval dist/examples/eval/del_batched.lua key1 key2 key3

if #KEYS == 0 then
  error('del_batched: at least one key must be passed through KEYS')
end

if #ARGV ~= 0 then
  error('del_batched: values are not expected in ARGV')
end

return redis_call_batched('DEL', {}, KEYS, {
  chunk_size = 4000,
  group_size = 1,
  reducer = 'sum',
})
