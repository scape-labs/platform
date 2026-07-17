do $$
begin
  if to_regclass('raw_legacy.payments') is null then
    raise notice 'raw_legacy.payments does not exist yet';
    return;
  end if;

  insert into public.payments (
    id, balance_id, account_id, amount, currency, reference,
    payment_method, payment_provider_reference, status,
    phone_number, gateway, gateway_reference, webhook_url,
    narrative, payment_type, created_at, updated_at, deleted_at
  )
  select
    migration.to_uuid(p.id),
    migration.to_uuid(p.balance_id),
    b.account_id,
    coalesce(p.amount, 0),
    b.currency,
    coalesce(p.reference, migration.to_uuid(p.id)::text),
    coalesce(p.payment_method, 'cash'),
    p.payment_provider_reference,
    'success',
    null,
    null,
    p.payment_provider_reference,
    null,
    'Legacy payment migrated from staging',
    case lower(coalesce(p.payment_method, 'cash'))
      when 'bank' then 'BANK'
      when 'ecocash' then 'MOMO'
      when 'mobile_money' then 'MOMO'
      else 'CASH'
    end,
    coalesce(p.created_at, now()),
    p.updated_at,
    p.deleted_at
  from raw_legacy.payments p
  join public.balances b on b.id = migration.to_uuid(p.balance_id)
  where p.id is not null
    and p.balance_id is not null
  on conflict (id) do update set
    balance_id = excluded.balance_id,
    account_id = excluded.account_id,
    amount = excluded.amount,
    currency = excluded.currency,
    reference = excluded.reference,
    payment_method = excluded.payment_method,
    payment_provider_reference = excluded.payment_provider_reference,
    status = excluded.status,
    gateway_reference = excluded.gateway_reference,
    narrative = excluded.narrative,
    payment_type = excluded.payment_type,
    updated_at = excluded.updated_at,
    deleted_at = excluded.deleted_at;
end $$;
