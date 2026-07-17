do $$
begin
  if to_regclass('raw_legacy.tariffs') is null then
    raise notice 'raw_legacy.tariffs does not exist yet';
    return;
  end if;

  insert into public.tariffs (
    id, currency, operator, amount, created_at, updated_at, deleted_at
  )
  select
    migration.to_uuid(id),
    coalesce(currency, ''),
    coalesce(operator, ''),
    coalesce(amount, 0),
    coalesce(created_at, now()),
    updated_at,
    deleted_at
  from raw_legacy.tariffs
  where id is not null
  on conflict (id) do update set
    currency = excluded.currency,
    operator = excluded.operator,
    amount = excluded.amount,
    updated_at = excluded.updated_at,
    deleted_at = excluded.deleted_at;
end $$;
