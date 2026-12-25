"""용광로 → 선물 → 하트 → 이벤트를 진짜 클릭으로 (hook은 준비에만). python3 gift.py <빌드 폴더> <포트>"""
# 전체 시험: 선물·이벤트 클릭
import sys; sys.path.insert(0,'/tmp/gd'); from run import *
from PIL import Image
sh=[]
async def main():
    async with async_playwright() as p:
        b,pg=await boot(p,sys.argv[1],int(sys.argv[2]),w=1280,h=720)
        do=lambda c:pg.evaluate(f"ddDo('{c}')")
        async def sn(n): sh.append(n); await pg.screenshot(path=f'/tmp/gd/g_{n}.png')
        async def cl(x,y,t=.6): await pg.mouse.click(x,y); await asyncio.sleep(t)
        async def st(tag):
            i=await info(pg); print(tag,'포대',i['sacks'],'선물',{k:i['crafts'].get(k) for k in('flower','perfume','amulet')},'굽는중',[x for x in i['pads'] if x[0]=='kiln'],'호감',[round(x) for x in i['aff']],'준 선물',i['gifts'],'본 이야기',len(i['evs']),'새',i['newev'],'진주?',''); return i
        await do('ok'); await do('allgoods')
        for t in('research','priest','kiln','lion'): await do('build:'+t)
        await asyncio.sleep(1); await do('skip'); await asyncio.sleep(1); await do('skip'); await asyncio.sleep(4)
        s0=await st('시작')
        await cl(640,575,1.2)                      # 용광로 건물을 직접 클릭
        await sn('kiln')
        await cl(355,264); await cl(355,333); await cl(355,402,.4)
        await st('주문 3개'); await sn('baking')
        await pg.keyboard.press('Space'); await asyncio.sleep(1); await sn('bellows')
        await pg.evaluate('ddSpeed(5)')
        for _ in range(60):
            i=await info(pg)
            if [x for x in i['pads'] if x[0]=='kiln'][0][1]==0: break
            await asyncio.sleep(1.5)
        await pg.evaluate('ddSpeed(1)'); await st('다 구움'); await sn('done')
        await cl(390,118,.8)                        # 닫기
        await cl(885,672,2.5); await sn('dessert')  # 하단 바 '디저트'
        await cl(230,265,.8); await sn('giftlist')     # 선물하기
        await cl(362,410,1.2); await st('부적 줌'); await sn('gave')
        await cl(362,316,1.2); await st('꽃 줌')
        await cl(230,265,.6)
        await cl(230,322,1.2); await sn('events')         # 이벤트
        await cl(140,375,2.0); await sn('ev_open')
        for _ in range(16):
            await cl(640,300,.45)
        await asyncio.sleep(1.2); s1=await st('이벤트 뒤'); await sn('ev_back')
        t=[('선물 2개 준 기록',s1['gifts']-s0['gifts']==2),('호감 오름',s1['aff'][0]+s1['aff'][1]*100>s0['aff'][0]+s0['aff'][1]*100),('이벤트 하나 봄',len(s1['evs'])==len(s0['evs'])+1),('굽기에 포대를 씀',s1['sacks']<s0['sacks'])]
        for n,c in t: print('통과' if c else '실패',n)
        print('결과',sum(c for _,c in t),'/',len(t))
        print([l for l in pg.logs if 'GPU' not in l and 'theme' not in l and 'card.png' not in l][-3:]); await b.close()
asyncio.run(main())
o=Image.new('RGB',(3*640,((len(sh)+2)//3)*360))
for k,n in enumerate(sh): o.paste(Image.open(f'/tmp/gd/g_{n}.png').resize((638,358)),(k%3*640,k//3*360))
o.save('/tmp/gd/o.png')
