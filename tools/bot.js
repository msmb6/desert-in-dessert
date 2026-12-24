// 자동 플레이 (보통 규칙). ?trial&reset 으로 연 탭의 자바스크립트로 붙여 넣음. 12/23: 용광로 → 선물 → 하트 → 이벤트까지 포함
// 결과: log(할 일·스테이지), hearts(하트가 오른 시각), story(본 이야기), errs
window.INF = () => { ddInfo(); return JSON.parse(ddOut); };
if (!window.__rafW) { const w = new Worker(URL.createObjectURL(new Blob(['setInterval(()=>postMessage(0),16)'], { type: 'text/javascript' }))); let q = new Map(), id = 1e6; window.__rafW = w; window.requestAnimationFrame = cb => { id++; q.set(id, cb); return id; }; window.cancelAnimationFrame = i => q.delete(i); w.onmessage = () => { if (window.botTick) botTick(); if (!q.size) return; const c = q; q = new Map(); const t = performance.now(); for (const f of c.values()) f(t); }; }
window.errs = window.errs || []; for (const k of ['error']) { const o = console[k]; console[k] = (...a) => { errs.push(a.join(' ').slice(0, 200)); o(...a); }; }
window.log = []; window.hearts = []; window.story = []; window.gave = {};
window.bot = { n: 0, last: '', stage: '', aff: [0, 0], evs: 0, busy: 0, who: 0 };
window.botTick = () => {
  bot.n++; if (bot.n % 12 || bot.off) return;
  const o = INF(), m = +(o.play / 60).toFixed(1), st = o.loop + '-' + o.stage, L = o.lv;
  if (st !== bot.stage) { bot.stage = st; log.push([m, 'STAGE', st, Math.round(o.money)]); }
  const g = o.guide.replace(/\n/g, ' ').replace(/\(지금.*?\)|\d+%|\d+층/g, '').slice(0, 60); if (g !== bot.last) { bot.last = g; log.push([m, g, Math.round(o.money)]); }
  [1, 3].forEach((k, i) => { if (o.aff[k] !== bot.aff[i]) { bot.aff[i] = o.aff[k]; hearts.push([m, i ? '세크메트' : '네페르', o.aff[k]]); } });
  if (o.evs.length !== bot.evs) { bot.evs = o.evs.length; story.push([m, o.evs[o.evs.length - 1]]); }
  ddDo('skip'); if (bot.busy) return; ddDo('first');
  const kiln = o.pads.find(p => p[0] === 'kiln'), nef = o.pads.some(p => p[0] === 'priest') || o.loop > 1, sek = o.pads.some(p => p[0] === 'lion') || o.loop > 1;
  const wantGift = kiln && ((nef && o.aff[1] < 7) || (sek && o.aff[3] < 7));
  if (o.bin >= o.cap * .95 && !o.mach) { ddDo('machine'); if (wantGift && o.sacks < 30 && !(bot.pours = ((bot.pours || 0) + 1) % 3)) ddDo('mode:sack');      /* 평소엔 게임이 고른 대로 (건물에 포대가 모자라면 알아서 '포대로') */ }
  if (bot.n % 36 === 0) {
    for (const k of ['shovel', 'radius', 'speed', 'bin', 'pour', 'partner', 'drill', 'price', 'sack']) ddDo('buy:' + k);
    for (const k of ['bp_research', 'vacuum', 'bp_priest', 'bp_kiln', 'bp_lion', 'drill', 'bp_lodge']) ddDo('goods:' + k);
    for (const k of ['research', 'priest', 'kiln', 'lion', 'lodge']) ddDo('build:' + k);
    for (const k of ['compress', 'press_pack', 'auto_pour', 'ult_storm', 'big_kiln', 'bellows', 'auto_feed', 'ult_cats', 'ult_quake']) ddDo('skill:' + k);
    ddDo('order'); if (!wantGift) ddDo('sell');
  }
  if (wantGift && kiln[1] < 2 && bot.n % 24 === 0) { ddDo('bake:amulet'); ddDo('bake:perfume'); ddDo('bake:flower'); }
  const have = ['amulet', 'perfume', 'flower'].filter(k => o.crafts[k] > 0);
  if (bot.n % 240 === 0 && !o.mach && (nef || sek)) {      // 디저트에 들러 대화·선물·새 이야기 하나
    const who = nef && (!sek || o.aff[0] <= o.aff[2]) ? 'nefer' : 'sekhmet'; bot.busy = 1; ddDo('talk:' + who);
    setTimeout(() => { for (const k of have) for (let i = 0; i < o.crafts[k]; i++) { ddDo('give:' + k); gave[who + ':' + k] = (gave[who + ':' + k] || 0) + 1; } }, 200);
    setTimeout(() => { ddDo('close'); bot.busy = 0; if (INF().newev) ddDo('event'); }, 500);
  }
  if (/필살기/.test(o.guide) && bot.n % 60 === 0) ddDo('ult');
  bot.same = o.altar_left === bot.al ? (bot.same || 0) + 1 : 0; bot.al = o.altar_left;
  let t = (/벽돌|돌|드릴/.test(o.guide) && o.stage >= 3 && L.drill > 0) ? 'drill' : (L.vacuum > 0 ? 'vacuum' : 'shovel'); if (bot.same > 25 && L.drill > 0) t = bot.same % 50 > 25 ? 'drill' : 'vacuum';
  if (o.pyr.length && L.drill > 0) t = o.pyr[4] > (o.tool === 'drill' ? 40 : 160) ? 'drill' : 'vacuum';      // 피라미드: 드러난 돌이 있으면 드릴, 모래에 덮였으면 청소기 (예전엔 드릴을 절반만 써서 26분, 사람처럼 하면 7~9분)
  if (o.tool !== t && bot.n % 24 === 0) ddDo('tool:' + t);
  if (o.guide.includes('다음 모래산') || (o.prog >= 1 && bot.n % 120 === 0)) ddDo('next');
};
