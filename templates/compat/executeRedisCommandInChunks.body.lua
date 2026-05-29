-- Deprecated compatibility wrapper for the original gist API.
-- Prefer redis_call_batched(command, fixed_args, batched_args, options).

local function executeRedisCommandInChunks(command, key, args)
  local fixed_args = {}

  if key ~= nil and tostring(key) ~= '' then
    fixed_args = { key }
  end

  return redis_call_batched(command, fixed_args, args, {
    chunk_size = 4000,
    group_size = 1,
    reducer = 'concat',
  })
end
