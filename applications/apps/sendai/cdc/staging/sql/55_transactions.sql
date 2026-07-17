do $$
begin
  if to_regclass('raw_legacy.transactions') is null then
    raise notice 'raw_legacy.transactions does not exist yet';
    return;
  end if;

  insert into public.transactions (
    id, narrative, transaction_type, amount, balance_before,
    balance_after, currency, account_id, balance_id,
    created_at, updated_at, deleted_at
  )
  select
    migration.to_uuid(id),
    coalesce(narrative, ''),
    coalesce(transaction_type, ''),
    coalesce(amount, 0),
    coalesce(balance_before, 0),
    coalesce(balance_after, 0),
    coalesce(currency, ''),
    migration.to_uuid(account_id),
    migration.to_uuid(balance_id),
    coalesce(created_at, now()),
    updated_at,
    deleted_at
  from raw_legacy.transactions
  where id is not null
    and account_id is not null
    and balance_id is not null
  on conflict (id) do update set
    narrative = excluded.narrative,
    transaction_type = excluded.transaction_type,
    amount = excluded.amount,
    balance_before = excluded.balance_before,
    balance_after = excluded.balance_after,
    currency = excluded.currency,
    account_id = excluded.account_id,
    balance_id = excluded.balance_id,
    updated_at = excluded.updated_at,
    deleted_at = excluded.deleted_at;
end $$;
