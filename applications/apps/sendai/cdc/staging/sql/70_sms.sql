do $$
begin
  if to_regclass('raw_legacy.sms') is null then
    raise notice 'raw_legacy.sms does not exist yet';
    return;
  end if;

  insert into public.sms (
    id, "to", message, sender_id, status, operator, gateway,
    operator_response, charge, charge_currency, status_message,
    account_id, balance_id, batch_id, received_at, delivered_at,
    message_id, delivery_status, verified_by, verified_at,
    verify_attempts, next_verify_at, hold_id,
    created_at, updated_at, deleted_at
  )
  select
    migration.to_uuid(id),
    coalesce("to", ''),
    coalesce(message, ''),
    coalesce(sender_id, ''),
    coalesce(status, 'created'),
    coalesce(operator, ''),
    coalesce(gateway, ''),
    coalesce(operator_response, ''),
    coalesce(charge, 0),
    coalesce(charge_currency, ''),
    coalesce(status_message, ''),
    migration.to_uuid(account_id),
    migration.to_uuid(balance_id),
    migration.to_uuid(batch_id),
    coalesce(received_at, created_at, now()),
    delivered_at,
    null,
    'pending',
    null,
    null,
    0,
    null,
    null,
    coalesce(created_at, now()),
    updated_at,
    deleted_at
  from raw_legacy.sms
  where id is not null
    and account_id is not null
    and balance_id is not null
  on conflict (id) do update set
    "to" = excluded."to",
    message = excluded.message,
    sender_id = excluded.sender_id,
    status = excluded.status,
    operator = excluded.operator,
    gateway = excluded.gateway,
    operator_response = excluded.operator_response,
    charge = excluded.charge,
    charge_currency = excluded.charge_currency,
    status_message = excluded.status_message,
    account_id = excluded.account_id,
    balance_id = excluded.balance_id,
    batch_id = excluded.batch_id,
    received_at = excluded.received_at,
    delivered_at = excluded.delivered_at,
    delivery_status = excluded.delivery_status,
    verify_attempts = excluded.verify_attempts,
    hold_id = null,
    updated_at = excluded.updated_at,
    deleted_at = excluded.deleted_at;
end $$;
