-- Optional Supabase schema for syncing user preferences
create table if not exists profiles (
  id uuid primary key references auth.users(id) on delete cascade,
  display_name text,
  favorite_genre_ids integer[] default '{}',
  genre_preferences jsonb default '{}',
  onboarding_complete boolean default false,
  updated_at timestamptz default now()
);

create table if not exists swipes (
  id bigserial primary key,
  user_id uuid references profiles(id) on delete cascade,
  movie_id integer not null,
  action text not null check (action in ('dislike', 'interested', 'watched', 'favorite')),
  created_at timestamptz default now()
);

create table if not exists favorites (
  user_id uuid references profiles(id) on delete cascade,
  movie_id integer not null,
  movie_data jsonb not null,
  created_at timestamptz default now(),
  primary key (user_id, movie_id)
);

alter table profiles enable row level security;
alter table swipes enable row level security;
alter table favorites enable row level security;

create policy "Users own profile" on profiles for all using (auth.uid() = id);
create policy "Users own swipes" on swipes for all using (auth.uid() = user_id);
create policy "Users own favorites" on favorites for all using (auth.uid() = user_id);
