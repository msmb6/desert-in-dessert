"""봇이 보통 규칙으로 처음부터 하면서, 할 일이 바뀔 때마다 저장 코드를 남김 → 사람이 하듯 이어서 볼 자리를 만듦.
python3 marks.py <빌드> <포트> <실제 초> [배속] [끝낼 자리, 예: 1-4]   결과: <임시 폴더>/dd/marks/<게임 분>_<회차-장>.txt 와 목록 marks/list.json
이어서 보기: live.py를 '?debug'가 아니라 'trial'로 켜고 lv.py "mark <파일 이름>" """
import sys,time,re; from run import *
async def main():
    async with async_playwright() as p:
        serve(sys.argv[1],int(sys.argv[2])); b=await p.chromium.launch(args=['--mute-audio']); pg=await b.new_page(viewport={'width':160,'height':90}); D=dd_out('marks'); os.makedirs(D,exist_ok=True); out=[]; end=sys.argv[5] if len(sys.argv)>5 else ''
        await pg.goto(f'http://127.0.0.1:{sys.argv[2]}/index.html?trial&reset'); await ready(pg)
        await pg.evaluate("window.__rafW=1;setInterval(()=>{if(window.botTick)botTick()},16);0"); await pg.evaluate("s=>{(0,eval)(s)}",dd_text('tools/bot.js'))
        await pg.evaluate(f"ddDo('start');ddSpeed({sys.argv[4] if len(sys.argv)>4 else 8});ddHold(true);0"); t0=time.time(); last=''
        while time.time()-t0<float(sys.argv[3]):
            await asyncio.sleep(1); i=await info(pg); st='%d-%d'%(i['loop'],i['stage']); g=st+re.sub(r'\d+','',i['guide'].replace('\n',' '))
            if g!=last:
                last=g; n='%05.1f_%s'%(i['play']/60,st); open(f'{D}/{n}.txt','w').write(await pg.evaluate("ddDo('exp'),ddOut")); out.append([n,i['guide'].replace('\n',' ')[:70],round(i['money']),round(i['prog'],2)]); json.dump(out,open(D+'/list.json','w'),ensure_ascii=False,indent=0)
            if st==end: break
        print(len(out),'곳'); await b.close()
asyncio.run(main())
