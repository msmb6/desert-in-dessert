# 눈 밑 문양 통일: 볼에 있던 붉은 무늬를 피부색으로 지우고, 같은 모양(가로 줄 3개)을 같은 자리에 그림
import numpy as np
from PIL import Image
S=4  # 도트 1칸 = 4px
def paint(src, out, cheeks, color, erase_boxes, TH=1.55):
    im=Image.open(src).convert('RGB'); W,H=im.size
    a=np.asarray(im.resize((W//S,H//S),Image.NEAREST)).astype(int).copy()
    for (x0,y0,x1,y1) in erase_boxes:
        reg=a[y0:y1,x0:x1]
        r,g,b=reg[...,0],reg[...,1],reg[...,2]
        red=(r>110)&(r>g*TH)&(r>b*1.3)
        skin=reg[~red & (r>g) & (g>b) & (r>90)]
        if len(skin)==0: continue
        sc=np.median(skin,axis=0).astype(int)
        reg[red]=sc
    dark=np.array(color[0]); light=np.array(color[1])
    for (x,y,w) in cheeks:   # 줄 3개: 위 길게, 가운데, 아래 짧게
        for k,(dx,ln,c) in enumerate([(0,w,dark),(0,w,light),(1,w-1,dark)]):
            yy=y+k*2
            a[yy, x+dx:x+dx+ln]=c
    Image.fromarray(a.astype(np.uint8)).resize((W,H),Image.NEAREST).save(out)
