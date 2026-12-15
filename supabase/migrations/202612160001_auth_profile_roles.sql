-- FindIt Gambia: persist buyer/supplier role during Supabase Auth signup.
-- Run once in Supabase SQL Editor after backing up the project.
-- This does not change existing users' roles or grant elevated privileges.

alter table public.profiles
  add column if not exists account_role text not null default 'buyer';

-- Existing auth.users trigger continues to call this function.
-- SECURITY DEFINER is required because the trigger writes to public.profiles.
create or replace function public.handle_new_user()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
declare
  requested_role text;
begin
  requested_role := lower(coalesce(new.raw_user_meta_data ->> 'account_role', 'buyer'));
  if requested_role not in ('buyer', 'supplier') then
    requested_role := 'buyer';
  end if;

  insert into public.profiles (id, full_name, account_role)
  values (
    new.id,
    nullif(trim(coalesce(new.raw_user_meta_data ->> 'full_name', '')), ''),
    requested_role
  )
  on conflict (id) do update
    set full_name = coalesce(excluded.full_name, public.profiles.full_name),
        account_role = excluded.account_role,
        updated_at = now();

  return new;
end;
$$;

-- Keep the function owned by the database administrator role in Supabase.
revoke all on function public.handle_new_user() from public, anon, authenticated;
