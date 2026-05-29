from pathlib import Path


def test_generated_compat_wrapper_is_self_contained(project_root, redis_client):
    compat_path = project_root / "compat" / "executeRedisCommandInChunks.lua"
    inline_path = project_root / "dist" / "compat" / "executeRedisCommandInChunks.inline.lua"

    compat_text = compat_path.read_text(encoding="utf-8")
    inline_text = inline_path.read_text(encoding="utf-8")

    assert "local function redis_call_batched" in compat_text
    assert compat_text.index("local function redis_call_batched") < compat_text.index(
        "local function executeRedisCommandInChunks"
    )
    assert "Inline redis_call_batched helper here" not in compat_text
    assert "Inline redis_call_batched helper here" not in inline_text

    redis_client.hset("compat-hash", mapping={"a": "1", "b": "2"})
    script = inline_text + "\nreturn executeRedisCommandInChunks('HMGET', KEYS[1], ARGV)\n"
    result = redis_client.eval(script, 1, "compat-hash", "a", "b")

    assert result == ["1", "2"]
