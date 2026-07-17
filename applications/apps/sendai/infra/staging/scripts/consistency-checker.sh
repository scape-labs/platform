#!/usr/bin/env bash
# Data consistency checker for Sendai staging soak environment.
# Runs SQL queries against PostgreSQL to detect data integrity violations.
# Exit code 0 = all checks pass, 1 = violations found.

set -euo pipefail

DB_HOST="${DATABASE_HOST:-postgres.sendai-staging.svc}"
DB_PORT="${DATABASE_PORT:-5432}"
DB_USER="${DATABASE_USER:-root}"
DB_PASS="${DATABASE_PASSWORD:-root}"
DB_NAME="${DATABASE_NAME:-bulksms}"

PSQL="psql -h $DB_HOST -p $DB_PORT -U $DB_USER -d $DB_NAME -t -A"
export PGPASSWORD="$DB_PASS"

FAILED=0
TIMESTAMP=$(date -u +"%Y-%m-%dT%H:%M:%SZ")

log() {
    echo "{\"time\":\"$TIMESTAMP\",\"level\":\"$1\",\"check\":\"$2\",\"result\":\"$3\",\"count\":$4}"
}

# 1. Balance integrity: balance.amount should equal SUM(ledger_entries.amount)
DRIFT=$($PSQL -c "
    SELECT count(*) FROM (
        SELECT b.id, b.amount, COALESCE(SUM(le.amount), 0) as ledger_sum
        FROM balances b
        LEFT JOIN ledger_entries le ON le.balance_id = b.id
        GROUP BY b.id, b.amount
        HAVING b.amount != COALESCE(SUM(le.amount), 0)
    ) drift;
")
if [ "$DRIFT" -gt 0 ]; then
    log "ERROR" "balance_integrity" "FAIL" "$DRIFT"
    FAILED=1
else
    log "INFO" "balance_integrity" "PASS" 0
fi

# 2. Orphaned holds: active holds older than 1 hour
ORPHANED=$($PSQL -c "
    SELECT count(*) FROM holds
    WHERE status = 'active' AND created_at < NOW() - INTERVAL '1 hour';
")
if [ "$ORPHANED" -gt 0 ]; then
    log "ERROR" "orphaned_holds" "FAIL" "$ORPHANED"
    FAILED=1
else
    log "INFO" "orphaned_holds" "PASS" 0
fi

# 3. Stale pending SMS: SMS in pending state for over 5 minutes
STALE_SMS=$($PSQL -c "
    SELECT count(*) FROM sms
    WHERE status = 'pending' AND created_at < NOW() - INTERVAL '5 minutes';
")
if [ "$STALE_SMS" -gt 10 ]; then
    log "ERROR" "stale_pending_sms" "FAIL" "$STALE_SMS"
    FAILED=1
else
    log "INFO" "stale_pending_sms" "PASS" "$STALE_SMS"
fi

# 4. Double charges: same SMS with multiple debit ledger entries
DOUBLE=$($PSQL -c "
    SELECT count(*) FROM (
        SELECT ref_id, count(*) as cnt FROM ledger_entries
        WHERE entry_type = 'debit' AND ref_id IS NOT NULL
        GROUP BY ref_id HAVING count(*) > 1
    ) doubles;
")
if [ "$DOUBLE" -gt 0 ]; then
    log "ERROR" "double_charges" "FAIL" "$DOUBLE"
    FAILED=1
else
    log "INFO" "double_charges" "PASS" 0
fi

# 5. Uncredited payments: completed payments without matching credit ledger entry
UNCREDITED=$($PSQL -c "
    SELECT count(*) FROM payments p
    LEFT JOIN ledger_entries le ON le.reference_id = CAST(p.id AS TEXT) AND le.entry_type = 'credit'
    WHERE p.status = 'completed' AND le.id IS NULL
    AND p.created_at > NOW() - INTERVAL '1 hour';
")
if [ "$UNCREDITED" -gt 0 ]; then
    log "ERROR" "uncredited_payments" "FAIL" "$UNCREDITED"
    FAILED=1
else
    log "INFO" "uncredited_payments" "PASS" 0
fi

# 6. Stale processing batches: batches stuck in processing for over 30 minutes
STALE_BATCH=$($PSQL -c "
    SELECT count(*) FROM sms_batches
    WHERE status = 'processing' AND updated_at < NOW() - INTERVAL '30 minutes';
")
if [ "$STALE_BATCH" -gt 0 ]; then
    log "ERROR" "stale_batches" "FAIL" "$STALE_BATCH"
    FAILED=1
else
    log "INFO" "stale_batches" "PASS" 0
fi

if [ "$FAILED" -eq 1 ]; then
    echo "{\"time\":\"$TIMESTAMP\",\"level\":\"ERROR\",\"summary\":\"CONSISTENCY CHECK FAILED\"}"
    exit 1
else
    echo "{\"time\":\"$TIMESTAMP\",\"level\":\"INFO\",\"summary\":\"All consistency checks passed\"}"
    exit 0
fi
