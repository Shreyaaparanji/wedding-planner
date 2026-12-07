-- Wedding Planner: shared plan for family, on Supabase.
-- Run this whole file once in Supabase: Dashboard > SQL Editor > New query > paste > Run.
-- It is safe to run again: it only creates what is missing and replaces functions and policies.

-- ---------- tables ----------

-- One row per wedding plan. Usually there is just one.
create table if not exists public.plans (
  id          uuid primary key default gen_random_uuid(),
  name        text not null default 'Our wedding',
  created_by  uuid references auth.users(id) on delete set null default auth.uid(),
  created_at  timestamptz not null default now()
);

-- Who can open a plan, and what they can do.
-- owner: edit everything and invite or remove people. editor: edit the plan. viewer: read only.
create table if not exists public.plan_members (
  plan_id   uuid not null references public.plans(id) on delete cascade,
  user_id   uuid not null references auth.users(id) on delete cascade,
  email     text not null,
  role      text not null check (role in ('owner','editor','viewer')),
  added_at  timestamptz not null default now(),
  primary key (plan_id, user_id)
);

-- Email addresses the owner has invited. They become members the first time they sign in.
create table if not exists public.plan_invites (
  plan_id     uuid not null references public.plans(id) on delete cascade,
  email       text not null check (email = lower(email) and position('@' in email) > 1),
  role        text not null check (role in ('editor','viewer')),
  invited_by  uuid references auth.users(id) on delete set null default auth.uid(),
  created_at  timestamptz not null default now(),
  primary key (plan_id, email)
);

-- The plan itself. Each event, task (with its materials and links), guest and the
-- wedding details is one row; the app's fields are kept as JSON in "data", exactly
-- as the app and the Excel backup already use them.
--   kind = 'events' | 'items' (tasks) | 'guests' | 'meta' (id 'wedding': couple, date, budget, venue)
create table if not exists public.entries (
  plan_id     uuid not null references public.plans(id) on delete cascade,
  kind        text not null check (kind in ('events','items','guests','meta')),
  id          text not null check (length(id) between 1 and 100),
  data        jsonb not null default '{}'::jsonb check (jsonb_typeof(data) = 'object'),
  updated_at  timestamptz not null default now(),
  updated_by  uuid default auth.uid(),
  primary key (plan_id, kind, id)
);

-- ---------- helpers ----------

-- The signed-in user's role in a plan, or null. security definer so policies can use it
-- without looping through plan_members' own policies.
create or replace function public.plan_role(p uuid)
returns text language sql stable security definer set search_path = '' as $$
  select m.role from public.plan_members m where m.plan_id = p and m.user_id = (select auth.uid())
$$;

-- Stamp who changed a row and when.
create or replace function public.entries_stamp()
returns trigger language plpgsql set search_path = '' as $$
begin
  new.updated_at := now();
  new.updated_by := auth.uid();
  return new;
end $$;
drop trigger if exists entries_stamp on public.entries;
create trigger entries_stamp before insert or update on public.entries
  for each row execute function public.entries_stamp();

-- Start a new plan; the caller becomes its owner.
create or replace function public.create_plan(p_name text default 'Our wedding')
returns uuid language plpgsql security definer set search_path = '' as $$
declare pid uuid; em text;
begin
  if auth.uid() is null then raise exception 'not signed in'; end if;
  select lower(u.email) into em from auth.users u where u.id = auth.uid();
  insert into public.plans(name, created_by) values (coalesce(nullif(trim(p_name),''),'Our wedding'), auth.uid())
    returning id into pid;
  insert into public.plan_members(plan_id, user_id, email, role) values (pid, auth.uid(), coalesce(em,''), 'owner');
  return pid;
end $$;

-- Turn any invites for the caller's (confirmed) email into memberships.
create or replace function public.accept_invites()
returns integer language plpgsql security definer set search_path = '' as $$
declare em text; n integer;
begin
  if auth.uid() is null then return 0; end if;
  select lower(u.email) into em from auth.users u
    where u.id = auth.uid() and u.email_confirmed_at is not null;
  if em is null then return 0; end if;
  insert into public.plan_members(plan_id, user_id, email, role)
    select i.plan_id, auth.uid(), em, i.role from public.plan_invites i where i.email = em
    on conflict (plan_id, user_id) do nothing;
  get diagnostics n = row_count;
  delete from public.plan_invites i where i.email = em;
  return n;
end $$;

revoke all on function public.plan_role(uuid), public.create_plan(text), public.accept_invites() from public, anon;
grant execute on function public.plan_role(uuid), public.create_plan(text), public.accept_invites() to authenticated;

-- ---------- row-level security ----------

alter table public.plans        enable row level security;
alter table public.plan_members enable row level security;
alter table public.plan_invites enable row level security;
alter table public.entries      enable row level security;

revoke all on public.plans, public.plan_members, public.plan_invites, public.entries from anon;
grant select, update                 on public.plans        to authenticated;
grant select, update, delete         on public.plan_members to authenticated;
grant select, insert, delete         on public.plan_invites to authenticated;
grant select, insert, update, delete on public.entries      to authenticated;

-- plans: members can see; the owner can rename.
drop policy if exists plans_read   on public.plans;
drop policy if exists plans_rename on public.plans;
create policy plans_read   on public.plans for select to authenticated using (public.plan_role(id) is not null);
create policy plans_rename on public.plans for update to authenticated
  using (public.plan_role(id) = 'owner') with check (public.plan_role(id) = 'owner');

-- members: everyone in a plan sees who else is in it. The owner can change other people's
-- role or remove them; anyone except the owner can leave.
drop policy if exists members_read   on public.plan_members;
drop policy if exists members_role   on public.plan_members;
drop policy if exists members_remove on public.plan_members;
create policy members_read on public.plan_members for select to authenticated
  using (public.plan_role(plan_id) is not null);
create policy members_role on public.plan_members for update to authenticated
  using (public.plan_role(plan_id) = 'owner' and user_id <> (select auth.uid()))
  with check (public.plan_role(plan_id) = 'owner' and user_id <> (select auth.uid()) and role in ('editor','viewer'));
create policy members_remove on public.plan_members for delete to authenticated
  using ((public.plan_role(plan_id) = 'owner' and user_id <> (select auth.uid()))
      or (user_id = (select auth.uid()) and role <> 'owner'));

-- invites: only the owner sees, adds and cancels them.
drop policy if exists invites_owner_read on public.plan_invites;
drop policy if exists invites_owner_add  on public.plan_invites;
drop policy if exists invites_owner_del  on public.plan_invites;
create policy invites_owner_read on public.plan_invites for select to authenticated using (public.plan_role(plan_id) = 'owner');
create policy invites_owner_add  on public.plan_invites for insert to authenticated with check (public.plan_role(plan_id) = 'owner');
create policy invites_owner_del  on public.plan_invites for delete to authenticated using (public.plan_role(plan_id) = 'owner');

-- entries: every member reads; owners and editors change.
drop policy if exists entries_read   on public.entries;
drop policy if exists entries_add    on public.entries;
drop policy if exists entries_change on public.entries;
drop policy if exists entries_remove on public.entries;
create policy entries_read   on public.entries for select to authenticated using (public.plan_role(plan_id) is not null);
create policy entries_add    on public.entries for insert to authenticated with check (public.plan_role(plan_id) in ('owner','editor'));
create policy entries_change on public.entries for update to authenticated
  using (public.plan_role(plan_id) in ('owner','editor')) with check (public.plan_role(plan_id) in ('owner','editor'));
create policy entries_remove on public.entries for delete to authenticated using (public.plan_role(plan_id) in ('owner','editor'));

-- ---------- live updates ----------
-- Send changes to everyone who has the app open (Realtime still checks the read policy above).
do $$ begin
  if not exists (select 1 from pg_publication_tables
                 where pubname = 'supabase_realtime' and schemaname = 'public' and tablename = 'entries') then
    alter publication supabase_realtime add table public.entries;
  end if;
end $$;
