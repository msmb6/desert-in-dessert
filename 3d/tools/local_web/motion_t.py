"""운영체제에서 '동작 줄이기'를 켠 사람은 처음부터 화면 흔들림이 꺼져 있고, 직접 켜면 새로고침해도 켜진 채인지. python3 motion_t.py <빌드> <포트>"""
# 전체 시험: 동작 줄이기
import sys; from run import *
T=[]
def ok(n,c,x=''): T.append(bool(c)); print('통과' if c else '실패',n,x,flush=True)
async def main():
    async with async_playwright() as p:
        serve(sys.argv[1],int(sys.argv[2])); b=await p.chromium.launch(args=['--mute-audio']); U=f'http://127.0.0.1:{sys.argv[2]}/index.html?debug'
        async def new(how):
            c=await b.new_context(viewport={'width':1280,'height':720},reduced_motion=how); pg=await c.new_page(); await pg.goto(U); await ready(pg); await asyncio.sleep(2); return c,pg
        c,pg=await new('no-preference'); i=await info(pg); ok('보통은 흔들림 켜짐',i['set']['shake']==True,i['set']['shake']); await c.close()
        c,pg=await new('reduce'); i=await info(pg); ok('동작 줄이기면 처음부터 꺼짐',i['set']['shake']==False,i['set']['shake'])
        # 환경설정에서 직접 켬 → 그 뒤로는 고른 값이 먼저
        await pg.mouse.click(640,480); await asyncio.sleep(1.5); await pg.screenshot(path=dd_out('motion.png')); await pg.mouse.click(596,327); i=await until(pg,lambda i:i['set']['shake']==True,3); ok('환경설정에서 켜면 켜짐',i['set']['shake']==True,i['set']['shake'])
        await asyncio.sleep(2.5); await pg.reload(); await ready(pg); await asyncio.sleep(2); i=await info(pg); ok('새로고침해도 고른 값',i['set']['shake']==True,i['set']['shake']); await c.close()
        print('결과',sum(T),'/',len(T)); await b.close()
asyncio.run(main())
