def test_generated_function_library_is_self_contained(project_root, redis_client):
    function_library = (
        project_root / "dist" / "examples" / "functions" / "redis_batch.lua"
    ).read_text(encoding="utf-8")

    assert "local function redis_call_batched" in function_library
    assert "redis.register_function('hmget_batched'" in function_library
    assert "Inline redis_call_batched helper here" not in function_library

    redis_client.execute_command("FUNCTION", "FLUSH")
    redis_client.execute_command("FUNCTION", "LOAD", function_library)
    redis_client.hset("func-hash", mapping={"f1": "v1", "f2": "v2"})

    result = redis_client.execute_command(
        "FCALL", "hmget_batched", 1, "func-hash", "f1", "f2"
    )

    assert result == ["v1", "v2"]
