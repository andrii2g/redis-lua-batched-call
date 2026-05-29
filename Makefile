.PHONY: build verify-generated test test-integration redis-up redis-down clean

build:
	./scripts/build-inline.sh

verify-generated:
	./scripts/verify-generated.sh

redis-up:
	docker compose up -d redis

redis-down:
	docker compose down -v

test: build redis-up
	python -m pytest tests

test-integration: test

clean:
	rm -rf .pytest_cache dist/redis_call_batched.inline.lua dist/examples dist/compat
