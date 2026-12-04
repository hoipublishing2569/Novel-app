-- =====================================================
-- Novel App : ส่วนเพิ่มสำหรับหน้าผู้ใช้งาน / โปรไฟล์ / ผลงาน / เนื้อหาที่โปรโมท
-- รันไฟล์นี้ "เพิ่ม" ใน SQL Editor (ไม่ต้องรันไฟล์เก่าซ้ำ) รันซ้ำได้ ไม่ error
-- =====================================================

-- 1) เพิ่มข้อมูลในตาราง profiles
alter table public.profiles add column if not exists avatar_url text;                 -- รูปโปรไฟล์ (ว่าง = วงกลมสีดำ)
alter table public.profiles add column if not exists role text not null default 'reader';   -- reader = นักอ่าน, writer = นักเขียน
alter table public.profiles add column if not exists username_changed_at timestamptz;      -- วันที่เปลี่ยนชื่อผู้ใช้ล่าสุด

alter table public.profiles drop constraint if exists profiles_role_check;
alter table public.profiles add constraint profiles_role_check check (role in ('reader','writer'));

-- 2) เปลี่ยนชื่อผู้ใช้: เปลี่ยนได้ 1 ครั้ง แล้วต้องรอครบ 14 วันถึงเปลี่ยนได้อีก (ตรวจที่ฝั่งฐานข้อมูล แก้จากหน้าเว็บไม่ได้)
create or replace function public.change_username(p_username text)
returns jsonb
language plpgsql
security definer
set search_path = public
as $$
declare
  uid uuid := auth.uid();
  cur public.profiles%rowtype;
begin
  if uid is null then
    return jsonb_build_object('status','unauthenticated');
  end if;
  if p_username is null or p_username !~ '^[A-Za-z0-9]+$' then
    return jsonb_build_object('status','invalid');
  end if;

  select * into cur from public.profiles where id = uid;
  if not found then
    return jsonb_build_object('status','no_profile');
  end if;

  if cur.username = p_username::citext then
    return jsonb_build_object('status','same');
  end if;

  if cur.username_changed_at is not null
     and cur.username_changed_at + interval '14 days' > now() then
    return jsonb_build_object('status','too_soon',
                              'next_at', cur.username_changed_at + interval '14 days');
  end if;

  if exists (select 1 from public.profiles where username = p_username::citext and id <> uid) then
    return jsonb_build_object('status','taken');
  end if;

  update public.profiles
     set username = p_username, username_changed_at = now()
   where id = uid;

  return jsonb_build_object('status','ok','next_at', now() + interval '14 days');
exception when unique_violation then
  return jsonb_build_object('status','taken');
end;
$$;

revoke all on function public.change_username(text) from public;
grant execute on function public.change_username(text) to authenticated;

-- 3) ผลงานของนักเขียน (ภาพหน้าปกนิยาย) -- แสดงเฉพาะของตัวเอง
create table if not exists public.works (
  id         uuid primary key default gen_random_uuid(),
  user_id    uuid not null references auth.users(id) on delete cascade,
  title      text,
  cover_url  text not null,
  created_at timestamptz not null default now()
);
create index if not exists works_user_idx on public.works (user_id, created_at desc);

alter table public.works enable row level security;

drop policy if exists "works_select_own" on public.works;
create policy "works_select_own" on public.works
  for select to authenticated using (auth.uid() = user_id);

grant select on table public.works to authenticated;

-- 4) ลบเนื้อหาที่โปรโมท (ลบได้เฉพาะของตัวเอง)
grant delete on table public.clips to authenticated;

drop policy if exists "clips_delete_own" on public.clips;
create policy "clips_delete_own" on public.clips
  for delete to authenticated using (auth.uid() = user_id);

-- ลบไฟล์ใน Storage (ต้องมีสิทธิ์ดูและลบในโฟลเดอร์ของตัวเอง)
drop policy if exists "media_select_own_folder" on storage.objects;
create policy "media_select_own_folder" on storage.objects
  for select to authenticated
  using (bucket_id = 'media' and (storage.foldername(name))[1] = auth.uid()::text);

drop policy if exists "media_delete_own_folder" on storage.objects;
create policy "media_delete_own_folder" on storage.objects
  for delete to authenticated
  using (bucket_id = 'media' and (storage.foldername(name))[1] = auth.uid()::text);

-- 5) สิทธิ์ระดับตารางของ profiles (ดูของตัวเองได้ตามที่ตั้งไว้เดิม)
grant select on table public.profiles to authenticated;
