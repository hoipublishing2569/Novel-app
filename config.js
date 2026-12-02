/* ตั้งค่า Supabase (ใส่ค่าของโปรเจกต์ตัวเอง) - ใช้ anon key เท่านั้น ห้ามใส่ service_role */
const SUPABASE_URL = 'https://lbsjksgzjiprfxcversj.supabase.co';
const SUPABASE_ANON_KEY = 'sb_publishable_6py4Fnn0FFB0R11tHonvRA_ncKN-gua';
const sb = window.supabase.createClient(SUPABASE_URL, SUPABASE_ANON_KEY);
