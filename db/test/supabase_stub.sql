-- Minimal stand-in for what Supabase provides, so the migrations and policies can be tested on plain Postgres.
create role anon nologin;
create role authenticated nologin;
create role service_role nologin bypassrls; -- Supabase: the Edge Functions' server-side role
create schema auth;
create table auth.users (id uuid primary key default gen_random_uuid(), email text, raw_user_meta_data jsonb default '{}'::jsonb);
-- Supabase: auth.uid() = the "sub" claim of the request's JWT
create function auth.uid() returns uuid language sql stable as $$
  select nullif(coalesce(current_setting('request.jwt.claim.sub', true), current_setting('request.jwt.claims', true)::jsonb ->> 'sub'), '')::uuid
$$;
grant usage on schema auth to anon, authenticated;
grant execute on function auth.uid() to anon, authenticated;
grant usage on schema public to anon, authenticated, service_role;
-- Supabase Storage: only the parts the policies touch (buckets, objects with row level security)
create schema storage;
create table storage.buckets (id text primary key, name text not null, public boolean not null default false, file_size_limit bigint, allowed_mime_types text[]);
create table storage.objects (id uuid primary key default gen_random_uuid(), bucket_id text references storage.buckets (id), name text, owner uuid);
alter table storage.objects enable row level security;
grant usage on schema storage to anon, authenticated, service_role;
grant select, insert, update, delete on storage.objects to anon, authenticated;
-- Supabase's default privileges: every table, function and sequence created later in public is open to the API roles.
-- Reproduced here so the tests see the real state; the migrations have to close it (0014) and grant only what they mean.
alter default privileges in schema public grant all on tables to anon, authenticated;
-- the real project gives service_role NO read or write on new tables: a migration has to grant what an Edge Function needs
alter default privileges in schema public grant references, trigger, truncate on tables to service_role;
alter default privileges in schema public grant all on functions to anon, authenticated, service_role;
alter default privileges in schema public grant all on sequences to anon, authenticated, service_role;

-- as in Supabase: the folders of an object path (all parts but the file name)
create function storage.foldername(name text) returns text[] language plpgsql as $$
declare _parts text[];
begin
  select string_to_array(name, '/') into _parts;
  return _parts[1:array_length(_parts, 1) - 1];
end $$;
