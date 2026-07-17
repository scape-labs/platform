do $$
begin
  if to_regclass('raw_legacy.accounts') is null then
    raise notice 'raw_legacy.accounts does not exist yet';
    return;
  end if;

  insert into public.accounts (
    id, name, email, address, phone_number, active,
    created_at, updated_at, deleted_at, verification_level, webhook_url
  )
  select
    migration.to_uuid(id),
    coalesce(name, ''),
    email,
    address,
    phone_number,
    coalesce(active, false),
    coalesce(created_at, now()),
    updated_at,
    deleted_at,
    0,
    null
  from raw_legacy.accounts
  where id is not null
    and email is not null
  on conflict (id) do update set
    name = excluded.name,
    email = excluded.email,
    address = excluded.address,
    phone_number = excluded.phone_number,
    active = excluded.active,
    updated_at = excluded.updated_at,
    deleted_at = excluded.deleted_at;
end $$;
