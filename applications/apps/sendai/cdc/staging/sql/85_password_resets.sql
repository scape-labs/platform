do $$
begin
  if to_regclass('raw_legacy.password_resets') is null then
    raise notice 'raw_legacy.password_resets does not exist yet';
    return;
  end if;

  insert into public.password_resets (
    id, user_id, token, used, expires_at, created_at, updated_at, deleted_at
  )
  select
    migration.to_uuid(id),
    migration.to_uuid(user_id),
    token,
    coalesce(used, false),
    coalesce(expires_at, now()),
    coalesce(created_at, now()),
    updated_at,
    deleted_at
  from raw_legacy.password_resets
  where id is not null
    and user_id is not null
    and token is not null
  on conflict (id) do update set
    user_id = excluded.user_id,
    token = excluded.token,
    used = excluded.used,
    expires_at = excluded.expires_at,
    updated_at = excluded.updated_at,
    deleted_at = excluded.deleted_at;
end $$;
