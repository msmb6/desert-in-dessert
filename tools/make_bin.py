"""왼쪽 아래 모래 통 그림 (3d/assets/ui/bin/*.png). scripts/bin_view.gd 와 좌표를 맞춤 — 원본 1칸 = 게임 2px.
12/23 사용자: 밑의 파이프는 빼고, 통 디자인을 더 좋게 → 판매 기계와 같은 금테·나무의 유리 저장통"""
from PIL import Image, ImageDraw
import os, random
O=os.path.join(os.path.dirname(os.path.abspath(__file__)),'../3d/assets/ui/bin/'); os.makedirs(O,exist_ok=True)
W,H=75,102
X0,X1,Y0,Y1=14,60,9,83        # 통 안쪽 (bin_view.gd JAR = 28,18 ~ 122,168)
K=(43,24,16,255); G1,G2,G3,G4=(255,226,130,255),(232,172,58,255),(178,112,36,255),(112,64,26,255)
B0,B1,B2,B3=(196,126,72,255),(164,98,54,255),(124,68,38,255),(84,44,28,255)
def tube(d,x0,x1,y0,y1,cols=(G4,G3,G2,G1,G2,G3,G4)):      # 둥근 통 명암으로 칠한 띠
    for x in range(x0,x1+1):
        u=(x-x0)/max(1,x1-x0); i=0 if u<.05 else 1 if u<.14 else 2 if u<.24 else 3 if u<.34 else 4 if u<.70 else 5 if u<.93 else 6
        d.line([(x,y0),(x,y1)],fill=cols[i])
def band(d,x0,x1,y0,y1):
    d.rectangle([x0,y0,x1,y1],fill=K); tube(d,x0+1,x1-1,y0+1,y1-1); d.line([(x0+2,y0+1),(x1-2,y0+1)],fill=G1); d.line([(x0+1,y1-1),(x1-1,y1-1)],fill=G4)
# ── 뒤 (모래 뒤): 어두운 안쪽 + 뒤쪽 테
b=Image.new('RGBA',(W,H)); d=ImageDraw.Draw(b)
d.rectangle([X0-2,Y0-2,X1+2,Y1+3],fill=K)
for x in range(X0,X1+1):
    u=abs((x-(X0+X1)/2)/((X1-X0)/2)); c=(int(74-26*u),int(48-20*u),int(36-14*u),238); d.line([(x,Y0-1),(x,Y1+1)],fill=c)
for y in range(Y0+9,Y1,12): d.line([(X0,y),(X1,y)],fill=(44,27,20,238))
b.save(O+'back.png')
# ── 앞: 유리 옆선·반사광·눈금, 위아래 금테, 나무 받침
f=Image.new('RGBA',(W,H)); d=ImageDraw.Draw(f)
for i,a in enumerate((120,86,54,28,12)):                      # 양옆이 둥글게 어두워짐
    d.line([(X0+i,Y0),(X0+i,Y1)],fill=(40,20,14,a)); d.line([(X1-i,Y0),(X1-i,Y1)],fill=(40,20,14,a))
d.rectangle([X0+6,Y0+5,X0+8,Y1-14],fill=(240,252,255,64)); d.rectangle([X0+10,Y0+5,X0+10,Y1-30],fill=(240,252,255,42)); d.rectangle([X0+6,Y1-10,X0+8,Y1-7],fill=(240,252,255,54))
d.line([(X1-5,Y0+22),(X1-5,Y1-6)],fill=(240,252,255,30))
for x in (X0-2,X1+2): d.line([(x,Y0),(x,Y1)],fill=K)
for x,c in ((X0-1,(196,226,232,255)),(X1+1,(120,156,170,255))): d.line([(x,Y0),(x,Y1)],fill=c)
for k in range(1,4):
    y=round(Y1+1-(Y1-Y0+1)*k/4); L=8 if k==2 else 5
    d.line([(X1-L,y+1),(X1,y+1)],fill=(43,24,16,150)); d.line([(X1-L,y),(X1,y)],fill=G1)
band(d,X0-5,X1+5,2,8)                                        # 위 테 (모래가 들어가는 입구)
d.rectangle([X0-1,3,X1+1,4],fill=(48,26,18,255)); d.line([(X0-1,3),(X1+1,3)],fill=(30,15,11,255))
band(d,X0-4,X1+4,Y1+1,Y1+6)
for x in (X0-1,X0+11,X1-11,X1+1): d.point((x,Y1+3),fill=K); d.point((x,Y1+2),fill=G1)
d.rectangle([X0-8,Y1+7,X1+8,Y1+14],fill=K); d.rectangle([X0-7,Y1+8,X1+7,Y1+13],fill=B2)     # 나무 받침
d.line([(X0-7,Y1+8),(X1+7,Y1+8)],fill=B0); d.line([(X0-7,Y1+9),(X1+7,Y1+9)],fill=B1); d.line([(X0-7,Y1+13),(X1+7,Y1+13)],fill=B3)
for x in (X0+4,X0+30,X1-6): d.line([(x,Y1+10),(x+5,Y1+10)],fill=B3)
for x in (X0-6,X1+1): d.rectangle([x,Y1+15,x+5,Y1+17],fill=K); d.rectangle([x+1,Y1+15,x+4,Y1+16],fill=G3)
cx,cy=37,Y1+6                                                # 가운데 모래 방울 문패
d.ellipse([cx-7,cy-6,cx+7,cy+7],fill=K); d.ellipse([cx-6,cy-5,cx+6,cy+6],fill=G2); d.ellipse([cx-4,cy-3,cx+4,cy+4],fill=G4)
d.polygon([(cx,cy-3),(cx+3,cy+2),(cx-3,cy+2)],fill=(240,206,140,255)); d.line([(cx-3,cy+3),(cx+3,cy+3)],fill=(214,170,104,255)); d.arc([cx-6,cy-5,cx+6,cy+6],190,300,fill=G1)
f.save(O+'front.png')
# ── 모래 (아래에 맞춰 높이만큼 잘라 씀)
random.seed(4); w,h=X1-X0+1,Y1-Y0+1
s=Image.new('RGBA',(w,h)); p=s.load(); T=[(178,132,80,255),(206,160,100,255),(222,180,118,255),(236,200,140,255),(250,222,168,255)]
for y in range(h):
    for x in range(w):
        i=2; r=random.random()
        if r<.10: i=1
        elif r<.16: i=3
        elif r<.18: i=4
        elif r<.195: i=0
        p[x,y]=T[i]
for k in range(5):                                            # 옅은 결
    y0=10+k*15
    for x in range(w):
        y=int(y0+2.2*__import__('math').sin(x*.17+k*1.9))
        if y<h and random.random()<.75: p[x,y]=T[1]
s.save(O+'sand.png')
