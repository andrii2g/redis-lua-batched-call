from pathlib import Path

import pytest


def test_invalid_group_size(eval_script):
    with pytest.raises(Exception, match="divisible by group_size"):
        eval_script(
            """
return redis_call_batched('HSET', { KEYS[1] }, ARGV, {
  group_size = 2,
  reducer = 'sum',
})
""",
            keys=["hash"],
            args=["field1", "value1", "field2"],
        )


def test_invalid_reducer(eval_script):
    with pytest.raises(Exception, match="unsupported reducer"):
        eval_script(
            """
return redis_call_batched('DEL', {}, KEYS, {
  reducer = 'unknown',
})
""",
            keys=["a"],
        )


def test_wrong_reducer_for_reply_type(eval_script):
    with pytest.raises(Exception, match="concat reducer expects an array reply"):
        eval_script(
            """
return redis_call_batched('DEL', {}, KEYS, {
  reducer = 'concat',
})
""",
            keys=["a"],
        )


def test_generated_eval_examples_are_self_contained(project_root, redis_client):
    example_dir = project_root / "dist" / "examples" / "eval"

    for path in example_dir.glob("*.lua"):
        text = path.read_text(encoding="utf-8")
        assert "Inline redis_call_batched helper here" not in text

    redis_client.hset("example-hash", mapping={"a": "1", "b": "2"})
    hmget_script = (example_dir / "hmget_batched.lua").read_text(encoding="utf-8")
    mget_script = (example_dir / "mget_batched.lua").read_text(encoding="utf-8")
    del_script = (example_dir / "del_batched.lua").read_text(encoding="utf-8")
    hset_script = (example_dir / "hset_batched.lua").read_text(encoding="utf-8")
    mset_script = (example_dir / "mset_batched.lua").read_text(encoding="utf-8")

    redis_client.set("g:a", "A")
    redis_client.set("g:b", "B")

    assert redis_client.eval(hmget_script, 1, "example-hash", "a", "b") == ["1", "2"]
    assert redis_client.eval(mget_script, 2, "g:a", "g:b") == ["A", "B"]
    assert redis_client.eval(hset_script, 1, "example-hash-2", "x", "10", "y", "20") == 2
    assert redis_client.hgetall("example-hash-2") == {"x": "10", "y": "20"}
    assert redis_client.eval(mset_script, 2, "g:c", "g:d", "C", "D") == "OK"
    assert redis_client.mget(["g:c", "g:d"]) == ["C", "D"]
    assert redis_client.eval(del_script, 2, "g:a", "g:b") == 2
