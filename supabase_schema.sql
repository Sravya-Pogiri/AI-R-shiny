-- =====================================================================
-- R Shiny Code Generator — Supabase schema
-- =====================================================================
-- Run this once in the Supabase SQL editor (Dashboard -> SQL Editor -> New
-- query -> paste -> Run). It is idempotent: safe to run again.
--
-- After running it, verify from the project root with:
--     .venv/bin/python setup_supabase.py
-- =====================================================================

-- ---------------------------------------------------------------------
-- Tables
-- ---------------------------------------------------------------------

-- One row per account: the plan they chose and how many generation runs
-- they have used. A Free account is capped at FREE_GENERATION_LIMIT (1).
create table if not exists public.profiles (
    username         text primary key,
    plan             text not null default 'Free' check (plan in ('Free', 'Pro')),
    generation_count integer not null default 0 check (generation_count >= 0),
    created_at       timestamptz not null default now(),
    updated_at       timestamptz not null default now()
);

-- Saved projects / chat history. Pro only — the app does not write these for
-- Free accounts. `state` holds the full serialized project (PROJECT_KEYS).
create table if not exists public.projects (
    id         text primary key,
    username   text not null references public.profiles (username) on delete cascade,
    name       text not null default 'Untitled Project',
    state      jsonb not null,
    created_at timestamptz not null default now(),
    updated_at timestamptz not null default now()
);

create index if not exists projects_username_idx
    on public.projects (username, updated_at);

-- Daily token consumption per account, powering the sidebar usage meter.
create table if not exists public.token_usage (
    username   text not null references public.profiles (username) on delete cascade,
    usage_date date not null,
    tokens     integer not null default 0 check (tokens >= 0),
    updated_at timestamptz not null default now(),
    primary key (username, usage_date)
);

-- ---------------------------------------------------------------------
-- Atomic quota increment
-- ---------------------------------------------------------------------
-- The free-tier limit is enforced against generation_count, so it must not be
-- lost to a read-modify-write race between two concurrent sessions. The app
-- calls this instead of incrementing client side.
create or replace function public.increment_generation(p_username text)
returns integer
language plpgsql
security definer
set search_path = public
as $$
declare
    new_count integer;
begin
    insert into public.profiles (username, generation_count)
    values (p_username, 1)
    on conflict (username) do update
        set generation_count = public.profiles.generation_count + 1,
            updated_at = now()
    returning generation_count into new_count;

    return new_count;
end;
$$;

-- Same idea for daily token accounting.
create or replace function public.add_token_usage(p_username text, p_tokens integer)
returns integer
language plpgsql
security definer
set search_path = public
as $$
declare
    new_total integer;
begin
    insert into public.token_usage (username, usage_date, tokens)
    values (p_username, current_date, greatest(p_tokens, 0))
    on conflict (username, usage_date) do update
        set tokens = public.token_usage.tokens + greatest(p_tokens, 0),
            updated_at = now()
    returning tokens into new_total;

    return new_total;
end;
$$;

-- ---------------------------------------------------------------------
-- Row Level Security
-- ---------------------------------------------------------------------
-- The app authenticates users itself (it does not use Supabase Auth), and it
-- runs server side under a single key, so PostgREST sees every request as the
-- same role.
--
-- CURRENT SETUP: publishable key -> requests arrive as `anon`, so `anon` needs
-- explicit policies or every call 401s. These policies grant `anon` full access
-- to these three tables.
--
-- RECOMMENDED once you are past the demo: switch SUPABASE_KEY to the project's
-- SECRET key (Settings -> API -> service_role). Streamlit runs server side, so
-- the key never reaches a browser, service_role bypasses RLS, and you can then
-- drop the four `anon_*` policies below so a leaked publishable key grants
-- nothing.

alter table public.profiles    enable row level security;
alter table public.projects    enable row level security;
alter table public.token_usage enable row level security;

drop policy if exists anon_profiles on public.profiles;
create policy anon_profiles on public.profiles
    for all to anon using (true) with check (true);

drop policy if exists anon_projects on public.projects;
create policy anon_projects on public.projects
    for all to anon using (true) with check (true);

drop policy if exists anon_token_usage on public.token_usage;
create policy anon_token_usage on public.token_usage
    for all to anon using (true) with check (true);

grant usage on schema public to anon;
grant all on public.profiles, public.projects, public.token_usage to anon;
grant execute on function public.increment_generation(text) to anon;
grant execute on function public.add_token_usage(text, integer) to anon;

-- Make PostgREST pick up the new tables immediately.
notify pgrst, 'reload schema';
