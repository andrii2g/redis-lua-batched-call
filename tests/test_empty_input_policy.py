import pytest


@pytest.mark.parametrize("reducer", ["concat", "sum", "status", "last"])
def test_empty_batched_args_errors_by_default(eval_script, reducer):
    with pytest.raises(Exception, match="batched_args must not be empty"):
        eval_script(
            f"""
return redis_call_batched('MGET', {{}}, {{}}, {{
  reducer = '{reducer}',
}})
"""
        )


def test_allow_empty_returns_neutral_values(eval_script):
    concat_result = eval_script(
        """
return redis_call_batched('MGET', {}, {}, {
  reducer = 'concat',
  allow_empty = true,
})
"""
    )
    sum_result = eval_script(
        """
return redis_call_batched('DEL', {}, {}, {
  reducer = 'sum',
  allow_empty = true,
})
"""
    )
    collect_result = eval_script(
        """
return redis_call_batched('DEL', {}, {}, {
  reducer = 'collect',
  allow_empty = true,
})
"""
    )

    assert concat_result == []
    assert sum_result == 0
    assert collect_result == []


@pytest.mark.parametrize("reducer", ["status", "last"])
def test_allow_empty_still_errors_without_neutral_value(eval_script, reducer):
    with pytest.raises(Exception, match="no neutral empty result"):
        eval_script(
            f"""
return redis_call_batched('DEL', {{}}, {{}}, {{
  reducer = '{reducer}',
  allow_empty = true,
}})
"""
        )
