do $$
begin
  if to_regclass('raw_legacy.users') is null then
    raise notice 'raw_legacy.users does not exist yet';
    return;
  end if;

  insert into public.users (
    id, name, last_name, email, password, role,
    verification_status, account_id, created_at, updated_at, deleted_at
  )
  select
    migration.to_uuid(id),
    coalesce(name, ''),
    coalesce(last_name, ''),
    email,
    coalesce(password, ''),
    coalesce(role, 'USER'),
    coalesce(verification_status, 'PENDING_VERIFICATION'),
    nullif(migration.to_uuid(account_id), '00000000-0000-0000-0000-000000000000'::uuid),
    coalesce(created_at, now()),
    updated_at,
    deleted_at
  from raw_legacy.users
  where id is not null
    and email is not null
  on conflict (id) do update set
    name = excluded.name,
    last_name = excluded.last_name,
    email = excluded.email,
    password = excluded.password,
    role = excluded.role,
    verification_status = excluded.verification_status,
    account_id = excluded.account_id,
    updated_at = excluded.updated_at,
    deleted_at = excluded.deleted_at;
end $$;
