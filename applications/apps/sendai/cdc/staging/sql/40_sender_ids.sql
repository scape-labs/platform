do $$
begin
  if to_regclass('raw_legacy.sender_ids') is null then
    raise notice 'raw_legacy.sender_ids does not exist yet';
    return;
  end if;

  insert into public.sender_ids (
    id, name, active, verification_status, status,
    account_id, created_at, updated_at, deleted_at
  )
  select
    migration.to_uuid(id),
    coalesce(name, ''),
    coalesce(active, false),
    coalesce(verification_status, 'PENDING_VERIFICATION'),
    coalesce(status, 'created'),
    migration.to_uuid(account_id),
    coalesce(created_at, now()),
    updated_at,
    deleted_at
  from raw_legacy.sender_ids
  where id is not null
    and account_id is not null
  on conflict (id) do update set
    name = excluded.name,
    active = excluded.active,
    verification_status = excluded.verification_status,
    status = excluded.status,
    account_id = excluded.account_id,
    updated_at = excluded.updated_at,
    deleted_at = excluded.deleted_at;
end $$;
