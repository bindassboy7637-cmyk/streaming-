-- Run this in Supabase SQL Editor
create table profiles(id uuid primary key references auth.users on delete cascade, username text unique, is_admin boolean not null default false);
create table titles(id uuid primary key default gen_random_uuid(), name text not null, genre text, description text, created_at timestamptz default now());
create table episodes(id uuid primary key default gen_random_uuid(), title_id uuid not null references titles on delete cascade, num int not null, name text not null, video_key text, unique(title_id,num));
create table watchlist(user_id uuid not null default auth.uid() references auth.users on delete cascade, title_id uuid not null references titles on delete cascade, primary key(user_id,title_id));
create table progress(user_id uuid not null default auth.uid() references auth.users on delete cascade, title_id uuid not null references titles on delete cascade, episode_num int not null, primary key(user_id,title_id));

create function is_admin() returns boolean language sql security definer stable set search_path=public as
$$ select coalesce((select is_admin from profiles where id=auth.uid()),false) $$;

create function handle_new_user() returns trigger language plpgsql security definer set search_path=public as
$$ begin insert into profiles(id,username) values(new.id,new.raw_user_meta_data->>'username'); return new; end $$;
create trigger on_auth_user_created after insert on auth.users for each row execute function handle_new_user();

alter table profiles enable row level security;
alter table titles enable row level security;
alter table episodes enable row level security;
alter table watchlist enable row level security;
alter table progress enable row level security;

create policy "own profile" on profiles for select to authenticated using (id=auth.uid());
create policy "read titles" on titles for select to authenticated using (true);
create policy "admin titles" on titles for all to authenticated using (is_admin()) with check (is_admin());
create policy "read episodes" on episodes for select to authenticated using (true);
create policy "admin episodes" on episodes for all to authenticated using (is_admin()) with check (is_admin());
create policy "own watchlist" on watchlist for all to authenticated using (user_id=auth.uid()) with check (user_id=auth.uid());
create policy "own progress" on progress for all to authenticated using (user_id=auth.uid()) with check (user_id=auth.uid());
