do $$
begin
  if to_regclass('raw_legacy.verifications') is null then
    raise notice 'raw_legacy.verifications does not exist yet';
    return;
  end if;

  insert into public.verifications (
    id, entity, code, used, user_id, created_at, updated_at, deleted_at
  )
  select
    migration.to_uuid(id),
    coalesce(entity, 'USER'),
    code,
    coalesce(used, false),
    migration.to_uuid(user_id),
    coalesce(created_at, now()),
    updated_at,
    deleted_at
  from raw_legacy.verifications
  where id is not null
    and user_id is not null
    and code is not null
  on conflict (id) do update set
    entity = excluded.entity,
    code = excluded.code,
    used = excluded.used,
    user_id = excluded.user_id,
    updated_at = excluded.updated_at,
    deleted_at = excluded.deleted_at;
end $$;
