"""고양이 말이 할 일 카드(왼쪽)와 상점(오른쪽) 뒤로 들어가 잘리지 않는지. python3 say_t.py <빌드> <포트>"""
# 전체 시험: 고양이 말
import sys; from run import *
T=[]
def ok(n,c,x=''): T.append(bool(c)); print('통과' if c else '실패',n,x,flush=True)
async def main():
    async with async_playwright() as p:
        b,pg=await boot(p,sys.argv[1],int(sys.argv[2]),w=1280,h=720); do=lambda c:pg.evaluate("c=>ddDo(c)",c); Z=asyncio.sleep; I=lambda:info(pg)
        for c in ('ok','stage:3'): await do(c); await Z(2)
        for _ in range(5): await do('skip'); await Z(.4)
        await do('close'); await do('goods:vacuum'); await Z(4)
        for _ in range(4): await do('closewin'); await Z(.3)
        shots=[]
        for n,yaw in (('앞',0),('왼쪽',35),('오른쪽',-35),('옆',70),('반대 옆',-70),('뒤',180)):
            seen=[]
            for tx in (-14,-7,0,7,14):
                await do(f'cam:{tx}:0:30:{yaw}'); await Z(.7); await do('say:0:피라미드 돌은 청소기로 안 된다냥! 드릴(C)로 깨라냥!'); await Z(.6); i=await I()
                for t,u in i['say']:
                    if len(u)==6 and u[2]>0 and u[3]<560: seen.append((tx,[round(v) for v in u]))
            bad=[s for s in seen if s[1][5]-s[1][4]>=s[1][1]-s[1][0] and not (s[1][0]>=s[1][4]-1 and s[1][1]<=s[1][5]+1)]
            f=dd_out(f'say_{n}.png'); await pg.screenshot(path=f); ok(f'{n}에서 볼 때 말 {len(seen)}번 모두 안 가림',seen and not bad,bad[:2] or seen[:2])
        print('결과',sum(T),'/',len(T),[l for l in pg.logs if 'ERROR' in l][:3]); await b.close()
asyncio.run(main())
