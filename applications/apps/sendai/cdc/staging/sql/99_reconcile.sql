do $$
declare
  raw_accounts bigint;
  public_accounts bigint;
  raw_balances bigint;
  public_balances bigint;
  raw_balance_amount bigint;
  public_balance_amount bigint;
  ledger_drift bigint;
begin
  if to_regclass('raw_legacy.accounts') is null then
    raise exception 'raw_legacy.accounts does not exist; CDC snapshot has not landed';
  end if;

  select count(*) into raw_accounts from raw_legacy.accounts;
  select count(*) into public_accounts from public.accounts;

  if raw_accounts <> public_accounts then
    raise exception 'account count mismatch: raw %, public %', raw_accounts, public_accounts;
  end if;

  if to_regclass('raw_legacy.balances') is not null then
    select count(*), coalesce(sum(amount), 0)
      into raw_balances, raw_balance_amount
      from raw_legacy.balances;

    select count(*), coalesce(sum(amount), 0)
      into public_balances, public_balance_amount
      from public.balances;

    if raw_balances <> public_balances then
      raise exception 'balance count mismatch: raw %, public %', raw_balances, public_balances;
    end if;

    if raw_balance_amount <> public_balance_amount then
      raise exception 'balance amount mismatch: raw %, public %', raw_balance_amount, public_balance_amount;
    end if;
  end if;

  select count(*)
    into ledger_drift
    from public.balances b
    left join public.ledger_entries le
      on le.id = migration.uuid_from_key('legacy-opening-balance:' || b.id::text)
    where le.id is null
       or le.balance_after <> b.amount
       or le.amount <> b.amount
       or le.hold_id is not null;

  if ledger_drift <> 0 then
    raise exception 'opening ledger drift rows: %', ledger_drift;
  end if;

  raise notice 'CDC migration reconciliation passed';
end $$;
