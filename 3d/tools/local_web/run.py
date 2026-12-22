import asyncio,sys,json,http.server,threading,functools
from playwright.async_api import async_playwright
def serve(d,port):
    class H(http.server.SimpleHTTPRequestHandler):
        def log_message(self,*a): pass
    s=http.server.ThreadingHTTPServer(('127.0.0.1',port),functools.partial(H,directory=d)); threading.Thread(target=s.serve_forever,daemon=True).start(); return s
async def boot(p,d,port,q='?debug',w=640,h=360):
    serve(d,port); b=await p.chromium.launch(args=['--autoplay-policy=no-user-gesture-required','--mute-audio']); pg=await b.new_page(viewport={'width':w,'height':h})
    pg.logs=[]; pg.on('console',lambda m:pg.logs.append(m.text[:300])); pg.on('pageerror',lambda e:pg.logs.append('PE '+str(e)[:300]))
    await pg.goto(f'http://127.0.0.1:{port}/index.html{q}'); 
    for _ in range(120):
        if await pg.evaluate("typeof window.ddDo==='function'"): break
        await asyncio.sleep(0.5)
    await asyncio.sleep(2); await pg.evaluate("ddDo('start')"); await asyncio.sleep(2); await pg.evaluate("ddDo('skip')"); await asyncio.sleep(1); return b,pg
async def info(pg): await pg.evaluate("ddInfo()"); await asyncio.sleep(0.2); return json.loads(await pg.evaluate("ddOut"))
