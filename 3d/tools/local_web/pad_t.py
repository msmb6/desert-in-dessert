"""노트북 터치패드(작은 휠 신호 여러 번)와 마우스 휠의 확대·축소, 목록 스크롤. (신호는 한꺼번에 보냄 — 느린 컴퓨터에서 타이머가 밀리면 결과가 흔들려서) python3 pad_t.py <빌드> <포트>"""
# 전체 시험: 터치패드
import sys; sys.path.insert(0,'/tmp/gd'); from run import *
ok=[]
def chk(n,c,x=''): ok.append(bool(c)); print('통과' if c else '실패',n,x,flush=True)
W="([x,y,n,dy,dx,mode,ctrl])=>new Promise(r=>{let i=0;const c=document.querySelector('#canvas');const t=setInterval(()=>{for(let k=0;i<n;k++){i++;c.dispatchEvent(new WheelEvent('wheel',{clientX:x,clientY:y,deltaY:dy,deltaX:dx,deltaMode:mode,ctrlKey:ctrl,bubbles:true,cancelable:true}))}if(i>=n){clearInterval(t);r()}},16)})"
async def main():
    async with async_playwright() as p:
        b,pg=await boot(p,sys.argv[1],int(sys.argv[2]),w=640,h=360); Z=asyncio.sleep
        await pg.evaluate("ddDo('ok')"); await pg.mouse.click(400,60); await Z(.5); await pg.evaluate("ddDo('close');ddDo('ok')"); await pg.mouse.move(320,230); await Z(.3)
        async def zoom(n,dy,dx=0,mode=0,ctrl=False):
            await pg.evaluate("ddDo('cam:0:0:20:0')"); await Z(.4); await pg.evaluate(W,[320,230,n,dy,dx,mode,ctrl]); await Z(.8); return (await info(pg))['cam'][0]
        a=await zoom(1,100); chk('마우스 휠 한 칸(크롬 100)',abs(a-22)<.05,a); a=await zoom(1,-100); chk('반대로 한 칸',abs(a-18)<.05,a)
        a=await zoom(1,120); chk('휠 한 칸(120)',abs(a-22)<.05,a); a=await zoom(1,3,mode=1); chk('파이어폭스 휠 한 칸(3줄)',abs(a-22)<.05,a); a=await zoom(3,100); chk('세 칸',abs(a-26.62)<.1,a)
        a=await zoom(40,4); chk('터치패드로 살짝 밀기(4×40=160)는 끝까지 안 감',21.5<a<27,a); a=await zoom(40,-4); chk('반대로 (세 칸 = 14.58까지)',14.5<a<18.5,a)
        a=await zoom(3,2); chk('아주 살짝은 거의 그대로',abs(a-20)<2.1,a); a=await zoom(20,0,dx=5); chk('옆으로 밀기는 확대 안 함',abs(a-20)<.05,a)
        a=await zoom(20,-3,ctrl=True); chk('두 손가락 벌리기(ctrl+휠)는 확대',10<a<19.9,a)
        # 창 목록도: 상점 창 위에서
        async def lst(n,dy):
            await pg.evaluate("ddDo('closewin')"); await Z(.4); await pg.evaluate("ddDo('win:merchant')"); await Z(1); r=await pg.evaluate("ddDo('scrolls'),ddOut"); x,y,h=r[0]; await pg.mouse.move(x,y); await Z(.3); await pg.evaluate(W,[x,y,n,dy,0,0,False]); await Z(.8); return (await pg.evaluate("ddDo('scrolls'),ddOut"))[0][2],h,r
        a=await lst(1,100); c=await lst(40,4); print('목록 휠 한 칸',a,'터치패드 160픽셀',c); chk('목록: 한 칸에 움직임',a[0]>0); chk('목록: 터치패드가 세 칸쯤',0<c[0]<=a[0]*3.3,(a[0],c[0]))
        print('결과',sum(ok),'/',len(ok)); await b.close()
asyncio.run(main())
