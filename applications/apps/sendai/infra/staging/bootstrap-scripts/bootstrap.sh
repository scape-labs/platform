#!/usr/bin/env bash
# Bootstrap script for Sendai staging soak environment.
# Seeds the database, creates test accounts, funds them, and sets up sender IDs.

set -euo pipefail

BASE_URL="${BASE_URL:-http://bulksms.sendai-staging.svc:5389}"
DB_HOST="${DATABASE_HOST:-postgres.sendai-staging.svc}"
DB_PORT="${DATABASE_PORT:-5432}"
DB_USER="${DATABASE_USER:-root}"
DB_PASS="${DATABASE_PASSWORD:-root}"
DB_NAME="${DATABASE_NAME:-bulksms}"
ACCOUNT_COUNT="${ACCOUNT_COUNT:-50}"

ADMIN_EMAIL="admin@admin.com"
ADMIN_PASSWORD="admin"
export PGPASSWORD="$DB_PASS"

echo "[bootstrap] Waiting for bulksms to be healthy..."
for i in $(seq 1 60); do
    if curl -sf "$BASE_URL/livez" > /dev/null 2>&1; then
        echo "[bootstrap] Service is healthy"
        break
    fi
    if [ "$i" -eq 60 ]; then
        echo "[bootstrap] Timeout waiting for service health"
        exit 1
    fi
    sleep 5
done

echo "[bootstrap] Seeding admin user..."
psql -h "$DB_HOST" -p "$DB_PORT" -U "$DB_USER" -d "$DB_NAME" -c "
    INSERT INTO users (id, first_name, last_name, email, password, role, status, created_at, updated_at)
    VALUES (
        gen_random_uuid(), 'Admin', 'User', '$ADMIN_EMAIL',
        '\$2a\$10\$YourHashedPasswordHere', 'admin', 'active',
        NOW(), NOW()
    ) ON CONFLICT (email) DO NOTHING;
" 2>/dev/null || echo "[bootstrap] Admin user may already exist"

echo "[bootstrap] Logging in as admin..."
ADMIN_TOKEN=$(curl -sf "$BASE_URL/api/v1/auth/login" \
    -H "Content-Type: application/json" \
    -d "{\"email\":\"$ADMIN_EMAIL\",\"password\":\"$ADMIN_PASSWORD\"}" \
    | jq -r '.data.access_token // empty')

if [ -z "$ADMIN_TOKEN" ]; then
    echo "[bootstrap] Failed to login as admin"
    exit 1
fi
echo "[bootstrap] Admin token acquired"

echo "[bootstrap] Creating $ACCOUNT_COUNT test accounts..."
for i in $(seq 1 "$ACCOUNT_COUNT"); do
    ACCOUNT_NAME="soak-account-$(printf '%03d' $i)"
    ACCOUNT_EMAIL="soak${i}@staging.sendai.co.zw"
    ACCOUNT_PASS="SoakTest123!"

    # Create account via onboarding
    RESULT=$(curl -sf "$BASE_URL/api/v1/accounts/onboard" \
        -H "Content-Type: application/json" \
        -H "Authorization: Bearer $ADMIN_TOKEN" \
        -d "{
            \"name\": \"$ACCOUNT_NAME\",
            \"email\": \"$ACCOUNT_EMAIL\",
            \"password\": \"$ACCOUNT_PASS\",
            \"first_name\": \"Soak\",
            \"last_name\": \"Test $i\"
        }" 2>/dev/null || echo "{}")

    ACCOUNT_ID=$(echo "$RESULT" | jq -r '.data.account_id // empty')
    if [ -z "$ACCOUNT_ID" ]; then
        echo "[bootstrap] Account $ACCOUNT_NAME may already exist, skipping"
        continue
    fi

    # Mark account as verified directly in DB
    psql -h "$DB_HOST" -p "$DB_PORT" -U "$DB_USER" -d "$DB_NAME" -c "
        UPDATE accounts SET status = 'verified' WHERE id = '$ACCOUNT_ID';
    " 2>/dev/null

    # Approve sender IDs
    SENDER_IDS=$(curl -sf "$BASE_URL/api/v1/admin/accounts/$ACCOUNT_ID/sender-ids" \
        -H "Authorization: Bearer $ADMIN_TOKEN" \
        | jq -r '.data[]?.id // empty' 2>/dev/null)

    for SID in $SENDER_IDS; do
        curl -sf -X PUT "$BASE_URL/api/v1/admin/sender-ids/$SID/approve" \
            -H "Authorization: Bearer $ADMIN_TOKEN" > /dev/null 2>&1 || true
    done

    # Fund account: $5000 USD
    curl -sf "$BASE_URL/api/v1/admin/payments/topup" \
        -H "Content-Type: application/json" \
        -H "Authorization: Bearer $ADMIN_TOKEN" \
        -d "{
            \"account_id\": \"$ACCOUNT_ID\",
            \"amount\": 500000,
            \"currency\": \"USD\",
            \"narrative\": \"Soak test initial funding\",
            \"payment_type\": \"CASH\"
        }" > /dev/null 2>&1

    # Fund account: ZWG 50,000
    curl -sf "$BASE_URL/api/v1/admin/payments/topup" \
        -H "Content-Type: application/json" \
        -H "Authorization: Bearer $ADMIN_TOKEN" \
        -d "{
            \"account_id\": \"$ACCOUNT_ID\",
            \"amount\": 5000000,
            \"currency\": \"ZWG\",
            \"narrative\": \"Soak test initial funding\",
            \"payment_type\": \"CASH\"
        }" > /dev/null 2>&1

    echo "[bootstrap] Created and funded: $ACCOUNT_NAME ($ACCOUNT_ID)"
done

echo "[bootstrap] Done. $ACCOUNT_COUNT accounts seeded and funded."
