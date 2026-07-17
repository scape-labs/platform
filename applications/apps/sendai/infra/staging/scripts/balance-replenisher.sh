#!/usr/bin/env bash
# Balance replenisher for Sendai staging soak environment.
# Tops up accounts that have low balances to keep traffic flowing.

set -euo pipefail

BASE_URL="${BASE_URL:-http://bulksms.sendai-staging.svc:5389}"
DB_HOST="${DATABASE_HOST:-postgres.sendai-staging.svc}"
DB_PORT="${DATABASE_PORT:-5432}"
DB_USER="${DATABASE_USER:-root}"
DB_PASS="${DATABASE_PASSWORD:-root}"
DB_NAME="${DATABASE_NAME:-bulksms}"

ADMIN_EMAIL="admin@admin.com"
ADMIN_PASSWORD="admin"
USD_MIN=100000       # $1,000 minimum (cents)
USD_TOPUP=500000     # $5,000 top-up (cents)
ZWG_MIN=1000000      # ZWG 10,000 minimum (cents)
ZWG_TOPUP=5000000    # ZWG 50,000 top-up (cents)
export PGPASSWORD="$DB_PASS"

echo "[replenisher] Starting balance replenishment"

# Login as admin
ADMIN_TOKEN=$(curl -sf "$BASE_URL/api/v1/auth/login" \
    -H "Content-Type: application/json" \
    -d "{\"email\":\"$ADMIN_EMAIL\",\"password\":\"$ADMIN_PASSWORD\"}" \
    | jq -r '.data.access_token // empty')

if [ -z "$ADMIN_TOKEN" ]; then
    echo "[replenisher] Failed to login as admin"
    exit 1
fi

# Find accounts with low USD balance
LOW_USD=$(psql -h "$DB_HOST" -p "$DB_PORT" -U "$DB_USER" -d "$DB_NAME" -t -A -c "
    SELECT a.id FROM accounts a
    JOIN balances b ON b.account_id = a.id
    WHERE b.currency = 'USD' AND b.amount < $USD_MIN
    AND a.status = 'verified';
")

for ACCOUNT_ID in $LOW_USD; do
    curl -sf "$BASE_URL/api/v1/admin/payments/topup" \
        -H "Content-Type: application/json" \
        -H "Authorization: Bearer $ADMIN_TOKEN" \
        -d "{
            \"account_id\": \"$ACCOUNT_ID\",
            \"amount\": $USD_TOPUP,
            \"currency\": \"USD\",
            \"narrative\": \"Soak auto-replenishment\",
            \"payment_type\": \"CASH\"
        }" > /dev/null 2>&1
    echo "[replenisher] Topped up USD for $ACCOUNT_ID"
done

# Find accounts with low ZWG balance
LOW_ZWG=$(psql -h "$DB_HOST" -p "$DB_PORT" -U "$DB_USER" -d "$DB_NAME" -t -A -c "
    SELECT a.id FROM accounts a
    JOIN balances b ON b.account_id = a.id
    WHERE b.currency = 'ZWG' AND b.amount < $ZWG_MIN
    AND a.status = 'verified';
")

for ACCOUNT_ID in $LOW_ZWG; do
    curl -sf "$BASE_URL/api/v1/admin/payments/topup" \
        -H "Content-Type: application/json" \
        -H "Authorization: Bearer $ADMIN_TOKEN" \
        -d "{
            \"account_id\": \"$ACCOUNT_ID\",
            \"amount\": $ZWG_TOPUP,
            \"currency\": \"ZWG\",
            \"narrative\": \"Soak auto-replenishment\",
            \"payment_type\": \"CASH\"
        }" > /dev/null 2>&1
    echo "[replenisher] Topped up ZWG for $ACCOUNT_ID"
done

USD_COUNT=$(echo "$LOW_USD" | grep -c . || echo 0)
ZWG_COUNT=$(echo "$LOW_ZWG" | grep -c . || echo 0)
echo "[replenisher] Done. Replenished $USD_COUNT USD accounts, $ZWG_COUNT ZWG accounts."
