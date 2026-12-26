"""시계가 앞서 있던 때 '나갈 때 적어 둔 저장'이 시계를 바로잡은 뒤 옛 진행을 되살리지 않는지. python3 clock_t.py <빌드> <포트>"""
# 전체 시험: 시계 바뀜
import sys; sys.path.insert(0,'/tmp/gd'); from run import *
ok=[]
def chk(n,c,x=''): ok.append(bool(c)); print('통과' if c else '실패',n,x,flush=True)
async def main():
    async with async_playwright() as p:
        b,pg=await boot(p,sys.argv[1],int(sys.argv[2]),w=480,h=270); Z=asyncio.sleep; I=lambda:info(pg); K='desert-in-dessert-last'
        async def again():
            pg.logs.clear(); await pg.goto(f'http://127.0.0.1:{sys.argv[2]}/index.html?debug')
            for _ in range(120):
                if await pg.evaluate("typeof window.ddDo==='function'&&!document.getElementById('status')"): break
                await Z(.5)
            return await I()
        await pg.evaluate("ddDo('ok');ddDo('buy:bin')"); await Z(1)
        # 시계가 하루 앞선 채로 적어 둔 것처럼
        await pg.evaluate("ddOnHide();ddKeep();0"); await pg.evaluate(f"(()=>{{const d=JSON.parse(localStorage.getItem('{K}'));d.t+=86400000;localStorage.setItem('{K}',JSON.stringify(d))}})()"); old=(await I())['lv']['bin']
        await pg.evaluate("ddDo('buy:bin');ddDo('buy:bin')"); await Z(1); new=(await I())['lv']['bin']; await pg.evaluate("ddSync()")
        for _ in range(60):
            if not await pg.evaluate(f"!!localStorage.getItem('{K}')"): break
            await Z(.5)
        left=await pg.evaluate(f"!!localStorage.getItem('{K}')"); chk('저장소에 옮겨지면 앞선 시각의 것도 지워짐',not left)
        # 컴퓨터가 꺼지듯 나감 (pagehide 저장 없이)
        await pg.evaluate("window.ddOnHide=()=>{};window.ddKeep=()=>{};window.ddSync=()=>{};0"); z=await again(); chk('꺼진 뒤 다시 켜도 새 진행',z['lv']['bin']==new,(old,new,z['lv']['bin'],[l for l in pg.logs if '[save]' in l]))
        print('결과',sum(ok),'/',len(ok)); await b.close()
asyncio.run(main())
