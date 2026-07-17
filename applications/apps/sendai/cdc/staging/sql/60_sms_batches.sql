do $$
begin
  if to_regclass('raw_legacy.sms_batches') is null then
    raise notice 'raw_legacy.sms_batches does not exist yet';
    return;
  end if;

  insert into public.sms_batches (
    id, message, sender_id, account_id, user_id, scheduled_start_time,
    status, hold_id, storage_key, total, created_at, updated_at, deleted_at
  )
  select
    migration.to_uuid(id),
    coalesce(message, ''),
    coalesce(sender_id, ''),
    migration.to_uuid(account_id),
    migration.to_uuid(user_id),
    coalesce(scheduled_start_time, created_at, now()),
    coalesce(status, 'created'),
    null,
    null,
    0,
    coalesce(created_at, now()),
    updated_at,
    deleted_at
  from raw_legacy.sms_batches
  where id is not null
    and account_id is not null
    and user_id is not null
  on conflict (id) do update set
    message = excluded.message,
    sender_id = excluded.sender_id,
    account_id = excluded.account_id,
    user_id = excluded.user_id,
    scheduled_start_time = excluded.scheduled_start_time,
    status = excluded.status,
    hold_id = null,
    storage_key = excluded.storage_key,
    total = excluded.total,
    updated_at = excluded.updated_at,
    deleted_at = excluded.deleted_at;
end $$;
