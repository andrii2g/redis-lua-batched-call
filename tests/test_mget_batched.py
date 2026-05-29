def test_mget_with_keys_passed_as_keys(redis_client, eval_script):
    keys = []
    expected = []

    for i in range(4005):
        key = f"k:{i}"
        value = f"v:{i}"
        keys.append(key)
        expected.append(value)
        redis_client.set(key, value)

    result = eval_script(
        """
return redis_call_batched('MGET', {}, KEYS, {
  chunk_size = 4000,
  reducer = 'concat',
})
""",
        keys=keys,
    )

    assert result == expected
