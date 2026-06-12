#!/usr/bin/env bash
#
# CI-check: prove that the db/ migrations apply cleanly on an EMPTY Postgres 16
# (pgvector) and that the foundation invariants hold (spec 000).
#
# It spins up a throwaway container on a separate port, runs `dbmate up`, then
# asserts: all data tables exist with RLS enabled, the vector extension is
# installed, and the (source, source_id) dedup constraint rejects duplicates.
# The container is always removed on exit.
#
# Usage:  bash db/test/apply.sh
# Requires: docker, and the repo's dbmate (node_modules/.bin/dbmate).

set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
cd "$ROOT"

CONTAINER="euromercatum-db-test"
HOST_PORT="${TEST_DB_PORT:-5499}"
IMAGE="pgvector/pgvector:pg16"
TEST_DATABASE_URL="postgres://test:test@localhost:${HOST_PORT}/test?sslmode=disable"
DBMATE="node_modules/.bin/dbmate"

cleanup() {
  docker rm -f "$CONTAINER" >/dev/null 2>&1 || true
}
trap cleanup EXIT

echo "==> starting throwaway Postgres ($IMAGE) on port $HOST_PORT"
docker rm -f "$CONTAINER" >/dev/null 2>&1 || true
docker run -d --name "$CONTAINER" \
  -e POSTGRES_USER=test -e POSTGRES_PASSWORD=test -e POSTGRES_DB=test \
  -p "${HOST_PORT}:5432" "$IMAGE" >/dev/null

echo "==> waiting for database to be ready"
for _ in $(seq 1 30); do
  if docker exec "$CONTAINER" pg_isready -U test -d test >/dev/null 2>&1; then
    break
  fi
  sleep 1
done
docker exec "$CONTAINER" pg_isready -U test -d test >/dev/null

echo "==> applying migrations with dbmate (schema dump skipped)"
DATABASE_URL="$TEST_DATABASE_URL" \
DBMATE_MIGRATIONS_DIR="./db/migrations" \
DBMATE_NO_DUMP_SCHEMA=true \
  "$DBMATE" up

psql_test() {
  docker exec "$CONTAINER" psql -U test -d test -tAc "$1"
}

echo "==> asserting RLS is enabled on all data tables"
for tbl in tenders tender_documents tender_summaries awards; do
  rls="$(psql_test "select rowsecurity from pg_tables where schemaname='public' and tablename='${tbl}';")"
  if [ "$rls" != "t" ]; then
    echo "FAIL: RLS not enabled on ${tbl} (got '${rls}')" >&2
    exit 1
  fi
done
echo "    ok: RLS enabled on tenders, tender_documents, tender_summaries, awards"

echo "==> asserting pgvector extension is installed"
vec="$(psql_test "select count(*) from pg_extension where extname='vector';")"
if [ "$vec" != "1" ]; then
  echo "FAIL: vector extension not installed" >&2
  exit 1
fi
echo "    ok: vector extension installed"

echo "==> asserting (source, source_id) dedup constraint rejects duplicates"
psql_test "insert into tenders (source, source_id, buyer_country, raw) values ('PNCP','dup-1','BR','{}');" >/dev/null
if docker exec "$CONTAINER" psql -U test -d test -c \
     "insert into tenders (source, source_id, buyer_country, raw) values ('PNCP','dup-1','BR','{}');" >/dev/null 2>&1; then
  echo "FAIL: duplicate (source, source_id) was accepted" >&2
  exit 1
fi
echo "    ok: duplicate (source, source_id) rejected"

echo "==> PASS: migrations apply on an empty Postgres and invariants hold"
