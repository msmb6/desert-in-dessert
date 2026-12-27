"""오래 켜 뒀을 때 메모리: 브라우저 쪽 프로세스 전체의 크기를 1분마다 잼. python3 mem_t.py <빌드> <포트> <분> [저장 코드 파일]   (DD_BROWSER=webkit도 됨. 자동 작업 224)
다른 시험과 함께 돌리지 말 것 (프로세스를 이름으로 셈)"""
import sys,subprocess; from run import *
def rss():
    n=0
    for l in subprocess.run(['ps','-eo','rss=,args='],capture_output=True,text=True).stdout.splitlines():
        k,a=l.split(None,1)
        if ('WebKitWebProcess' in a) if WEBKIT else ('--type=renderer' in a): n+=int(k)
    return n//1024
async def main():
    async with async_playwright() as p:
        b,pg=await boot(p,sys.argv[1],int(sys.argv[2]),w=640,h=360); Z=asyncio.sleep; E=pg.evaluate; await pg.mouse.click(320,20); await E("ddDo('ok')")      # 진짜로 한 번 눌러야 WebKit이 소리를 켬 (안 누르면 끝나지 않는 소리가 쌓여 새는 것처럼 보임)
        if len(sys.argv)>4: await E("c=>ddDo('imp:'+c)",open(sys.argv[4]).read()); await Z(8); await E("ddDo('start')"); await Z(8); await E("ddDo('ok')")
        L=[]
        for k in range(int(sys.argv[3])+1):
            await E(f"ddDo('tool:{('vacuum','shovel','drill')[k%3]}');ddHold(true)"); i=await info(pg); L.append(rss()); print(k,'분',L[-1],'MB  물건',i['objs'],'fps',i['perf'][0],'산',i['stage'],flush=True); await Z(60)
        h=len(L)//3; print('뒤쪽 2/3에서 분당 %.1f MB'%((L[-1]-L[h])/max(1,len(L)-1-h))); await b.close()
asyncio.run(main())
