do $$
begin
  if to_regclass('raw_legacy.clients') is null then
    raise notice 'raw_legacy.clients does not exist yet';
    return;
  end if;

  insert into public.api_tokens (
    id, name, token_hash, account_id, active,
    last_used_at, created_at, updated_at, deleted_at
  )
  select
    migration.to_uuid(id),
    coalesce(nullif(description, ''), 'Legacy API key'),
    migration.sha256_hex(key),
    migration.to_uuid(account_id),
    coalesce(active, true),
    null,
    coalesce(created_at, now()),
    updated_at,
    deleted_at
  from raw_legacy.clients
  where id is not null
    and key is not null
    and key <> ''
    and account_id is not null
  on conflict (token_hash) do update set
    name = excluded.name,
    account_id = excluded.account_id,
    active = excluded.active,
    updated_at = excluded.updated_at,
    deleted_at = excluded.deleted_at;
end $$;
