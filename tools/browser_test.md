# 브라우저 자동 시험 (숨겨진 창에서도 돌리기)

브라우저 창이 숨겨지거나 다른 창에 가려지면 requestAnimationFrame이 초당 1번으로 줄어 게임이 멈춘 것처럼 됨.
시험 페이지에서만 rAF를 Worker 타이머로 바꾸면 가려져도 60프레임으로 돈다 (12/22 확인, 게임 코드는 그대로).

```js
window.ddRaf = function () {
  if (window.__rafW) return 'already';
  const w = new Worker(URL.createObjectURL(new Blob(['setInterval(()=>postMessage(0),16)'], {type:'text/javascript'})));
  let q = new Map(), id = 1e6; window.__rafW = w; window.__ticks = 0;
  window.requestAnimationFrame = cb => { id++; q.set(id, cb); return id; };
  window.cancelAnimationFrame = i => q.delete(i);
  w.onmessage = () => { if (!q.size) return; const c = q; q = new Map(); __ticks++; const t = performance.now(); for (const f of c.values()) f(t); };
};
```

- 불러온 뒤 `__ticks`가 0이면 첫 rAF가 아직 안 온 것 → 스크린샷을 한 번 찍으면 깨어남
- 새 빌드는 `fetch('index.pck', {cache:'reload'})`를 **끝까지** 받은 뒤 새로고침 (안 그러면 최대 10분간 예전 빌드로 시험하게 됨)
- `ddDo('first')` 팝업 첫 버튼(클리어 창 → 다음 회차), `ddDo('ok')` 마지막 버튼, `ddDo('order')` 주문 납품

## 시험에 꼭 넣을 것 (12/23 사용자)
- 배포하면 먼저 새로고침(파일을 `cache:'reload'`로 끝까지 받은 뒤)하고 시험
- 용광로에서 선물 굽기 → 히로인에게 선물 → 하트 상승까지 (`tools/bot.js`가 자동으로 함)
- 이벤트는 진짜 버튼을 눌러 들어가서(하단 바 디저트 → 이벤트 → 카드) 끝까지 보고 돌아오는지 (`3d/tools/local_web/gift.py`)
