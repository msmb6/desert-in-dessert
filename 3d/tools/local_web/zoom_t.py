"""브라우저 확대·축소 (Ctrl +/-)에서 화면이 꽉 차고 누른 자리가 맞는지. python3 zoom_t.py <빌드> <포트>
확대 z = CSS 창 크기는 1/z, devicePixelRatio는 z배. 켜 둔 채로 바꿈"""
# 전체 시험: 확대·축소
import sys; sys.path.insert(0,'/tmp/gd'); from run import *
from PIL import Image
ok=[]
def chk(n,c,x=''): ok.append(bool(c)); print('통과' if c else '실패',n,x,flush=True)
W,H=1280,650
async def main():
    async with async_playwright() as p:
        b,pg=await boot(p,sys.argv[1],int(sys.argv[2]),w=W,h=H); Z=asyncio.sleep; I=lambda:info(pg); cdp=await pg.context.new_cdp_session(pg)
        await pg.evaluate("ddDo('ok')"); await pg.mouse.click(640,120); await Z(.5); await pg.evaluate("ddDo('close');ddDo('ok');ddDo('allgoods')"); shots=[]
        for z in (1,.5,.8,1.1,1.25,1.5,1.75,2,1):
            w,h=round(W/z),round(H/z); await cdp.send('Emulation.setDeviceMetricsOverride',dict(width=w,height=h,deviceScaleFactor=z,mobile=False)); await Z(2)
            r=await pg.evaluate("(()=>{const c=document.querySelector('#canvas'),r=c.getBoundingClientRect();return [r.left,r.top,r.width,r.height,c.width,c.height,innerWidth,innerHeight,devicePixelRatio,document.documentElement.scrollWidth,document.documentElement.scrollHeight]})()")
            fw=min(r[6],r[7]*16/9); fh=fw*9/16      # 16:9로 들어가는 가장 큰 크기, 창 가운데 (자동 작업 164)
            chk(f'{int(z*100)}% 꽉 참',abs(r[2]-fw)<=1 and abs(r[3]-fh)<=1 and abs(r[0]-(r[6]-r[2])/2)<=1 and abs(r[1]-(r[7]-r[3])/2)<=1 and r[9]<=r[6] and r[10]<=r[7] and abs(r[4]-fw*r[8])<=2 and abs(r[5]-fh*r[8])<=2,r)
            # 상점 단추(아래 가운데)를 같은 물리 자리에서 찾음: hov 이름이 100%와 같은지
            hv=[]
            for px,py in ((455,618),(560,618),(700,618),(1200,30),(60,30)):
                await pg.mouse.move(px/z,py/z); await Z(.35); hv.append((await I())['hov'].split('/')[-1])
            if not shots: base=hv; print('100%',hv)
            chk(f'{int(z*100)}% 누른 자리',hv==base,hv if hv!=base else '')
            f=f'/tmp/z{len(shots)}.png'; await pg.screenshot(path=f); shots.append(Image.open(f).convert('RGB'))
        o=Image.new('RGB',(1280,1300))
        for k,i in enumerate((1,4,6,7)): o.paste(shots[i].resize((640,650*640//1280)),(k%2*640,k//2*330)); 
        o.crop((0,0,1280,660)).save('/tmp/c.png')
        print('결과',sum(ok),'/',len(ok),[l for l in pg.logs if 'ERR' in l or 'PE' in l][:3]); await b.close()
asyncio.run(main())
