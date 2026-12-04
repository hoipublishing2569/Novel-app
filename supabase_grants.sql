-- =====================================================
-- Novel App : แก้ error "permission denied for table clips"
-- สาเหตุ: ตารางที่สร้างผ่าน SQL ยังไม่ได้ให้สิทธิ์ (GRANT) กับผู้ใช้ที่ล็อกอิน
-- (RLS policy อย่างเดียวไม่พอ ต้องมีสิทธิ์ระดับตารางด้วย)
-- รันใน SQL Editor ได้เลย รันซ้ำได้ ไม่ error
-- =====================================================

grant usage on schema public to anon, authenticated;

-- คลิป/รูปที่นักอ่านอัปโหลด: ดูได้ + เพิ่มได้ (RLS ยังคุมว่าเพิ่มได้เฉพาะของตัวเอง)
grant select, insert on table public.clips to authenticated;

-- Chart: ดูได้อย่างเดียว
grant select on table public.novels to authenticated;

-- โปรไฟล์: ดูได้เฉพาะของตัวเอง (RLS คุมอยู่)
grant select on table public.profiles to authenticated;
