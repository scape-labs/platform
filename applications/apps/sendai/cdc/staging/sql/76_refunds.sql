do $$
begin
  if to_regclass('raw_legacy.refunds') is null then
    raise notice 'raw_legacy.refunds does not exist yet';
    return;
  end if;

  insert into public.refunds (
    id, account_id, sms_id, paid, description, amount,
    paid_at, created_at, updated_at, deleted_at
  )
  select
    migration.to_uuid(id),
    migration.to_uuid(account_id),
    migration.to_uuid(sms_id),
    coalesce(paid, false),
    coalesce(description, ''),
    coalesce(amount, 0),
    paid_at,
    coalesce(created_at, now()),
    updated_at,
    deleted_at
  from raw_legacy.refunds
  where id is not null
    and account_id is not null
    and sms_id is not null
  on conflict (id) do update set
    account_id = excluded.account_id,
    sms_id = excluded.sms_id,
    paid = excluded.paid,
    description = excluded.description,
    amount = excluded.amount,
    paid_at = excluded.paid_at,
    updated_at = excluded.updated_at,
    deleted_at = excluded.deleted_at;
end $$;
