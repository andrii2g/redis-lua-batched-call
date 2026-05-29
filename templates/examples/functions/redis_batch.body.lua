redis.register_function('hmget_batched', function(keys, args)
  if #keys ~= 1 then
    error('hmget_batched: exactly one hash key must be provided')
  end

  if #args == 0 then
    error('hmget_batched: at least one field must be provided')
  end

  return redis_call_batched('HMGET', { keys[1] }, args, {
    chunk_size = 4000,
    group_size = 1,
    reducer = 'concat',
  })
end)
