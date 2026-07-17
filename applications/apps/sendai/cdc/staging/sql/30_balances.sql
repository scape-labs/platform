do $$
begin
  if to_regclass('raw_legacy.balances') is null then
    raise notice 'raw_legacy.balances does not exist yet';
    return;
  end if;

  insert into public.balances (
    id, amount, held, name, currency, type, active,
    account_id, created_at, updated_at, deleted_at
  )
  select
    migration.to_uuid(id),
    coalesce(amount, 0),
    0,
    coalesce(name, ''),
    coalesce(currency, ''),
    coalesce(type, ''),
    coalesce(active, false),
    migration.to_uuid(account_id),
    coalesce(created_at, now()),
    updated_at,
    deleted_at
  from raw_legacy.balances
  where id is not null
    and account_id is not null
  on conflict (id) do update set
    amount = excluded.amount,
    held = 0,
    name = excluded.name,
    currency = excluded.currency,
    type = excluded.type,
    active = excluded.active,
    account_id = excluded.account_id,
    updated_at = excluded.updated_at,
    deleted_at = excluded.deleted_at;
end $$;
