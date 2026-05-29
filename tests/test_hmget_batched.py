def test_hmget_more_than_one_chunk(redis_client, eval_script):
    pairs = {}
    fields = []
    expected = []

    for i in range(4005):
        field = f"field:{i}"
        value = f"value:{i}"
        pairs[field] = value
        fields.append(field)
        expected.append(value)

    redis_client.hset("h", mapping=pairs)

    result = eval_script(
        """
return redis_call_batched('HMGET', { KEYS[1] }, ARGV, {
  chunk_size = 4000,
  reducer = 'concat',
})
""",
        keys=["h"],
        args=fields,
    )

    assert len(result) == 4005
    assert result == expected
