"""설정 창의 '내보내기'와 '전체 화면'을 진짜로 눌러서 됨 (브라우저는 진짜 누름일 때만 허락함). python3 real_t.py <빌드> <포트>
크롬과 사파리 엔진(DD_BROWSER=webkit) 둘 다에서 돌릴 것 (자동 작업 217)"""
# 전체 시험: 진짜로 눌러 복사·전체 화면
import sys; from run import *
ok=[]
def chk(n,c,x=''): ok.append(bool(c)); print('통과' if c else '실패',n,x,flush=True)
async def main():
    async with async_playwright() as p:
        b,pg=await boot(p,sys.argv[1],int(sys.argv[2]),w=960,h=540); Z=asyncio.sleep; E=pg.evaluate; await pg.context.grant_permissions(['clipboard-read','clipboard-write']); await E("ddDo('ok')"); await Z(1)
        await E("ddDo('pause')"); await Z(1); await E("ddDo('set')"); await Z(1.5); await E("ddDo('uiaudit')"); A=await E("ddOut")
        def at(s): r=next(a['r'] for a in A if a['s'].strip().startswith(s)); return r[0]+r[2]/2,r[1]+r[3]/2
        msg=lambda:E("ddDo('codemsg'),ddOut"); box=lambda:E("!!document.getElementById('dd-copy')")
        await pg.mouse.click(*at('내보내기'),delay=60); await Z(2)
        if await box(): print('  (브라우저가 막아 단추가 뜸)'); await pg.click('#dd-copy button >> nth=0' if not WEBKIT else '#dd-copy button'); await Z(1.5)
        m=await msg(); chk('복사했다고 알림',m.startswith('저장 코드를 복사했어요') and not await box(),m)
        code=await E("ddDo('codetext'),ddOut"); await E("(()=>{const t=document.createElement('textarea');t.id='zz';t.style='position:fixed;left:0;top:0;z-index:99999';document.body.append(t);t.focus()})()"); await pg.keyboard.press('Control+v'); await Z(1); v=await E("document.getElementById('zz').value")
        chk('다른 곳에 붙여 넣으면 같은 코드',len(code)>100 and v.strip()==code.strip(),(len(v),len(code))); await E("document.getElementById('zz').remove();document.getElementById('canvas').focus()")
        x,y=at('전체 화면'); full=lambda:E("!!document.fullscreenElement"); await pg.mouse.click(x,y,delay=60)
        for _ in range(10):
            await Z(.5)
            if await full(): break
        chk('전체 화면이 됨',await full()); await pg.keyboard.press('Escape'); await Z(1.5)      # 자동 시험에서는 브라우저의 ESC가 안 먹어서 게임이 받음
        print('결과',sum(ok),'/',len(ok),[l for l in pg.logs if 'SCRIPT ERROR' in l][:3]); await b.close()
asyncio.run(main())
