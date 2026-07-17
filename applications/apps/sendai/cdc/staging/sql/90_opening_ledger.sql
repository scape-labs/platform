insert into public.ledger_entries (
  id, type, amount, currency, balance_id, account_id,
  hold_id, balance_before, balance_after, narrative, created_at
)
select
  migration.uuid_from_key('legacy-opening-balance:' || b.id::text),
  'credit',
  b.amount,
  b.currency,
  b.id,
  b.account_id,
  null,
  0,
  b.amount,
  'Opening balance from legacy staging migration',
  now()
from public.balances b
on conflict (id) do update set
  amount = excluded.amount,
  currency = excluded.currency,
  balance_id = excluded.balance_id,
  account_id = excluded.account_id,
  balance_before = excluded.balance_before,
  balance_after = excluded.balance_after,
  narrative = excluded.narrative;
