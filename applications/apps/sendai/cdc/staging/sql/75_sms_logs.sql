do $$
begin
  if to_regclass('raw_legacy.sms_logs') is null then
    raise notice 'raw_legacy.sms_logs does not exist yet';
    return;
  end if;

  insert into public.sms_logs (
    id, event, narrative, sms_id, created_at, updated_at, deleted_at
  )
  select
    migration.to_uuid(id),
    coalesce(event, ''),
    coalesce(narrative, ''),
    migration.to_uuid(sms_id),
    coalesce(created_at, now()),
    updated_at,
    deleted_at
  from raw_legacy.sms_logs
  where id is not null
    and sms_id is not null
  on conflict (id) do update set
    event = excluded.event,
    narrative = excluded.narrative,
    sms_id = excluded.sms_id,
    updated_at = excluded.updated_at,
    deleted_at = excluded.deleted_at;
end $$;
