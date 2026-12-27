"""3장: 가운데를 벽돌이 막으면 할 일 카드에 '벽돌은 드릴(C)로'가 뜨고, 드릴을 들면 사라지는지. python3 brick_t.py <빌드> <포트>"""
# 전체 시험: 벽돌 안내
import sys; from run import *
T=[]
def ok(n,c,x=''): T.append(bool(c)); print('통과' if c else '실패',n,x,flush=True)
async def main():
    async with async_playwright() as p:
        b,pg=await boot(p,sys.argv[1],int(sys.argv[2]),w=640,h=360); do=lambda c:pg.evaluate("c=>ddDo(c)",c); Z=asyncio.sleep; I=lambda:info(pg)
        for c in ('ok','stage:3'): await do(c); await Z(2)
        for _ in range(5): await do('skip'); await Z(.4)
        await do('close'); await do('goods:vacuum'); await do('goods:drill'); await do('questto:끝'); await do('lv:radius:9'); await do('lv:speed:8'); await do('lv:bin:9'); await Z(1)
        for _ in range(4): await do('ok'); await do('closewin'); await Z(.3)
        await pg.keyboard.press('z'); i=await until(pg,lambda i:'제단까지' in i['guide'],6); ok('모래일 때는 다음 산 예고',i['guide'].startswith('가운데를 파서') and '드릴(C)' not in i['guide'],i['guide'])
        for k in range(80):      # 가운데를 파 내려가 벽돌이 드러날 때까지
            for _ in range(10): await do('digc')
            await Z(.1); i=await I()
            if '드릴(C)' in i['guide']: break
            if i['bin']>=i['cap']*.9: await do('machine'); await Z(.2); await do('closewin')
        ok('벽돌이 드러나면 드릴 안내','벽돌은 드릴(C)로' in i['guide'],(k,i['guide'],i['tool']))
        await pg.keyboard.press('c'); i=await until(pg,lambda i:'드릴(C)' not in i['guide'],3); ok('드릴을 들면 사라짐','드릴(C)' not in i['guide'] and i['tool']=='drill',i['guide'])
        await pg.keyboard.press('x'); i=await until(pg,lambda i:'드릴(C)' in i['guide'],3); ok('다른 도구로 바꾸면 다시','드릴(C)' in i['guide'],(i['tool'],i['guide']))
        print('결과',sum(T),'/',len(T),[l for l in pg.logs if 'ERROR' in l][:3]); await b.close()
asyncio.run(main())
