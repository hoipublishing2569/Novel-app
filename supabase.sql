-- =====================================================
-- Novel App : Supabase schema  (รันใน SQL Editor ทั้งไฟล์)
-- =====================================================

create extension if not exists citext;

-- ---------- 1) profiles : ชื่อผู้ใช้งาน + gmail ----------
create table if not exists public.profiles (
  id         uuid primary key references auth.users(id) on delete cascade,
  username   citext not null unique
             check (username::text ~ '^[A-Za-z0-9]+$'),      -- อังกฤษ+ตัวเลข ไม่มีเว้นวรรค
  email      text not null
             check (email ~* '^[^[:space:]@]+@gmail\.com$'),  -- gmail เท่านั้น
  created_at timestamptz not null default now()
);

alter table public.profiles enable row level security;

-- ผู้ใช้เห็นได้เฉพาะแถวของตัวเอง (ไม่มี policy insert/update/delete = ห้ามแก้จากหน้าเว็บ)
create policy "profiles_select_own" on public.profiles
  for select to authenticated
  using (auth.uid() = id);

-- ---------- 2) trigger : สร้าง profile อัตโนมัติตอนสมัคร ----------
create or replace function public.handle_new_user()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
begin
  insert into public.profiles (id, username, email)
  values (new.id, new.raw_user_meta_data->>'username', new.email);
  return new;
end;
$$;

drop trigger if exists on_auth_user_created on auth.users;
create trigger on_auth_user_created
  after insert on auth.users
  for each row execute function public.handle_new_user();

-- ---------- 3) หา email จาก username (ใช้ตอน Login) ----------
create or replace function public.get_email_by_username(p_username text)
returns text
language sql
security definer
set search_path = public
stable
as $$
  select email from public.profiles where username = p_username::citext limit 1;
$$;

revoke all on function public.get_email_by_username(text) from public;
grant execute on function public.get_email_by_username(text) to anon, authenticated;

-- ---------- 4) clips : คลิปที่นักอ่านอัปโหลด ----------
create table if not exists public.clips (
  id         uuid primary key default gen_random_uuid(),
  user_id    uuid not null references auth.users(id) on delete cascade,
  title      text,
  video_url  text not null,
  created_at timestamptz not null default now()
);

alter table public.clips enable row level security;

create policy "clips_select_logged_in" on public.clips
  for select to authenticated using (true);

create policy "clips_insert_own" on public.clips
  for insert to authenticated with check (auth.uid() = user_id);

-- ---------- 5) novels : ข้อมูลสำหรับหน้า Chart ----------
create table if not exists public.novels (
  id         uuid primary key default gen_random_uuid(),
  title      text not null,
  cover_url  text,
  score      numeric not null default 0,   -- คะแนน/ยอดจำหน่าย
  created_at timestamptz not null default now()
);

create index if not exists novels_score_idx on public.novels (score desc);

alter table public.novels enable row level security;

create policy "novels_select_logged_in" on public.novels
  for select to authenticated using (true);

-- (ไม่มี policy insert/update ให้ผู้ใช้ทั่วไป: เพิ่มคะแนนผ่าน Dashboard หรือ service_role เท่านั้น)

-- =====================================================
-- ตั้งค่าใน Dashboard เพิ่มเติม (ทำเอง):
--  Authentication > Providers > Email > Minimum password length = 8
--  Authentication > Rate Limits  (จำกัดจำนวนครั้งต่อชั่วโมง)
--  Authentication > Providers > Email > Confirm email (เปิดไว้เพื่อความปลอดภัย)
-- =====================================================
