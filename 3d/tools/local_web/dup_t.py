"""새로고침을 되풀이하면 이득을 보는 것이 없는지: 반짝이, 보물상자, 주문, 다녀오셨어요. python3 dup_t.py <빌드> <포트>"""
# 전체 시험: 새로고침 이득
import sys; sys.path.insert(0,'/tmp/gd'); from run import *
T=[]
def ok(n,c,x=''): T.append(bool(c)); print('통과' if c else '실패',n,x,flush=True)
async def main():
    async with async_playwright() as p:
        b,pg=await boot(p,sys.argv[1],int(sys.argv[2]),w=640,h=360); Z=asyncio.sleep; do=lambda c:pg.evaluate("c=>ddDo(c)",c)
        async def calm():
            for _ in range(50):
                i=await info(pg)
                if i['intro']<0 and i['wins']==[]: return i
                for c in('skip','ok','closewin','close'): await do(c)
                await Z(.35)
            return i
        async def again():
            await pg.reload()
            for _ in range(120):
                if await pg.evaluate("typeof window.ddDo==='function'&&!document.getElementById('status')"): break
                await Z(.5)
            await Z(1.5); await do('start'); await Z(2); return await calm()
        await do('ok'); await do('stage:2'); await Z(2); await calm(); await pg.evaluate("for(let k=0;k<30;k++)ddDo('digc');0"); await Z(1)      # 산을 조금은 파야 상자도 이어짐
        a=await info(pg); await do('sparkle:take'); await Z(.6); i=await calm(); s0=i['spk']; n0=i['st']['sparkles']; ok('반짝이를 주우면 다음까지 3분 넘게',s0>170 and n0==a['st']['sparkles']+1,round(s0))
        L=[]
        for r in range(3): z=await again(); L.append(round(z['spk']))
        ok('새로고침 세 번: 다음 반짝이가 앞당겨지지 않음',L[-1]>s0-120 and all(x>85 for x in L),(round(s0),L))
        await do('sparkle'); await Z(.5); z=await again(); ok('떠 있을 때 새로고침하면 곧 다시 나옴',z['spk']<=11,z['spk'])
        i=await calm(); c0=i['chests']; await do('chest'); await Z(.3); i=await info(pg); m,q=i['money'],i['pearls']; z=await again(); ok('연 상자가 다시 나오지 않음',c0>0 and z['chests']==c0-1 and abs(z['money']-m)<=max(50,m*.02) and z['pearls']==q,(c0,z['chests'],m,z['money'],q,z['pearls']))
        await do('order'); await Z(.5); i=await calm(); o=i['st']['orders']; z=await again(); await do('order'); await Z(.5); y=await info(pg); ok('납품한 주문이 새로고침으로 되살아나지 않음',z['st']['orders']==o,(o,z['st']['orders'],y['st']['orders']))
        m=(await calm())['money']; 
        for r in range(3): z=await again()
        ok('새로고침 세 번: 자리 비운 돈이 붙지 않음',z['money']-m<=max(50,m*.01),(m,z['money']))
        print('결과',sum(T),'/',len(T),[l for l in pg.logs if 'SCRIPT ERROR' in l][:3]); await b.close()
asyncio.run(main())
