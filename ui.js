/* ตัวช่วยแสดงผลหน้าหลัก: พื้นที่ดีไซน์ 1440x900 พอดีหน้าต่าง (ไม่ต้องเลื่อน) + วางข้อความให้ตรงตำแหน่งในไฟล์ดีไซน์ */
const UI = (() => {
  const W = 1440, H = 900;

  function layout(){
    const s = Math.min(innerWidth / W, innerHeight / H);
    const st = document.getElementById('stage');
    st.style.transform = `scale(${s})`;
    st.style.left = ((innerWidth - W * s) / 2) + 'px';
    // แถบสีเต็มความกว้างหน้าต่าง ตามแถบในดีไซน์ (ดำ 0-149 / ขาว 149-279 / ชมพู 279-810 / ม่วง 810-900)
    const p = v => (v * s) + 'px';
    document.body.style.background =
      `linear-gradient(to bottom,#000 0,#000 ${p(149)},#fff ${p(149)},#fff ${p(279)},#FFC2E8 ${p(279)},#FFC2E8 ${p(810)},#CB6CE6 ${p(810)})`;
  }

  /* วางข้อความโดยให้ "ขอบหมึก" ของตัวอักษรตรงกับกล่องข้อความในดีไซน์ (กลาง x,y และความกว้าง) */
  async function drawTexts(list){
    const svg = document.getElementById('texts'), ns = 'http://www.w3.org/2000/svg';
    const cv = document.createElement('canvas').getContext('2d');
    svg.replaceChildren();
    for(const t of list){
      const fam = t.font || "'Prompt','Noto Sans Thai',sans-serif", wt = t.weight || 300;
      try{ await document.fonts.load(`${wt} 100px ${fam}`, t.text); }catch(e){}
      cv.font = `${wt} 100px ${fam}`;
      const m = cv.measureText(t.text);
      const k = t.w / (m.actualBoundingBoxLeft + m.actualBoundingBoxRight);
      const el = document.createElementNS(ns, 'text');
      el.textContent = t.text;
      el.setAttribute('x', t.cx - ((m.actualBoundingBoxRight - m.actualBoundingBoxLeft) / 2) * k);
      el.setAttribute('y', t.cy - ((m.actualBoundingBoxDescent - m.actualBoundingBoxAscent) / 2) * k);
      el.setAttribute('fill', t.fill || '#000');
      el.style.fontFamily = fam; el.style.fontWeight = wt; el.style.fontSize = (100 * k) + 'px';
      svg.appendChild(el);
    }
  }

  /* ข้อความที่ใช้ร่วมกันทั้งสองหน้า: หัวเว็บ ปุ่มเมนู footer */
  const shared = [
    { text:'Novel App',      cx:720.5,  cy:77.5,  w:145, fill:'#fff', font:'Arial,sans-serif', weight:400 },
    { text:'อ่านอะไรดี',     cx:166.5,  cy:209.5, w:87,  fill:'#fff' },
    { text:'Chart',          cx:524,    cy:211,   w:50,  fill:'#fff' },
    { text:'ชั้นหนังสือ',    cx:879,    cy:206,   w:84,  fill:'#fff' },
    { text:'เติมเหรียญ',     cx:1257,   cy:211.5, w:88,  fill:'#fff' },
    { text:'คู่มือการใช้งาน', cx:1152.5, cy:854.5, w:125, fill:'#fff' },
    { text:'ติดต่อเรา',      cx:1338,   cy:851.5, w:76,  fill:'#fff' },
  ];

  function init(extraTexts){
    layout(); addEventListener('resize', layout);
    document.getElementById('nav-read').onclick  = () => location.href = 'read.html';
    document.getElementById('nav-chart').onclick = () => location.href = 'chart.html';
    return drawTexts(shared.concat(extraTexts || []));
  }

  /* ต้อง login ก่อน ไม่งั้นกลับหน้า Login */
  async function requireLogin(){
    const { data:{ session } } = await sb.auth.getSession();
    if(!session){ location.replace('login.html'); return false; }
    return true;
  }
  return { init, requireLogin };
})();
