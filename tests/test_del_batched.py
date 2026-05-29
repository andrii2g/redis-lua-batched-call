def test_del_sums_per_batch_integer_replies(redis_client, eval_script):
    keys = []

    for i in range(4005):
        key = f"del:{i}"
        keys.append(key)
        redis_client.set(key, "1")

    result = eval_script(
        """
return redis_call_batched('DEL', {}, KEYS, {
  chunk_size = 4000,
  reducer = 'sum',
})
""",
        keys=keys,
    )

    assert result == 4005
    assert redis_client.exists(*keys) == 0
