import asyncio,sys,os,json,time,http.server,threading,functools
from playwright.async_api import async_playwright
import atexit,tempfile
# 어느 컴퓨터에서나 돌게: 저장소 안의 글은 dd_text, 그림·기록은 dd_out(임시 폴더의 dd 폴더, DD_TMP로 바꿀 수 있음) (자동 작업 190)
DD_ROOT=os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)),'../../..')); DD_TMP=os.environ.get('DD_TMP') or os.path.join(tempfile.gettempdir(),'dd'); os.makedirs(DD_TMP,exist_ok=True)
def dd_text(n): return open(os.path.join(DD_ROOT,n),encoding='utf-8').read()
def dd_out(n): return os.path.join(DD_TMP,n)
WEBKIT=os.environ.get('DD_BROWSER')=='webkit'      # 사파리와 같은 엔진으로 (자동 작업 217 — webkit_pg.py)
if WEBKIT: sys.path.insert(0,os.path.dirname(os.path.abspath(__file__))); import webkit_pg as _A; async_playwright=_A.async_playwright
else: from playwright import async_api as _A
# 시험이 연 모든 화면의 콘솔 오류(SCRIPT ERROR·USER ERROR·페이지 오류)를 모아 끝날 때 적음 → suite.py가 보고 실패로 침. 일부러 망가뜨리는 시험은 KNOWN.append('그 오류의 일부') (자동 작업 161)
ERRS=[]; KNOWN=['The database connection is closing']      # 뒤의 것: 시험이 탭을 닫는 순간 저장 중이면 남는 줄 (저장 자체는 save_test.py가 따로 봄)
def _listen(cls):
    f=cls.new_page
    async def new_page(self,*a,**k):
        pg=await f(self,*a,**k); pg.on('console',lambda m:ERRS.append(m.text[:300]) if m.type=='error' or 'ERROR' in m.text else None); pg.on('pageerror',lambda e:ERRS.append('PE '+str(e)[:300])); return pg
    cls.new_page=new_page
for _c in((_A.Context,) if WEBKIT else (_A.Browser,_A.BrowserContext)): _listen(_c)
def errs(): return [e for e in dict.fromkeys(ERRS) if not any(k in e for k in KNOWN)]
atexit.register(lambda:errs() and print('[오류 줄]',len(errs()),errs()[:5],flush=True))
FAST=True      # 3D만 거칠게 그려 두 배 넘게 빨리 (글자·창은 그대로). 화면을 눈으로 볼 시험은 import한 뒤 run.FAST=False 대신 serve(…,fast=False)
TICKS=int(os.environ.get('DD_TICKS','0'))      # 2로 두면 물리 계산이 초당 2번 → 화면이 물리보다 빠른 컴퓨터에서만 나는 오류를 잡음 (DD_TICKS=2 python3 suite.py …)
def serve(d,port,fast=None):
    class H(http.server.SimpleHTTPRequestHandler):
        def log_message(self,*a): pass
        def do_GET(self):
            js=('window.ddFast=1;' if (FAST if fast is None else fast) else '')+(f'window.ddTicks={TICKS};' if TICKS else '')
            if WEBKIT: js=_A.head()+js
            if js and self.path.split('?')[0].endswith('/index.html'):
                t=open(os.path.join(d,'index.html'),'rb').read().replace(b'<head>',b'<head><script>'+js.encode()+b'</script>',1)
                self.send_response(200); self.send_header('Content-Type','text/html; charset=utf-8'); self.send_header('Content-Length',str(len(t))); self.end_headers(); self.wfile.write(t)
            else: super().do_GET()
    s=http.server.ThreadingHTTPServer(('127.0.0.1',port),functools.partial(H,directory=d)); threading.Thread(target=s.serve_forever,daemon=True).start(); return s
async def boot(p,d,port,q='?debug',w=640,h=360,fast=None):
    serve(d,port,fast); b=await p.chromium.launch(args=['--autoplay-policy=no-user-gesture-required','--mute-audio']); pg=await b.new_page(viewport={'width':w,'height':h})
    pg.logs=[]; pg.on('console',lambda m:pg.logs.append(m.text[:300])); pg.on('pageerror',lambda e:pg.logs.append('PE '+str(e)[:300]))
    await pg.goto(f'http://127.0.0.1:{port}/index.html{q}'); 
    await ready(pg); await asyncio.sleep(.6); await pg.evaluate("ddDo('start')"); await until(pg,lambda i:i['wins']!=[] or i['intro']>=0,2); await pg.evaluate("ddDo('skip')"); await asyncio.sleep(.6); return b,pg
async def ready(pg,sec=60):      # 게임이 다 켜질 때까지 (불러오기 화면이 사라질 때까지)
    for _ in range(int(sec*5)):
        if await pg.evaluate("typeof window.ddDo==='function'&&!document.getElementById('status')"): return True
        await asyncio.sleep(.2)
async def info(pg): return json.loads(await pg.evaluate("(()=>{ddInfo();return ddOut})()"))
async def until(pg,f,sec,gap=.15):      # f(info)가 참이 될 때까지, 길어야 sec초. 마지막 info를 돌려줌
    t=time.time()
    while True:
        i=await info(pg)
        if f(i) or time.time()-t>sec: return i
        await asyncio.sleep(gap)
