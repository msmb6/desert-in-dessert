"""처음 하는 사람의 첫 몇 분을 진짜 마우스로: 할 일 카드가 지금 할 수 있는 일을 말하는지, 빈 틀·빈 제목·몇 픽셀짜리 스크롤이 없는지. python3 first_t.py <빌드> <포트>"""
# 전체 시험: 처음 몇 분 (할 일·빈 틀·이어서 파기)
import sys,math,io; from run import *
from PIL import Image
T=[]
def ok(n,c,x=''): T.append(bool(c)); print('통과' if c else '실패',n,x,flush=True)
async def main():
    async with async_playwright() as p:
        port=int(sys.argv[2]); serve(sys.argv[1],port); b=await p.chromium.launch(args=['--mute-audio']); Z=asyncio.sleep
        async def page(q):
            pg=await b.new_page(viewport={'width':1280,'height':720}); await pg.goto(f'http://127.0.0.1:{port}/index.html?{q}'); await ready(pg); await Z(.6); return pg
        pg=await page('trial&reset'); do=lambda c:pg.evaluate("c=>ddDo(c)",c); I=lambda:info(pg)
        async def out(c): await do(c); return await pg.evaluate('ddOut')
        async def calm():
            for _ in range(60):
                i=await I()
                if i['intro']<0 and i['wins']==[]: return i
                for c in('skip','ok','closewin','close'): await do(c)
                await Z(.25)
        async def rub(sec,x=640,y=330,until_=None,speed=4):      # 누른 채로 문지르기
            await pg.evaluate(f'ddSpeed({speed})'); await pg.mouse.move(x,y); await pg.mouse.down(); t=time.time(); k=0
            while time.time()-t<sec:
                k+=.5; await pg.mouse.move(x+math.cos(k)*80,y+math.sin(k)*40); await Z(.08)
                if until_ and until_(await I()): break
            await pg.mouse.up(); await pg.evaluate('ddSpeed(1)')
        async def dark():      # 화면 아래 가운데(하단 바 자리)에 어두운 틀이 보이는지
            a=Image.open(io.BytesIO(await pg.screenshot())).convert('L').crop((610,655,670,682)); return min(a.tobytes())
        await do('start'); await Z(1); await calm(); await Z(.5); d=await dark(); ok('단추가 하나도 없는 동안 하단 바의 빈 틀이 안 보임',d>45,f'가장 어두운 곳 {d}')
        await rub(20,until_=lambda i:i['bin']>=300); await Z(.4); i=await I(); ok('1단계 → 통 붓기',i['guide'].startswith('모래 통을 눌러'),i['guide'])
        # 기계를 누른 채로 있으면 빨리 붓고, 다 부으면 그 누름 그대로 이어서 파기
        full=(await I())['bin']; await pg.mouse.click(100,590); i=await until(pg,lambda i:'기계' in i['wins'],3); await pg.mouse.move(640,330); await pg.mouse.down(); await Z(.5); a=await I(); i=await until(pg,lambda i:'기계' not in i['wins'],15); await Z(1.2); j=await I(); await pg.mouse.up()
        ok('다 부은 뒤 누르고 있던 손 그대로 파기로 이어짐',a['bin']<full and 0<j['bin']<a['bin'],(round(full),round(a['bin']),round(j['bin'])))
        i=await I(); g=i['guide']; d=await out('dockinfo'); ok('돈이 모자라면 모으라고 말함 (못 사는데 사라고 하지 않음)',i['money']<150 and g.startswith('모래 팔아 돈 모으기') and '/ 150' in g,g); ok("오른쪽 칸: '약 n초 후' 대신 통 몇 번",d and re.match(r'통 \d번 팔면 살 수 있어요|통을 팔면 살 수 있어요|곧 살 수 있어요',d[0][1]),d and d[0][:2])
        await rub(30,until_=lambda i:i['bin']>=i['cap']); await Z(.6); i=await I(); ok('통이 가득하면 부으라고 말함',i['guide'].startswith('통이 가득') or i['money']>=150,(i['guide'],round(i['money'])))      # 파다가 반짝이·보물을 주워 이미 150이 넘었으면 '사기'가 맞음
        # 다 부은 기계를 새로 눌러도 바로 닫히고 파짐
        await pg.mouse.click(100,590); await until(pg,lambda i:'기계' in i['wins'],3); await pg.mouse.move(640,330); i=await until(pg,lambda i:not i['mbusy'] or '기계' not in i['wins'],15,.05); still='기계' in i['wins']; await pg.mouse.down(); await Z(.15); a=await I(); await Z(1.0); j=await I(); await pg.mouse.up()
        ok('다 부은 기계를 누르면 바로 닫히고 파짐',still and '기계' not in a['wins'] and j['bin']>0,(still,a['wins'],round(j['bin'])))
        for _ in range(8):
            i=await I()
            if i['money']>=150: break
            await rub(30,until_=lambda i:i['bin']>=i['cap']*.95); await pg.mouse.click(100,590); await until(pg,lambda i:'기계' in i['wins'],3); await pg.evaluate('ddSpeed(4)'); await until(pg,lambda i:'기계' not in i['wins'],15); await pg.evaluate('ddSpeed(1)')
        await Z(.6); i=await I(); ok("살 수 있게 되면 '오른쪽에서 사기'",i['money']>=150 and i['guide'].startswith("오른쪽에서 '삽 날 갈기'"),i['guide'])
        await do('buy:shovel'); await Z(.6); await pg.keyboard.press('3'); await until(pg,lambda i:'창:merchant' in i['wins'],3); await Z(.6); s=[a['s'] for a in await out('uiaudit') if a['r'][0]<880]
        ok("상점에 살 업그레이드가 없으면 '업그레이드' 제목도 없음",'업그레이드' not in s or any(x.startswith('단골 거래') for x in s),[x for x in s if '업그' in x or '단골' in x]); await calm(); await pg.close()
        # 디버그: 부탁·스킬·용광로·알림 자리
        pg=await page('debug&stage=1'); await do('start'); await Z(1); await calm()
        r=await out('fmt:999994:999996:999999999:1234:12400:1234567'); ok('숫자 표기',[x[0] for x in r]==['999.99K','1.00M','1.00B','1.23K','12.40K','1.23M'] and [x[1] for x in r][3:]==['1,234','12,400','1,234,567'],r)
        await do('stage:1'); await Z(1.5); await calm()
        # 부탁을 끝냈을 때 카드의 '다음 부탁'이 할 일 카드와 같은 말인지 (179)
        await do('questto:s1_shovel_lv'); await do('lv:shovel:2'); await until(pg,lambda i:'삽 날 갈기를' not in i['guide'],4); await Z(.6); g=(await out('guideinfo'))['text']; n=[x[2] for x in await out('notes') if '다음 부탁' in x[2]]
        ok("'다음 부탁'이 할 일 카드와 같은 말",n and g.split('\n')[0].split('  (')[0] in n[-1],(g[:30],n[-1:] and n[-1][-40:]))
        await do('questto:s1_gift'); await Z(.8); i=await I(); has=any(x[0]=='kiln' for x in i['pads'])
        if not has:
            await do('tree'); await Z(.7); s=[a['s'] for a in await out('uiaudit')]; ok("용광로 전에는 가공 스킬이 '용광로를 지으면'",s.count('용광로를 지으면')==3,s.count('용광로를 지으면')); await do('tree'); await Z(.4)
            await do('goods:bp_kiln'); await Z(.6); i=await I(); ok('용광로도 포대 몇 개가 필요한지 보임',"'용광로' 짓기" in i['guide'],i['guide'])
            await do('build:kiln'); await Z(.8); await calm()
        await do('win:kiln'); await Z(1); r=await out('scrolls'); ok('용광로 창에 스크롤 막대가 없음',not r,r); await calm()
        await do('win:merchant'); await Z(.8); w=[]
        for _ in range(6):
            t=[a for a in await out('uiaudit') if a['s'].startswith('대화하기')]; await pg.mouse.click(t[0]['r'][0]+t[0]['r'][2]/2,t[0]['r'][1]+t[0]['r'][3]/2); await Z(.5); w+=[x for x in await out('scrolls') if x[3]<30]
        ok('레일라 말이 길어도 오른쪽 칸에 몇 픽셀짜리 스크롤이 안 생김',not w,w[:2]); await calm()
        await do('goods:bp_priest'); await do('build:priest'); await Z(.6); await calm(); await do('bake:flower'); await pg.evaluate('ddSpeed(8)'); i=await until(pg,lambda i:sum(i['crafts'].values())>0,20); await pg.evaluate('ddSpeed(1)'); await calm(); await Z(1)
        g=await out('guideinfo'); ok('선물을 구우면 주러 가라고 알려 줌',any('구운 선물 주러 가기' in x[0] for x in g['go']) or g['target'] in('build','skill','dessert','merchant','kiln'),(g['text'][:30],[x[0] for x in g['go']]))
        await pg.keyboard.press('q'); await until(pg,lambda i:'디저트' in str(i['wins']),4); await Z(.8); s=[a['s'] for a in await out('uiaudit')]; ok('디저트의 선물하기에 개수가 보임',any(re.match(r'선물하기  \(\d+개 있음\)',x) for x in s),[x for x in s if '선물하기' in x]); await pg.keyboard.press('q'); await Z(1); await calm()
        # 위쪽 알림이 왼쪽 창을 덮지 않음
        for k in('workbench','sacks','kiln'):
            await do('win:'+k); await Z(.6); await do("note:알림:업적 달성!  작은 사구:모래 200,000 모으기   ·   진주 3, 복장 '고양이 모래색 스카프' 해금"); await Z(1.2); s=await out('uiaudit'); t=[a for a in s if a['s'].startswith('업적 달성!')]; _=0
            ok(f'업적 알림이 {k} 창을 덮지 않음',t and t[0]['r'][0]>=436,t and round(t[0]['r'][0])); await calm(); await Z(4.5)
        # 저절로 뜬 작은 기계의 단추가 왼쪽 안내 카드를 덮지 않는지 (180)
        await do('sp:9'); await do('build:research'); await do('skill:compress'); await do('skill:auto_pour'); await Z(.5); await calm(); await do('questto:s1_skill'); hit=[]
        for _ in range(4):
            await do('tip'); await do('fillbin'); await Z(1.3); a=await out('uiaudit'); f=lambda t:[x['r'] for x in a if x['s']==t]; m=f('돈으로')+f('포대로'); c=[x['r'] for x in a if x['t']=='Button' and x['r'][0]<60 and x['r'][2]>250]
            if m and c: hit.append(any(q[0]<k[0]+k[2] and k[0]<q[0]+q[2] and q[1]<k[1]+k[3] and k[1]<q[1]+q[3] for q in m for k in c)); 
            await Z(1)
        ok('작은 기계의 단추가 안내 카드의 단추를 덮지 않음',hit and not any(hit),hit)
        print('결과',sum(T),'/',len(T),errs()[:3]); await b.close()
import re
asyncio.run(main())
