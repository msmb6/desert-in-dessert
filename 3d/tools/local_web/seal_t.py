"""부탁이 남은 채 제단에 먼저 닿고 새로고침해도, 부탁을 건너뛰어 다음 산으로 넘어가지 않는지. python3 seal_t.py <빌드> <포트>"""
# 전체 시험: 잠든 제단
import sys; from run import *
T=[]
def ok(n,c,x=''): T.append(bool(c)); print('통과' if c else '실패',n,x,flush=True)
async def main():
    async with async_playwright() as p:
        serve(sys.argv[1],int(sys.argv[2])); b=await p.chromium.launch(args=['--mute-audio']); pg=await b.new_page(viewport={'width':320,'height':180}); logs=[]; pg.on('console',lambda m:logs.append(m.text[:200]) if 'ERROR' in m.text else None); U=f'http://127.0.0.1:{sys.argv[2]}/index.html?trial'; Z=asyncio.sleep; do=lambda c:pg.evaluate("c=>ddDo(c)",c); I=lambda:info(pg)
        await pg.goto(U+'&reset'); await ready(pg); await Z(1.5); await do('start'); await Z(1)
        for _ in range(6): await do('skip'); await do('ok'); await Z(.4)
        await pg.evaluate('ddSpeed(8);0'); left=99
        for k in range(600):      # 가운데만 삽으로 파 내려감 (통이 차면 붓기)
            for _ in range(6): await do('digc')
            await Z(.12)
            if k%5==0:
                i=await I(); left=i['altar_left']
                if left<=0 or i['stage']!=1: break
                if i['bin']>=i['cap']*.9: await do('pour')
                if '팝업' in i['wins']: await do('ok')
        await pg.evaluate('ddSpeed(1);0'); await Z(2); i=await I(); g=i['guide']; ok('부탁이 남은 채 제단에 닿음',left<=0 and i['stage']==1 and i['poptitle']!='제단이 깨어났다!',(left,i['stage'],g[:30],i['wins']))
        await pg.evaluate('ddOnHide()'); await Z(2.5); await pg.goto(U); await ready(pg); await Z(1.5); await do('start')
        for _ in range(6): await do('skip'); await Z(1); i=await I()
        ok('새로고침해도 제단이 잠들어 있음',i['stage']==1 and i['poptitle']!='제단이 깨어났다!' and i['altar_left']<=0,(i['stage'],i['poptitle'],i['altar_left'],i['guide'][:30]))
        print('결과',sum(T),'/',len(T),logs[:3]); await b.close()
asyncio.run(main())
