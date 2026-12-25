#!/usr/bin/env bash
# Checks a production image before it is published: all extension tests, then a real store with every admin page.
#   docker/vn-saas/check.sh everflare:check
# Uses its own temporary network and databases, and removes them at the end.
set -euo pipefail
image=$1
cd "$(dirname "$0")/../.."
run=everflare-check-$$
logs=$(mktemp -d)
clean() {
  docker ps -aq --filter "label=$run" | xargs -r docker rm -fv >/dev/null 2>&1 || true
  docker network rm "$run" >/dev/null 2>&1 || true
}
trap clean EXIT
docker network create "$run" >/dev/null

# Every group gets its own database server, so the groups can run side by side.
database() {
  docker run -d --label "$run" --name "$run-db-$1" --network "$run" --tmpfs /var/lib/postgresql/data \
    -e POSTGRES_PASSWORD=postgres postgres:16 >/dev/null
  for _ in $(seq 60); do
    docker exec "$run-db-$1" pg_isready -q -h 127.0.0.1 -U postgres && return
    sleep 1
  done
  echo "Database $1 did not start"; return 1
}
tests() {
  local name=$1; shift
  database "$name"
  docker run --rm --label "$run" --network "$run" -w /app/extensions/vn-saas \
    -v "$PWD/extensions/vn-saas/tests:/app/extensions/vn-saas/tests:ro" -e "DB_HOST=$run-db-$name" \
    -e JWT_ADMIN_SECRET=test -e JWT_ADMIN_REFRESH_SECRET=test -e JWT_CUSTOMER_SECRET=test -e JWT_CUSTOMER_REFRESH_SECRET=test \
    "$image" node --test --test-force-exit --test-concurrency=1 "${@/%/.test.mjs}"
}

groups=('billing privacy ai api' 'notify social mcp asked' 'pay legal warehouse' 'flow due access')
listed=$(printf '%s\n' ${groups[*]} | sort)
[ "$listed" = "$(cd extensions/vn-saas/tests && ls *.test.mjs | sed 's/\.test\.mjs//' | sort)" ] || {
  echo "A test file is missing from the groups in $0"; exit 1; }
pids=()
for i in "${!groups[@]}"; do
  tests "$i" $(printf 'tests/%s ' ${groups[$i]}) >"$logs/$i" 2>&1 & pids+=($!)
done
failed=0
for i in "${!pids[@]}"; do
  if wait "${pids[$i]}"; then echo "ok    ${groups[$i]}: $(grep -E '^(#|ℹ) pass' "$logs/$i")"
  else failed=1; echo "FAIL  ${groups[$i]}"; tail -80 "$logs/$i"; fi
done
[ $failed = 0 ] || exit 1

echo "Nothing from the demos is in the image"
docker run --rm "$image" sh -c '
  for f in landing public/landing extensions/kip-demo themes/nep themes/kip themes/sai/public/sample themes/sai/store.sql xinvoice-mock.mjs sample-*.mjs \
    extensions/vn-saas/dist/landing.html extensions/vn-saas/dist/pages/frontStore/cloud extensions/vn-saas/dist/pages/frontStore/vnDemoPayPage; do
    if [ -e "$f" ]; then echo "Found $f"; exit 1; fi
  done'

echo "Start a new store"
database store
docker run -d --label "$run" --name "$run-app" --network "$run" -p 127.0.0.1::3000 -e "DB_HOST=$run-db-store" -e DB_PORT=5432 \
  -e DB_USER=postgres -e DB_PASSWORD=postgres -e DB_NAME=postgres -e HOME_PAGE=everflare -e VN_CLOUD_PAGE=true \
  -e ADMIN_EMAIL=owner@example.com -e ADMIN_PASSWORD=check-password "$image" >/dev/null
url=http://$(docker port "$run-app" 3000 | head -1)
code() { curl -s -m 30 -o /dev/null -w '%{http_code}' -b "$logs/cookies" "$url$1" || true; }
expect() {
  local got; got=$(code "$1")
  if [ "$got" = "$2" ]; then echo "ok    $2 $1"; else echo "FAIL  $1: got $got, expected $2"; docker logs --tail 60 "$run-app"; exit 1; fi
}
touch "$logs/cookies"
for _ in $(seq 90); do [ "$(code /api/saas/plans)" = 200 ] && break; sleep 1; done
expect /api/saas/plans 200
expect / 200
expect /cloud 404
expect /admin/login 200
expect /admin/orders 302
curl -sf -m 30 -c "$logs/cookies" -H 'content-type: application/json' \
  -d '{"email":"owner@example.com","password":"check-password"}' "$url/admin/user/login" >/dev/null || { echo 'FAIL  admin sign-in'; exit 1; }
for page in '' /products /orders /customers /coupons /setting/store /setting/ai /setting/api /setting/legal /setting/mcp /setting/notifications \
  /setting/subscriptions /setting/social-login /setting/staff /setting/einvoice /saas/compliance /saas/einvoices /saas/payments /saas/plans \
  /saas/requests /saas/subscriptions /saas/warehouse /saas/workflows; do expect "/admin$page" 200; done
echo "All checks passed"
