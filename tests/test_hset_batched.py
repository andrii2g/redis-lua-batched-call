def test_hset_preserves_field_value_pairs(redis_client, eval_script):
    args = []
    expected = {}

    for i in range(2003):
        field = f"field:{i}"
        value = f"value:{i}"
        args.extend([field, value])
        expected[field] = value

    result = eval_script(
        """
return redis_call_batched('HSET', { KEYS[1] }, ARGV, {
  chunk_size = 4000,
  group_size = 2,
  reducer = 'sum',
})
""",
        keys=["hash"],
        args=args,
    )

    assert result == 2003
    assert redis_client.hgetall("hash") == expected
