"""불러오기 실패 안내·좁은 창 안내. python3 shell_test.py <빌드> <포트>"""
# 전체 시험: 불러오기 화면
import sys; sys.path.insert(0,'/tmp/gd'); from run import *
KNOWN+=['Failed to load resource','Failed to fetch','WebGL2']      # 일부러 망가뜨린 것
ok=[]
def chk(n,c,x=''): ok.append(bool(c)); print('통과' if c else '실패',n,x,flush=True)
async def main():
    async with async_playwright() as p:
        serve(sys.argv[1],int(sys.argv[2])); u=f'http://127.0.0.1:{sys.argv[2]}/index.html?debug'; b=await p.chromium.launch(args=['--mute-audio'])
        pg=await b.new_page(viewport={'width':900,'height':600}); await pg.route('**/index.pck*',lambda r:r.abort()); await pg.goto(u)
        await pg.wait_for_selector('#status-notice button',timeout=30000); t=await pg.inner_text('#status-notice'); chk('파일을 못 받음','다시 시도' in t and '인터넷' in t,t.replace('\n',' / ')); await pg.screenshot(path='/tmp/gd/t_f1.png')
        await pg.unroute('**/index.pck*'); await pg.click('#status-notice button'); await asyncio.sleep(3); chk('다시 시도하면 다시 불러옴',not await pg.query_selector('#status-notice button')); await pg.close()
        pg=await b.new_page(viewport={'width':900,'height':600}); await pg.add_init_script("const o=HTMLCanvasElement.prototype.getContext;HTMLCanvasElement.prototype.getContext=function(t,...a){return t==='webgl2'?null:o.call(this,t,...a)};delete window.WebGL2RenderingContext"); await pg.goto(u)
        try: await pg.wait_for_selector('#status-notice button',timeout=30000); t=await pg.inner_text('#status-notice')
        except Exception as e: t='안 나옴'
        chk('WebGL2 없음','WebGL2' in t and '하드웨어 가속' in t,t.replace('\n',' / ')); await pg.close()
        pg=await b.new_page(viewport={'width':500,'height':800}); await pg.goto(u); await pg.wait_for_selector('#dd-narrow',timeout=60000); await asyncio.sleep(1); await pg.screenshot(path='/tmp/gd/t_f2.png'); chk('좁은 창 안내',True); await asyncio.sleep(9); chk('좁은 창 안내가 사라짐',not await pg.query_selector('#dd-narrow')); await pg.close()
        print('결과',sum(ok),'/',len(ok)); await b.close()
asyncio.run(main())
