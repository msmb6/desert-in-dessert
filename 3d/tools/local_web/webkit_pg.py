"""사파리와 같은 엔진(WebKit)으로 시험하기 — 크롬용 시험 파일을 그대로 씀 (자동 작업 217)

  apt-get install webkit2gtk-driver xvfb      (우분투 24.04 기준. 맥이면 진짜 사파리로 하는 편이 나음)
  DD_BROWSER=webkit DD_JOBS=1 python3 suite.py <빌드 폴더> <포트> [이름 일부 ...]

run.py가 쓰는 Playwright 기능 가운데 시험에 나오는 것만 WebDriver로 흉내 냄.
못 하는 것: 네트워크 막기(route), 개발자 도구(new_cdp_session), '동작 줄이기' 켜기, 클립보드 허락 → 그런 시험은 크롬으로만."""
import asyncio,atexit,base64,io,json,os,socket,subprocess,time,urllib.error,urllib.request
BIN='/usr/lib/x86_64-linux-gnu/webkit2gtk-4.1/MiniBrowser'
# 쪽이 스스로 콘솔 글을 모아 둠 (WebDriver에는 콘솔을 듣는 길이 없음) → 서버(run.py serve)가 <head> 맨 앞에 넣음
HOOK="window.__l=[];['log','warn','error','info'].forEach(function(k){var o=console[k];console[k]=function(){try{__l.push([k==='warn'?'warning':k,Array.prototype.join.call(arguments,' ').slice(0,600)])}catch(e){}o.apply(console,arguments)}});addEventListener('error',function(e){__l.push(['pageerror',String(e.message)])});addEventListener('unhandledrejection',function(e){__l.push(['pageerror',String(e.reason&&(e.reason.message||e.reason))])});"
INIT=[]      # add_init_script로 넣은 것 (같은 시험 안의 모든 쪽에 들어감)
def head(): return HOOK+''.join(j+'\n;' for j in INIT)
KEY={'Escape':'\ue00c','Enter':'\ue007','Tab':'\ue004','Space':' ','Backspace':'\ue003','Delete':'\ue017','ArrowLeft':'\ue012','ArrowUp':'\ue013','ArrowRight':'\ue014','ArrowDown':'\ue015','Shift':'\ue008','Control':'\ue009','Alt':'\ue00a','Meta':'\ue03d','Home':'\ue011','End':'\ue010','PageUp':'\ue00e','PageDown':'\ue00f',**{'F%d'%n:chr(0xe030+n) for n in range(1,13)}}
def key(k): return KEY.get(k) or (k[3:].lower() if k.startswith('Key') and len(k)==4 else k[5:] if k.startswith('Digit') else k)
def free():
    s=socket.socket(); s.bind(('127.0.0.1',0)); p=s.getsockname()[1]; s.close(); return p
PROCS=[]
def stop(p):
    if p.poll() is None:
        p.terminate()
        try: p.wait(5)
        except subprocess.TimeoutExpired: p.kill()
atexit.register(lambda:[stop(p) for p in PROCS])
OPEN=urllib.request.build_opener(urllib.request.ProxyHandler({}))
class Msg:
    def __init__(s,t,x): s.type,s.text=t,x
class Session:      # 브라우저 하나 (저장소도 따로). 화면(Xvfb)과 드라이버를 하나씩 띄움
    def __init__(s,w,h):
        s.lock=asyncio.Lock(); s.cur=None; s.pages=0; n=next(k for k in range(80,400) if not os.path.exists(f'/tmp/.X{k}-lock') and not os.path.exists(f'/tmp/.X11-unix/X{k}')); s.port=free()
        s.x=subprocess.Popen(['Xvfb',f':{n}','-screen','0','2600x1700x24'],stdout=subprocess.DEVNULL,stderr=subprocess.DEVNULL); PROCS.append(s.x); time.sleep(.8)
        env=dict(os.environ,DISPLAY=f':{n}',LIBGL_ALWAYS_SOFTWARE='1',NO_AT_BRIDGE='1',WEBKIT_DISABLE_SANDBOX_THIS_IS_DANGEROUS='1'); s.d=subprocess.Popen(['WebKitWebDriver',f'--port={s.port}'],env=env,stdout=subprocess.DEVNULL,stderr=subprocess.DEVNULL); PROCS.append(s.d)
        for _ in range(50):
            try: OPEN.open(f'http://127.0.0.1:{s.port}/status',timeout=5).read(); break
            except OSError: time.sleep(.1)
        v=s.call('POST','/session',{'capabilities':{'alwaysMatch':{'webkitgtk:browserOptions':{'binary':BIN,'args':['--automation',f'--geometry={w}x{h+38}']}}}}); s.base='/session/'+v['sessionId']
        s.call('POST',s.base+'/timeouts',{'pageLoad':120000,'script':120000})
    def call(s,m,p,b=None):
        r=urllib.request.Request(f'http://127.0.0.1:{s.port}{p}',method=m,data=None if b is None else json.dumps(b).encode(),headers={'Content-Type':'application/json'})
        try: return json.loads(OPEN.open(r,timeout=180).read())['value']
        except urllib.error.HTTPError as e: raise RuntimeError('WebDriver '+e.read().decode()[:300]) from None
    def close(s):
        try: s.call('DELETE',s.base)
        except Exception: pass
        stop(s.d); stop(s.x)
class Mouse:
    def __init__(s,p): s.p,s.x,s.y=p,0,0
    def _mv(s,x,y): s.x,s.y=x,y; return {'type':'pointerMove','duration':0,'x':round(x),'y':round(y),'origin':'viewport'}
    async def _do(s,*a): await s.p._act([{'type':'pointer','id':'m','parameters':{'pointerType':'mouse'},'actions':list(a)}])
    async def move(s,x,y,steps=1):
        a,b=s.x,s.y; await s._do(*[s._mv(a+(x-a)*k/steps,b+(y-b)*k/steps) for k in range(1,steps+1)])
    B={'left':0,'middle':1,'right':2}
    async def down(s,button='left',**_): await s._do({'type':'pointerDown','button':s.B[button]})
    async def up(s,button='left',**_): await s._do({'type':'pointerUp','button':s.B[button]})
    async def click(s,x,y,button='left',delay=0,click_count=1,**_):
        n=s.B[button]; await s._do(s._mv(x,y),*[q for _ in range(click_count) for q in ({'type':'pointerDown','button':n},{'type':'pause','duration':int(delay)},{'type':'pointerUp','button':n})])
    async def dblclick(s,x,y,**k): await s.click(x,y,click_count=2,**k)
    async def wheel(s,dx,dy):      # 휠은 드라이버가 못 보내서 같은 신호를 쪽에서 만들어 보냄
        await s.p.evaluate("([x,y,a,b])=>{const e=document.elementFromPoint(x,y)||document.body;e.dispatchEvent(new WheelEvent('wheel',{deltaX:a,deltaY:b,deltaMode:0,clientX:x,clientY:y,bubbles:true,cancelable:true}))}",[s.x,s.y,dx,dy])
class Keyboard:
    def __init__(s,p): s.p=p
    async def _do(s,*a): await s.p._act([{'type':'key','id':'k','actions':list(a)}])
    async def down(s,k): await s._do({'type':'keyDown','value':key(k)})
    async def up(s,k): await s._do({'type':'keyUp','value':key(k)})
    async def press(s,k,delay=0):
        L=[key(q) for q in (k.split('+') if len(k)>1 else [k])]; await s._do(*[{'type':'keyDown','value':q} for q in L],{'type':'pause','duration':int(delay)},*[{'type':'keyUp','value':q} for q in L[::-1]])
    async def type(s,t,delay=0):
        for c in t: await s.press(c); await asyncio.sleep(delay/1000)
class Page:
    def __init__(s,ses,h,ctx,vp): s.s,s.h,s.context,s.vp,s.f=ses,h,ctx,vp,{}; s.mouse,s.keyboard=Mouse(s),Keyboard(s); s.shut=False
    async def _call(s,m,p,b=None):
        async with s.s.lock:
            def go():
                if s.s.cur!=s.h: s.s.call('POST',s.s.base+'/window',{'handle':s.h}); s.s.cur=s.h
                return s.s.call(m,s.s.base+p,b)
            return await asyncio.to_thread(go)
    async def _act(s,a): await s._call('POST','/actions',{'actions':a})
    def on(s,ev,f): s.f.setdefault(ev,[]).append(f)
    def _tell(s,L):
        for t,x in L or []:
            for f in s.f.get('pageerror' if t=='pageerror' else 'console',[]): f(x if t=='pageerror' else Msg(t,x))
    async def set_viewport_size(s,v):
        w,h=v['width'],v['height']; W,H=w,h+38; was=None
        for _ in range(6):
            await s._call('POST','/window/rect',{'width':max(1,W),'height':max(1,H)}); await asyncio.sleep(.25); a,b=await s._call('POST','/execute/sync',{'script':'return [innerWidth,innerHeight]','args':[]})
            if (a,b)==(w,h): return
            if (a,b)==was: break      # 이 브라우저 창은 이보다 작아지지 않음
            was=(a,b); W+=w-a; H+=h-b
        print('[webkit] 창 크기를 못 맞춤',(w,h),(a,b),flush=True)
    async def goto(s,u,**_):
        for k in range(3):
            try: await s._call('POST','/url',{'url':u}); break
            except RuntimeError as e:
                if k==2: raise
                await asyncio.sleep(1)
    async def reload(s,**_): await s._call('POST','/refresh',{})
    async def evaluate(s,js,arg=None):
        r=await s._call('POST','/execute/async',{'script':"""const cb=arguments[arguments.length-1],src=arguments[0],arg=arguments[1],l=()=>window.__l?__l.splice(0):[];
let v;(async()=>{try{v=(0,eval)('('+src+'\\n)')}catch(e){if(!(e instanceof SyntaxError))throw e;v=(0,eval)(src)}if(typeof v==='function')v=v(arg);return await v})().then(v=>{let q;try{q=v===undefined?null:JSON.parse(JSON.stringify(v))}catch(e){q=null}cb({v:q,l:l()})},e=>cb({e:String(e&&e.message||e),l:l()}))""",'args':[js,arg]})
        s._tell(r.get('l'))
        if 'e' in r: raise RuntimeError('evaluate: '+r['e'])
        return r['v']
    async def screenshot(s,path=None,clip=None,**_):
        b=base64.b64decode(await s._call('GET','/screenshot'))
        if clip:
            from PIL import Image
            o=io.BytesIO(); c=clip; Image.open(io.BytesIO(b)).crop((round(c['x']),round(c['y']),round(c['x']+c['width']),round(c['y']+c['height']))).save(o,'PNG'); b=o.getvalue()
        if path: open(path,'wb').write(b)
        return b
    async def add_init_script(s,js): INIT.append(js)
    async def query_selector(s,q): return True if await s.evaluate("q=>!!document.querySelector(q)",q) else None
    async def inner_text(s,q): return await s.evaluate("q=>document.querySelector(q).innerText",q)
    async def wait_for_selector(s,q,timeout=30000,**_):
        t=time.time()
        while not await s.query_selector(q):
            if time.time()-t>timeout/1000: raise RuntimeError('안 나타남: '+q)
            await asyncio.sleep(.2)
    async def click(s,q,**_):
        x,y=await s.evaluate("q=>{const r=document.querySelector(q).getBoundingClientRect();return [r.x+r.width/2,r.y+r.height/2]}",q); await s.mouse.click(x,y)
    async def wait_for_timeout(s,ms): await asyncio.sleep(ms/1000)
    async def bring_to_front(s): await s._call('GET','/url')
    @property
    def url(s): return s.s.call('GET',s.s.base+'/url')
    async def route(s,*a,**k): raise NotImplementedError('WebKit에서는 네트워크를 못 막음')
    unroute=route
    async def close(s,**_):
        if s.shut: return
        s.shut=True
        try: await s.evaluate('0')
        except Exception: pass
        s.s.pages-=1
        try: await s._call('DELETE','/window')
        except Exception: pass
        s.s.cur=None
class Context:
    def __init__(s,vp,**_): s.vp,s.s,s.pages=vp or {'width':1280,'height':720},None,[]
    async def new_page(s,viewport=None,**_):
        vp=viewport or s.vp
        if s.s is None:
            s.s=await asyncio.to_thread(Session,vp['width'],vp['height']); h=await asyncio.to_thread(s.s.call,'GET',s.s.base+'/window')
        else:
            async with s.s.lock: h=(await asyncio.to_thread(s.s.call,'POST',s.s.base+'/window/new',{'type':'window'}))['handle']
        s.s.pages+=1; p=Page(s.s,h,s,vp); s.pages.append(p); await p.set_viewport_size(vp); return p
    async def grant_permissions(s,*a,**k): pass
    async def new_cdp_session(s,*a): raise NotImplementedError('WebKit에는 개발자 도구 연결이 없음')
    async def close(s):
        if s.s: await asyncio.to_thread(s.s.close)
class Browser:
    def __init__(s): s.c=[]
    async def new_context(s,viewport=None,**k):
        if k: print('[webkit] 못 켜는 설정',k,flush=True)
        c=Context(viewport); s.c.append(c); return c
    async def new_page(s,viewport=None,**k): return await (await s.new_context(viewport,**k)).new_page()
    async def close(s):
        for c in s.c:
            for p in c.pages:
                try: await p.evaluate('0')
                except Exception: pass
            await c.close()
class _PW:
    def __init__(s): s.chromium=s.webkit=s
    async def launch(s,**_): return Browser()
    async def __aenter__(s): return s
    async def __aexit__(s,*a):
        for p in PROCS: stop(p)
def async_playwright(): return _PW()
