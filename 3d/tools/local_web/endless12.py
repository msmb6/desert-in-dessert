"""엔딩 → 무한 모드 산 14개를 넘기며 사진 12장, 그 뒤에도 안 멈추는지 (산은 디버그로 바로 끝냄). python3 endless12.py <빌드> <포트>"""
import sys; sys.path.insert(0,'/tmp/gd'); from run import *
async def main():
    async with async_playwright() as p:
        b,pg=await boot(p,sys.argv[1],int(sys.argv[2]),w=320,h=180); do=lambda c:pg.evaluate("c=>ddDo(c)",c); Z=asyncio.sleep; key=lambda i:(i['loop'],i['stage'])
        await do('ok'); await do('stage:4'); await Z(3); await pg.evaluate('ddSpeed(4)')
        for _ in range(3): await do('skip'); await do('ok'); await Z(.4)
        seen=[]; fail=''
        for n in range(15):
            i=await info(pg); k0=key(i)
            await do('pyrwin' if i['pyr'] else 'photo1:1')
            for t in range(120):
                i=await info(pg)
                if key(i)!=k0 and not i['blocked']: break
                await do('skip'); await Z(.15); await do('first'); await do('next'); await Z(.35)
            else: fail=f'{k0}에서 멈춤 {i["wins"]} {i["poptitle"]}'; break
            for _ in range(3): await do('skip'); await do('first'); await Z(.3)
            i=await info(pg); seen.append((*key(i),i['photos'])); print(seen[-1],end=' ',flush=True)
        print(); print('실패 '+fail if fail else '통과 안 멈춤'); print('통과' if seen and seen[-1][2]==12 else '실패','사진',seen[-1][2] if seen else 0)
        bad=[l for l in pg.logs if 'SCRIPT ERROR' in l or l.startswith('PE')]; print('통과' if not bad else '실패','오류',bad[:3]); print('결과',len(seen)); await b.close()
asyncio.run(main())
