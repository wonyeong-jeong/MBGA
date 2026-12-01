-- 운동 기록 앱 DB 스키마
-- Supabase 대시보드 → SQL Editor → New query 에 전체를 붙여넣고 Run 하세요. (한 번만)

-- 1) 회원 정보 ---------------------------------------------------------------
create table if not exists public.profiles (
  id         uuid primary key references auth.users on delete cascade,
  email      text,
  name       text,
  nickname   text,
  age        int  check (age between 10 and 100),
  gender     text check (gender in ('남성','여성')),
  height     numeric check (height between 100 and 250),
  created_at timestamptz default now()
);
create unique index if not exists profiles_nickname_key on public.profiles (lower(nickname));
alter table public.profiles enable row level security;
drop policy if exists "본인 프로필 조회" on public.profiles;
create policy "본인 프로필 조회" on public.profiles for select using (auth.uid() = id);
drop policy if exists "본인 프로필 수정" on public.profiles;
create policy "본인 프로필 수정" on public.profiles for update using (auth.uid() = id) with check (auth.uid() = id);

-- 가입하면 회원 정보를 자동으로 만든다
create or replace function public.handle_new_user() returns trigger
language plpgsql security definer set search_path = public as $$
begin
  insert into public.profiles (id, email, name, nickname, age, gender, height)
  values (
    new.id, new.email,
    left(new.raw_user_meta_data->>'name', 30),
    nullif(left(new.raw_user_meta_data->>'nickname', 16), ''),
    nullif(new.raw_user_meta_data->>'age', '')::int,
    new.raw_user_meta_data->>'gender',
    nullif(new.raw_user_meta_data->>'height', '')::numeric
  );
  return new;
end $$;
drop trigger if exists on_auth_user_created on auth.users;
create trigger on_auth_user_created after insert on auth.users
  for each row execute function public.handle_new_user();

-- 닉네임 중복 확인 (가입 화면에서 사용)
create or replace function public.nickname_available(n text) returns boolean
language sql stable security definer set search_path = public as $$
  select not exists (select 1 from public.profiles where lower(nickname) = lower(n));
$$;
revoke all on function public.nickname_available(text) from public;
grant execute on function public.nickname_available(text) to anon, authenticated;

-- 2) 기록 (운동·체크인·신체·식단·설정) ----------------------------------------
create table if not exists public.entries (
  user_id    uuid not null default auth.uid() references auth.users on delete cascade,
  id         text not null,
  kind       text,
  data       jsonb not null,
  updated_at timestamptz default now(),
  primary key (user_id, id)
);
alter table public.entries enable row level security;
drop policy if exists "본인 기록만" on public.entries;
create policy "본인 기록만" on public.entries for all
  using (auth.uid() = user_id) with check (auth.uid() = user_id);

-- 3) AI 사용량 (하루 횟수 제한용) ---------------------------------------------
create table if not exists public.ai_usage (
  user_id uuid references auth.users on delete cascade,
  day     date default current_date,
  n       int  default 0,
  primary key (user_id, day)
);
alter table public.ai_usage enable row level security;  -- 정책 없음: 아래 함수로만 접근

create or replace function public.ai_bump() returns int
language plpgsql security definer set search_path = public as $$
declare c int;
begin
  if auth.uid() is null then raise exception 'not signed in'; end if;
  insert into public.ai_usage (user_id, day, n) values (auth.uid(), current_date, 1)
  on conflict (user_id, day) do update set n = ai_usage.n + 1
  returning n into c;
  return c;
end $$;
revoke all on function public.ai_bump() from public;
grant execute on function public.ai_bump() to authenticated;

-- 4) 회원 탈퇴 (계정 + 모든 기록 삭제) ----------------------------------------
create or replace function public.delete_me() returns void
language sql security definer set search_path = public as $$
  delete from auth.users where id = auth.uid();
$$;
revoke all on function public.delete_me() from public;
grant execute on function public.delete_me() to authenticated;
