-- OpportunityGH initial database schema
-- Apply this migration in the Supabase SQL Editor.
-- No sample opportunity listings are inserted: published data must be sourced and reviewed.

create extension if not exists pgcrypto;

create or replace function public.set_updated_at()
returns trigger
language plpgsql
as $$
begin
  new.updated_at = now();
  return new;
end;
$$;

create table if not exists public.profiles (
  id uuid primary key references auth.users(id) on delete cascade,
  full_name text,
  location text,
  education_level text,
  interests text[] not null default '{}',
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table if not exists public.categories (
  id uuid primary key default gen_random_uuid(),
  name text not null unique,
  slug text not null unique,
  description text,
  created_at timestamptz not null default now()
);

insert into public.categories (name, slug, description) values
  ('Scholarships', 'scholarships', 'Funding for education and study.'),
  ('Jobs', 'jobs', 'Employment and early-career roles.'),
  ('Internships', 'internships', 'Practical work experience and placements.'),
  ('Free courses', 'free-courses', 'Courses and skills training with no course fee.'),
  ('Grants', 'grants', 'Funding for eligible projects and ventures.'),
  ('Competitions', 'competitions', 'Challenges, prizes and competitions.')
on conflict (slug) do nothing;

create table if not exists public.opportunities (
  id uuid primary key default gen_random_uuid(),
  title text not null,
  summary text not null,
  description text,
  category_id uuid not null references public.categories(id) on delete restrict,
  provider_name text not null,
  country text not null default 'Ghana',
  location text,
  eligibility_summary text,
  eligibility_details text,
  application_url text not null,
  source_url text not null,
  source_name text not null,
  deadline timestamptz,
  status text not null default 'pending_review'
    check (status in ('draft', 'pending_review', 'published', 'expired', 'rejected')),
  verification_status text not null default 'unverified'
    check (verification_status in ('unverified', 'under_review', 'verified', 'flagged')),
  published_at timestamptz,
  created_by uuid references auth.users(id) on delete set null,
  reviewed_by uuid references auth.users(id) on delete set null,
  reviewed_at timestamptz,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  constraint opportunity_application_url_http check (application_url ~ '^https?://'),
  constraint opportunity_source_url_http check (source_url ~ '^https?://')
);

create index if not exists opportunities_status_deadline_idx
  on public.opportunities (status, deadline);
create index if not exists opportunities_category_status_idx
  on public.opportunities (category_id, status);
create index if not exists opportunities_created_at_idx
  on public.opportunities (created_at desc);

create table if not exists public.saved_opportunities (
  user_id uuid not null references auth.users(id) on delete cascade,
  opportunity_id uuid not null references public.opportunities(id) on delete cascade,
  created_at timestamptz not null default now(),
  primary key (user_id, opportunity_id)
);

create table if not exists public.applications (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users(id) on delete cascade,
  opportunity_id uuid not null references public.opportunities(id) on delete cascade,
  status text not null default 'planning'
    check (status in ('planning', 'in_progress', 'submitted', 'interview', 'accepted', 'rejected', 'withdrawn')),
  notes text,
  applied_at timestamptz,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  unique (user_id, opportunity_id)
);

create table if not exists public.opportunity_reports (
  id uuid primary key default gen_random_uuid(),
  opportunity_id uuid not null references public.opportunities(id) on delete cascade,
  reporter_id uuid references auth.users(id) on delete set null,
  reason text not null,
  details text,
  status text not null default 'open'
    check (status in ('open', 'reviewing', 'resolved', 'dismissed')),
  created_at timestamptz not null default now()
);

create table if not exists public.opportunity_submissions (
  id uuid primary key default gen_random_uuid(),
  submitter_id uuid not null references auth.users(id) on delete cascade,
  title text not null,
  provider_name text not null,
  category_id uuid not null references public.categories(id) on delete restrict,
  summary text not null,
  application_url text not null,
  source_url text not null,
  deadline timestamptz,
  extra_details text,
  status text not null default 'pending_review'
    check (status in ('pending_review', 'approved', 'rejected')),
  reviewed_by uuid references auth.users(id) on delete set null,
  reviewed_at timestamptz,
  created_at timestamptz not null default now(),
  constraint submission_application_url_http check (application_url ~ '^https?://'),
  constraint submission_source_url_http check (source_url ~ '^https?://')
);

create table if not exists public.verification_records (
  id uuid primary key default gen_random_uuid(),
  opportunity_id uuid not null references public.opportunities(id) on delete cascade,
  verifier_id uuid references auth.users(id) on delete set null,
  source_checked text not null,
  outcome text not null check (outcome in ('verified', 'needs_review', 'flagged', 'expired')),
  notes text,
  checked_at timestamptz not null default now()
);

create table if not exists public.user_roles (
  user_id uuid not null references auth.users(id) on delete cascade,
  role text not null check (role in ('admin', 'moderator')),
  created_at timestamptz not null default now(),
  primary key (user_id, role)
);

create or replace function public.is_staff()
returns boolean
language sql
stable
security definer
set search_path = public
as $$
  select exists (
    select 1 from public.user_roles
    where user_id = auth.uid() and role in ('admin', 'moderator')
  );
$$;

create or replace function public.is_admin()
returns boolean
language sql
stable
security definer
set search_path = public
as $$
  select exists (
    select 1 from public.user_roles
    where user_id = auth.uid() and role = 'admin'
  );
$$;

create or replace function public.handle_new_user()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
begin
  insert into public.profiles (id, full_name)
  values (new.id, nullif(new.raw_user_meta_data ->> 'full_name', ''))
  on conflict (id) do nothing;
  return new;
end;
$$;

drop trigger if exists on_auth_user_created on auth.users;
create trigger on_auth_user_created
  after insert on auth.users
  for each row execute procedure public.handle_new_user();

drop trigger if exists profiles_set_updated_at on public.profiles;
create trigger profiles_set_updated_at before update on public.profiles
for each row execute procedure public.set_updated_at();
drop trigger if exists opportunities_set_updated_at on public.opportunities;
create trigger opportunities_set_updated_at before update on public.opportunities
for each row execute procedure public.set_updated_at();
drop trigger if exists applications_set_updated_at on public.applications;
create trigger applications_set_updated_at before update on public.applications
for each row execute procedure public.set_updated_at();

alter table public.profiles enable row level security;
alter table public.categories enable row level security;
alter table public.opportunities enable row level security;
alter table public.saved_opportunities enable row level security;
alter table public.applications enable row level security;
alter table public.opportunity_reports enable row level security;
alter table public.opportunity_submissions enable row level security;
alter table public.verification_records enable row level security;
alter table public.user_roles enable row level security;

-- Profiles: users can read and update only their own profile.
drop policy if exists "Profiles are readable by owner or staff" on public.profiles;
create policy "Profiles are readable by owner or staff" on public.profiles
for select to authenticated using (id = auth.uid() or public.is_staff());
drop policy if exists "Users update own profile" on public.profiles;
create policy "Users update own profile" on public.profiles
for update to authenticated using (id = auth.uid()) with check (id = auth.uid());

-- Categories are public reference data; only admins can change them.
drop policy if exists "Categories are public" on public.categories;
create policy "Categories are public" on public.categories
for select using (true);
drop policy if exists "Admins manage categories" on public.categories;
create policy "Admins manage categories" on public.categories
for all to authenticated using (public.is_admin()) with check (public.is_admin());

-- Only published opportunities are public. Staff can review all records.
drop policy if exists "Published opportunities are public" on public.opportunities;
create policy "Published opportunities are public" on public.opportunities
for select using (status = 'published' or public.is_staff());
drop policy if exists "Staff manage opportunities" on public.opportunities;
create policy "Staff manage opportunities" on public.opportunities
for all to authenticated using (public.is_staff()) with check (public.is_staff());

-- A user can save and track only their own opportunities.
drop policy if exists "Users read own saved opportunities" on public.saved_opportunities;
create policy "Users read own saved opportunities" on public.saved_opportunities
for select to authenticated using (user_id = auth.uid());
drop policy if exists "Users save published opportunities" on public.saved_opportunities;
create policy "Users save published opportunities" on public.saved_opportunities
for insert to authenticated with check (
  user_id = auth.uid() and exists (
    select 1 from public.opportunities o
    where o.id = opportunity_id and o.status = 'published'
  )
);
drop policy if exists "Users unsave own opportunities" on public.saved_opportunities;
create policy "Users unsave own opportunities" on public.saved_opportunities
for delete to authenticated using (user_id = auth.uid());

drop policy if exists "Users manage own applications" on public.applications;
create policy "Users manage own applications" on public.applications
for all to authenticated using (user_id = auth.uid()) with check (
  user_id = auth.uid() and exists (
    select 1 from public.opportunities o
    where o.id = opportunity_id and o.status = 'published'
  )
);
drop policy if exists "Staff read applications" on public.applications;
create policy "Staff read applications" on public.applications
for select to authenticated using (public.is_staff());

-- Authenticated users may report an opportunity; staff can review reports.
drop policy if exists "Users submit reports" on public.opportunity_reports;
create policy "Users submit reports" on public.opportunity_reports
for insert to authenticated with check (
  reporter_id = auth.uid() and exists (
    select 1 from public.opportunities o where o.id = opportunity_id
  )
);
drop policy if exists "Reporters read own reports" on public.opportunity_reports;
create policy "Reporters read own reports" on public.opportunity_reports
for select to authenticated using (reporter_id = auth.uid() or public.is_staff());
drop policy if exists "Staff manage reports" on public.opportunity_reports;
create policy "Staff manage reports" on public.opportunity_reports
for update to authenticated using (public.is_staff()) with check (public.is_staff());

-- Opportunity suggestions are private to their submitter and staff until reviewed.
drop policy if exists "Users submit opportunities" on public.opportunity_submissions;
create policy "Users submit opportunities" on public.opportunity_submissions
for insert to authenticated with check (submitter_id = auth.uid());
drop policy if exists "Submitters and staff read submissions" on public.opportunity_submissions;
create policy "Submitters and staff read submissions" on public.opportunity_submissions
for select to authenticated using (submitter_id = auth.uid() or public.is_staff());
drop policy if exists "Staff review submissions" on public.opportunity_submissions;
create policy "Staff review submissions" on public.opportunity_submissions
for update to authenticated using (public.is_staff()) with check (public.is_staff());

-- Verification history is visible to staff; public sees only the published status on the opportunity.
drop policy if exists "Staff manage verification records" on public.verification_records;
create policy "Staff manage verification records" on public.verification_records
for all to authenticated using (public.is_staff()) with check (public.is_staff());

-- Role assignments are never writable by normal client sessions.
drop policy if exists "Staff read roles" on public.user_roles;
create policy "Staff read roles" on public.user_roles
for select to authenticated using (public.is_admin());

grant usage on schema public to anon, authenticated;
grant select on public.categories to anon, authenticated;
grant select on public.opportunities to anon, authenticated;
grant select, update on public.profiles to authenticated;
grant select, insert, delete on public.saved_opportunities to authenticated;
grant select, insert, update, delete on public.applications to authenticated;
grant select, insert, update on public.opportunity_reports to authenticated;
grant select, insert, update on public.opportunity_submissions to authenticated;
grant select, insert, update, delete on public.verification_records to authenticated;
grant select on public.user_roles to authenticated;
