-- =====================================================
-- Novel App : ส่วนเพิ่มสำหรับหน้า "อัปโหลดเนื้อหา"
-- รันไฟล์นี้ "เพิ่ม" ใน SQL Editor (ไม่ต้องรัน supabase.sql ซ้ำ)
-- รันซ้ำได้ ไม่ error
-- =====================================================

-- 1) ชนิดเนื้อหาในตาราง clips (คลิปวิดีโอ / รูปภาพ)
alter table public.clips
  add column if not exists media_type text not null default 'video';

alter table public.clips drop constraint if exists clips_media_type_check;
alter table public.clips
  add constraint clips_media_type_check check (media_type in ('video','image'));

-- 2) ที่เก็บไฟล์ (Storage bucket "media")  อัปโหลดได้ไม่เกิน 50 MB ต่อไฟล์
insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values (
  'media', 'media', true, 52428800,
  array['video/mp4','video/webm','video/quicktime','image/jpeg','image/png','image/webp','image/gif']
)
on conflict (id) do update
  set public = excluded.public,
      file_size_limit = excluded.file_size_limit,
      allowed_mime_types = excluded.allowed_mime_types;

-- 3) สมาชิกที่ล็อกอินอัปโหลดได้ เฉพาะในโฟลเดอร์ที่ชื่อตรงกับ user id ของตัวเอง
drop policy if exists "media_insert_own_folder" on storage.objects;
create policy "media_insert_own_folder" on storage.objects
  for insert to authenticated
  with check (
    bucket_id = 'media'
    and (storage.foldername(name))[1] = auth.uid()::text
  );

-- (ในอนาคตจะล็อกให้เฉพาะนักเขียน: เพิ่มเงื่อนไขตรวจ role ใน policy "media_insert_own_folder"
--  และใน policy "clips_insert_own" ของตาราง clips)
