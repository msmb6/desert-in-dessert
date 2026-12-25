"""모든 창의 글씨 크기·대비·잘림·누르는 자리 크기를 잼 (1280x720 기준). python3 uiaudit.py <빌드> <포트> [상세] [창 이름 …]
글씨 14px 미만, 대비 4.5(18px 이상은 3) 미만, 잘린 글, 24px보다 작은 단추를 창마다 적음"""
import sys; sys.path.insert(0,'/tmp/gd'); from run import *
from PIL import Image
import io
def lum(c):
    f=lambda v:(v/12.92 if v<=.03928 else ((v+.055)/1.055)**2.4); return .2126*f(c[0]/255)+.7152*f(c[1]/255)+.0722*f(c[2]/255)
def ratio(a,b): a,b=lum(a),lum(b); return (max(a,b)+.05)/(min(a,b)+.05)
def contrast(im,r):
    """글 자리의 픽셀에서 가장 많은 색 = 바탕, 바탕과 가장 다른 쪽 5% = 글씨"""
    x,y,w,h=[int(v) for v in r]; box=im.crop((max(0,x),max(0,y),min(im.width,x+w),min(im.height,y+h)))
    if box.width<3 or box.height<3: return None
    from collections import Counter
    px=list(box.getdata()); q=Counter((p[0]//12,p[1]//12,p[2]//12) for p in px); bg=q.most_common(1)[0][0]; bgp=[p for p in px if (p[0]//12,p[1]//12,p[2]//12)==bg]; bg=tuple(sum(c[i] for c in bgp)/len(bgp) for i in range(3))
    rs=sorted((ratio(p,bg) for p in px),reverse=True); return rs[max(0,len(rs)//60)]
S=[]   # (이름, 명령들)
E1=[('처음 화면',[]),('도움말',['help']),('포대 창',['win:sacks']),('작업대',['win:workbench']),('건설',['win:build']),('메뉴',['pause']),('설정',['pause','set'])]
E2=[('늦은 화면',[]),('상점',['win:merchant']),('용광로',['win:kiln']),('작업대',['win:workbench']),('포대 창',['win:sacks']),('건설',['win:build']),('스킬트리',['build:research','tree']),('업적',['ach']),('도감',['ach','achtab:dex']),('옷장',['ach','achtab:wardrobe']),('통계',['ach','achtab:stats']),('네페르',['talk:nefer']),('네페르+이벤트',['talk:nefer','devents']),('네페르+선물',['talk:nefer','dgifts']),('세크메트',['talk:sekhmet']),('갤러리',['gal0']),('다녀오셨어요',['welcome']),('회차',['loopcard:gold']),('메뉴',['pause'])]
async def main():
    async with async_playwright() as p:
        serve(sys.argv[1],int(sys.argv[2]),fast=False); PICK=sys.argv[4:]; b=await p.chromium.launch(args=['--mute-audio']); pg=await b.new_page(viewport={'width':1280,'height':720}); do=lambda c:pg.evaluate("c=>ddDo(c)",c); Z=asyncio.sleep; tot={}
        async def audit(name):
            await pg.evaluate("ddDo('uiaudit')"); A=json.loads(json.dumps(await pg.evaluate("ddOut"))); im=Image.open(io.BytesIO(await pg.screenshot())).convert('RGB'); im.save(f'/tmp/ui_{name}.png'); seen=set(); out=[]
            for a in A:
                x,y,w,h=a['r']
                if a['clip'] or x+w<0 or y+h<0 or x>1280 or y>720 or a['c'][3]<.35: continue
                key=(a['s'],a['p'][-30:])
                if key in seen: continue
                seen.add(key); why=[]
                if a['s'].strip() and a['s'].strip() not in '×✕▲▼◀▶':
                    if a['fs']<14: why.append(f"작은 글씨 {a['fs']:.0f}")
                    if a['cut']: why.append('잘림')
                    if not a['off']:
                        c=contrast(im,a['r']); lim=3 if a['fs']>=18 else 4.5
                        if c and c<lim: why.append(f"대비 {c:.1f}")
                if a['hit'] and min(w,h)<24: why.append(f"작은 단추 {w:.0f}x{h:.0f}")
                if x<-1 or y<-1 or x+w>1281 or y+h>721: why.append('화면 밖')
                if why: out.append((why,a['s'][:34].replace('\n','/'),a['p'][-34:],[round(v) for v in a['r']]))
            tot[name]=len(out); print(f'== {name}: 글·단추 {len(seen)}개, 걸린 것 {len(out)}'); 
            for o in out: print('   ',', '.join(o[0]),'|',o[1],'|',o[2] if len(sys.argv)>3 and sys.argv[3] else '',o[3])
        async def up(q):
            await pg.goto(f'http://127.0.0.1:{sys.argv[2]}/index.html?{q}')
            for _ in range(120):
                if await pg.evaluate("typeof window.ddDo==='function'&&!document.getElementById('status')"): break
                await Z(.5)
            await Z(2)
        async def clean():
            for c in('close','closewin','ok','skip'): await do(c)
            for _ in range(5):
                await Z(.5); i=await info(pg)
                if i['wins']==[]: return
                await pg.keyboard.press('Escape')
        await up('trial&reset'); await audit('첫화면'); await do('start'); await Z(3); await do('skip'); await Z(2); await do('ok'); await Z(3)
        for n,cs in E1:
            if PICK and '초반_'+n not in PICK: continue
            for c in cs: await do(c); await Z(.9)
            await audit('초반_'+n); await clean()
        await up('debug'); await do('start'); await Z(2); await do('skip'); await Z(1); await do('ok'); await do('stage:3'); await Z(3); await do('skip'); await Z(1); await do('skip'); await do('allgoods'); await do('lv:vacuum:4'); await do('hearts:3')
        for _ in range(60):
            if (await info(pg))['intro']<0: break
            await Z(.5)
        await clean()
        for n,cs in E2:
            if PICK and '후반_'+n not in PICK: continue
            for c in cs: await do(c); await Z(1.0)
            await audit('후반_'+n); await clean()
        print('합계',sum(tot.values())); await b.close()
asyncio.run(main())
