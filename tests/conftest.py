from __future__ import annotations

import os
from pathlib import Path

import pytest
import redis


PROJECT_ROOT = Path(__file__).resolve().parent.parent
INLINE_HELPER = PROJECT_ROOT / "dist" / "redis_call_batched.inline.lua"


def _script(body: str) -> str:
    helper = INLINE_HELPER.read_text(encoding="utf-8")
    return helper + "\n" + body


@pytest.fixture(scope="session")
def redis_client() -> redis.Redis:
    client = redis.Redis.from_url(
        os.environ.get("REDIS_URL", "redis://127.0.0.1:6379/15"),
        decode_responses=True,
    )
    client.ping()
    return client


@pytest.fixture(autouse=True)
def clean_db(redis_client: redis.Redis):
    redis_client.flushdb()
    yield
    redis_client.flushdb()


@pytest.fixture(scope="session")
def inline_helper_text() -> str:
    return INLINE_HELPER.read_text(encoding="utf-8")


@pytest.fixture(scope="session")
def project_root() -> Path:
    return PROJECT_ROOT


@pytest.fixture()
def eval_script(redis_client: redis.Redis):
    def run(body: str, keys: list[str] | None = None, args: list[str] | None = None):
        keys = keys or []
        args = args or []
        full_script = _script(body)
        return redis_client.eval(full_script, len(keys), *(keys + args))

    return run
