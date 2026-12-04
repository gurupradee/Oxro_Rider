-- Run ONLY on the new OXRO project. This is an isolated payment ledger adapter,
-- not a migration of the existing offline demo balances. No accounts are seeded.
begin;
create table if not exists public.oxro_cod_accounts (
 user_id uuid primary key references auth.users(id),
 outstanding_paise bigint not null check(outstanding_paise >= 0),
 enabled boolean not null default false
);
create table if not exists public.oxro_cod_deposits (
 id uuid primary key default gen_random_uuid(),
 user_id uuid not null references public.oxro_cod_accounts(user_id),
 amount_paise bigint not null check(amount_paise > 0),
 gateway_order_id text unique,
 gateway_payment_id text unique,
 state text not null default 'creating' check(state in ('creating','pending','credited','review')),
 created_at timestamptz not null default now()
);
create unique index if not exists oxro_cod_one_open on public.oxro_cod_deposits(user_id) where state in ('creating','pending','review');
alter table public.oxro_cod_accounts enable row level security;
alter table public.oxro_cod_deposits enable row level security;
revoke all on public.oxro_cod_accounts, public.oxro_cod_deposits from public, anon, authenticated;
grant select, insert, update on public.oxro_cod_accounts, public.oxro_cod_deposits to service_role;
create or replace function public.oxro_cod_reserve(p_user uuid,p_amount bigint) returns uuid language plpgsql security invoker set search_path = '' as $$
declare a public.oxro_cod_accounts%rowtype; r uuid;
begin
 select * into a from public.oxro_cod_accounts where user_id=p_user for update;
 if not found or not a.enabled or p_amount < 100 or p_amount > a.outstanding_paise then raise exception 'Invalid deposit'; end if;
 insert into public.oxro_cod_deposits(user_id,amount_paise) values(p_user,p_amount) returning id into r;
 return r;
end $$;
revoke all on function public.oxro_cod_reserve(uuid,bigint) from public,anon,authenticated;
grant execute on function public.oxro_cod_reserve(uuid,bigint) to service_role;
create or replace function public.oxro_cod_credit(p_user uuid,p_id uuid,p_order text,p_payment text,p_amount bigint) returns text language plpgsql security invoker set search_path = '' as $$
declare a public.oxro_cod_accounts%rowtype; d public.oxro_cod_deposits%rowtype;
begin
 select * into a from public.oxro_cod_accounts where user_id=p_user for update;
 if not found then raise exception 'Missing account'; end if;
 select * into d from public.oxro_cod_deposits where id=p_id and user_id=p_user for update;
 if not found or d.gateway_order_id is distinct from p_order or d.amount_paise <> p_amount then raise exception 'Mismatch'; end if;
 if d.state='credited' and d.gateway_payment_id=p_payment then return 'credited'; end if;
 if d.state<>'pending' then return d.state; end if;
 if not a.enabled or a.outstanding_paise < p_amount then
  update public.oxro_cod_deposits set state='review', gateway_payment_id=p_payment where id=p_id;
  return 'review';
 end if;
 update public.oxro_cod_deposits set state='credited',gateway_payment_id=p_payment where id=p_id;
 update public.oxro_cod_accounts set outstanding_paise=outstanding_paise-p_amount where user_id=p_user;
 return 'credited';
end $$;
revoke all on function public.oxro_cod_credit(uuid,uuid,text,text,bigint) from public,anon,authenticated;
grant execute on function public.oxro_cod_credit(uuid,uuid,text,text,bigint) to service_role;
commit;
