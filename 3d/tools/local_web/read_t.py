"""알림이 읽을 시간만큼 보이는지 (1초에 12글자 + 0.6초). 줄 서 있을 때, 창에 가렸을 때도. python3 read_t.py <빌드> <포트>"""
# 전체 시험: 알림 읽을 시간
import sys; from run import *
T=[]
def ok(n,c,x=''): T.append(bool(c)); print('통과' if c else '실패',n,x,flush=True)
B=['자리 비운 동안 고양이들이 일했어요  돈 +1.25M',"건설에서 '연구 책상'을 지으면 열려요",'보물상자 등장!  근처를 넓게 빨아들여요 파 보세요','모래산 25% 치움!']
async def main():
    async with async_playwright() as p:
        b,pg=await boot(p,sys.argv[1],int(sys.argv[2]),w=640,h=360); Z=asyncio.sleep; do=lambda c:pg.evaluate("c=>ddDo(c)",c)
        async def calm():
            for _ in range(40):
                i=await info(pg)
                if i['intro']<0 and i['wins']==[]: return
                for c in('skip','ok','close'): await do(c)
                await Z(.4)
        async def notes(): await do('notes'); return await pg.evaluate('ddOut')
        async def quiet():
            for _ in range(60):
                n=await notes(); await Z(1.2)
                if [r[3] for r in await notes()]==[r[3] for r in n]: return len(n)
        async def show(L,n0): 
            for q in L: await do(q)
            for _ in range(80):
                N=(await notes())[n0:]; await Z(1)
                if len(N)>=len(L) and [r[3] for r in N]==[r[3] for r in (await notes())[n0:]]: break
            return [r for r in N if any(r[2].replace(' ','')==''.join(q.split(':')[2:]).replace(' ','') for q in L)]
        await do('ok'); await calm(); n0=await quiet()
        S=lambda N:[(r[2][:14],round(r[3],1),round(r[4],1)) for r in N]
        N=await show(['note:띠:'+B[0]],n0); ok('띠 하나',N and all(r[3]>=r[4]-.25 for r in N),S(N)); n0=await quiet()
        N=await show(['note:띠:'+x for x in B],n0); ok('띠 네 개가 줄 섬',len(N)==4 and all(r[3]>=r[4]-.25 for r in N),S(N)); n0=await quiet()
        N=await show(['note:카드:새 도구\u2009 청소기!:Z = 청소기 (넓게, 돈이 잘 벌림) · X = 삽 (좁고 깊게)'],n0); ok('그림 카드',N and all(r[3]>=r[4]-.25 for r in N),S(N)); n0=await quiet()
        N=await show(['note:알림:부지런한 모래 상인:포대를 모두 합쳐 1,000개 팔았어요. 업적 창에서 보상을 받으세요'],n0); ok('업적 알림',N and all(r[3]>=r[4]-.25 for r in N),S(N)); n0=await quiet()
        # 창에 가린 동안은 세지 않음
        await do('note:알림:부지런한 모래 상인:포대를 모두 합쳐 500개 팔았어요'); await do('note:띠:'+B[2]); await Z(.7); await do('ach'); await Z(4); await do('ach'); await calm(); await Z(6); N=(await notes())[n0:]; ok('업적 창에 4초 가렸다가 나와도 읽을 시간이 남음',len(N)>=2 and all(r[3]>=r[4]-.25 for r in N),S(N))
        # 도움말(가운데 창)을 보는 동안은 창 위에 뜨지 않고, 닫으면 남은 시간만큼 마저 보임 (자동 작업 213)
        n0=await quiet(); await do('note:카드:부탁 완료!:다음 부탁은 가운데 벽돌을 드릴(C)로 40개 부수기'); await Z(.6); await do('help'); await Z(1); W=await pg.evaluate("ddDo('uiaudit'),typeof ddOut==='string'?ddOut:JSON.stringify(ddOut)"); await Z(3); await do('ok'); await Z(5); N=(await notes())[n0:]; ok('도움말 위에 카드가 안 뜸','목표: 산 한가운데' in W and '다음 부탁은 가운데 벽돌을' not in W and N and all(r[3]>=r[4]-.25 for r in N),S(N))
        print('결과',sum(T),'/',len(T),[l for l in pg.logs if 'SCRIPT ERROR' in l][:3]); await b.close()
asyncio.run(main())
