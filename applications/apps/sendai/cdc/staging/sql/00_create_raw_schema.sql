create schema if not exists raw_legacy;
create schema if not exists migration;

create extension if not exists pgcrypto;

create or replace function migration.to_uuid(v uuid)
returns uuid
language sql
immutable
as $$
  select v;
$$;

create or replace function migration.to_uuid(v text)
returns uuid
language sql
immutable
as $$
  select case
    when v is null or btrim(v) = '' then null
    when replace(v, '-', '') ~* '^[0-9a-f]{32}$' then (
      substr(replace(v, '-', ''), 1, 8) || '-' ||
      substr(replace(v, '-', ''), 9, 4) || '-' ||
      substr(replace(v, '-', ''), 13, 4) || '-' ||
      substr(replace(v, '-', ''), 17, 4) || '-' ||
      substr(replace(v, '-', ''), 21, 12)
    )::uuid
    else v::uuid
  end;
$$;

create or replace function migration.to_uuid(v bytea)
returns uuid
language sql
immutable
strict
as $$
  select migration.to_uuid(encode(v, 'hex'));
$$;

create or replace function migration.uuid_from_key(v text)
returns uuid
language sql
immutable
strict
as $$
  select migration.to_uuid(md5(v));
$$;

create or replace function migration.sha256_hex(v text)
returns text
language sql
immutable
as $$
  select encode(digest(coalesce(v, ''), 'sha256'), 'hex');
$$;
