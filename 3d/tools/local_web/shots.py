# python3 shots.py 폴더 포트 이름 "js;;초;;js..." → @이름 은 그 순간 스크린샷
import asyncio,sys; sys.path.insert(0,'/tmp/gd'); from run import *
shots=[]
async def main():
    async with async_playwright() as p:
        b,pg=await boot(p,sys.argv[1],int(sys.argv[2]),w=1280,h=720,fast=False)
        for s in sys.argv[3].split(';;'):
            s=s.strip()
            if s.startswith('@'): shots.append(s[1:]); await pg.screenshot(path=f'/tmp/gd/{s[1:]}.png')
            elif s=='?': print(json.dumps(await info(pg),ensure_ascii=False)[:1500])
            elif s.startswith('#'): x,y=map(int,s[1:].split(',')); await pg.mouse.click(x,y)
            elif s.replace('.','').isdigit(): await asyncio.sleep(float(s))
            else: await pg.evaluate(f"ddDo('{s}')" if '(' not in s else s)
        print([l for l in pg.logs if 'GPU' not in l][-6:]); await b.close()
asyncio.run(main())
from PIL import Image
o=Image.new('RGB',(1600,450*((len(shots)+1)//2)))
for k,n in enumerate(shots): o.paste(Image.open(f'/tmp/gd/{n}.png').resize((800,450),Image.LANCZOS),(800*(k%2),450*(k//2)))
o.save('/tmp/gd/o.png')
