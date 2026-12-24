// bot.js 다음에 붙여 넣음: 갤러리 64장면을 정상 플레이로 모두 여는 봇 ('전체 해금' 단추는 안 씀)
// 결과: gal([분, 산, 장면]), 다 모으면 galDone
window.gal = []; window.galSeen = new Set(); window.galDone = 0;
{
  const base = window.botTick; const T = 64;
  const DRESS = ['hero_modern', 'sek_modern', 'hero_sleep', 'sek_sleep', 'hero_swim', 'sek_swim', 'hero_festival', 'sek_festival'];
  let n = 0;
  window.botTick = () => {
    base(); n++; if (n % 60 || galDone) return;
    const o = INF(), m = +(o.play / 60).toFixed(1), st = o.loop + '-' + o.stage;
    for (const id of o.gal) if (!galSeen.has(id)) { galSeen.add(id); gal.push([m, st, id]); }
    if (galSeen.size >= T) { galDone = m; return; }
    ddDo('aim:' + (/가운데/.test(o.guide) ? 0.25 : 1));
    if (o.blocked || bot.busy) return;
    ddDo('claim'); ddDo('deal');
    for (const d of DRESS) ddDo('costume:' + d);
    const allDress = DRESS.every(d => o.owned.includes(d));
    if (allDress && o.cats.some(c => c < 15)) ddDo('snack');
    if (n % 180 === 0) for (let i = 0; i < 5; i++) if (o.cats[i] < 15 && (o.catchat[i] > 0 || allDress)) ddDo('pet:' + i);
    if (n % 120 === 0) ddDo('event');
    // 선물·주문에 포대가 필요한 동안엔 사람처럼 '포대로'를 눌러 둠
    const needSacks = o.st.orders < 14 || o.aff[1] < 7 || o.aff[3] < 7;
    if (o.mach) { if (needSacks && o.sacks < 40 && bot.pick !== 'sack') { bot.pick = 'sack'; ddDo('pick:sack'); } else if ((!needSacks || o.sacks > 90) && bot.pick === 'sack') { bot.pick = 'money'; ddDo('pick:money'); } }
  };
}
