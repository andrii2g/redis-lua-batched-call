def test_mset_preserves_key_value_pairs_and_returns_ok(redis_client, eval_script):
    keys = []
    values = []

    for i in range(2003):
        keys.append(f"mk:{i}")
        values.append(f"mv:{i}")

    result = eval_script(
        """
local function interleave(keys, values)
  if #keys ~= #values then
    error('number of keys must equal number of values')
  end

  local out = {}
  for i = 1, #keys do
    out[#out + 1] = keys[i]
    out[#out + 1] = values[i]
  end

  return out
end

return redis_call_batched('MSET', {}, interleave(KEYS, ARGV), {
  chunk_size = 4000,
  group_size = 2,
  reducer = 'status',
})
""",
        keys=keys,
        args=values,
    )

    assert result == "OK"
    assert redis_client.mget(keys) == values
