"""판매 기계 도트 그림 (3d/assets/ui/machine/*.png). scripts/machine.gd 와 좌표를 맞춤 — 원본 1칸 = 게임 4px.
12/23 사용자: 위에서 붓는 통은 빼고, 깔때기 → 금속 통 → 돈통이 하나로 이어진 세로로 긴 기계. 동전은 눕혀서 산처럼."""
from PIL import Image, ImageDraw
import os
O=os.path.join(os.path.dirname(os.path.abspath(__file__)),'../3d/assets/ui/machine/')
for f in os.listdir(O):
    if f.endswith('.png') or f.endswith('.import'): os.remove(O+f)
W,H=128,148          # 게임에서 512x592, 왼쪽 위 = (384, 56)
C=64
K=(43,24,16,255); G1,G2,G3,G4=(255,226,130,255),(232,172,58,255),(178,112,36,255),(112,64,26,255)
B1,B2,B3=(164,98,54,255),(124,68,38,255),(84,44,28,255); GH=(235,252,255,120)
def bar(d,x0,y0,x1,y1):          # 금테 (가로)
    d.rectangle([x0,y0,x1,y1],fill=K); d.rectangle([x0+1,y0+1,x1-1,y1-1],fill=G2); d.line([(x0+1,y0+1),(x1-1,y0+1)],fill=G1); d.line([(x0+1,y1-1),(x1-1,y1-1)],fill=G3)
# ── 뒤판 (모래·동전 뒤)
b=Image.new('RGBA',(W,H)); d=ImageDraw.Draw(b)
d.polygon([(22,5),(105,5),(72,36),(55,36)],fill=(58,32,22,252))
d.rectangle([54,34,73,58],fill=(58,32,22,252))
d.rectangle([8,60,119,134],fill=(48,25,20,252))
for y in range(66,134,8): d.line([(8,y),(119,y)],fill=(62,34,25,252))
for y in range(62,134,8):
    for x in range(12+((y//8)%2)*8,119,16): d.line([(x,y),(x,y+3)],fill=(62,34,25,252))
b.save(O+'back.png')
# ── 앞판 (테두리만, 안쪽은 비움)
f=Image.new('RGBA',(W,H)); d=ImageDraw.Draw(f)
for t,c in ((0,K),(1,G3),(2,G2),(3,K)):      # 깔때기 옆면
    d.line([(19+t,6),(51+t,37)],fill=c,width=1); d.line([(108-t,6),(76-t,37)],fill=c,width=1)
    d.line([(19+t,7),(51+t,38)],fill=c,width=1); d.line([(108-t,7),(76-t,38)],fill=c,width=1)
bar(d,14,0,113,6)
for x in (17,109): d.rectangle([x-1,2,x+1,4],fill=G4)
bar(d,48,36,79,41)
# 몸통: 예전엔 유리관이라 모래가 동전으로 바뀌는 게 보였음 → 금속 통으로 가림 (12/23 사용자)
d.rectangle([49,41,78,57],fill=K)
for x in range(50,78):                        # 둥근 통 명암
    u=(x-50)/27; d.line([(x,42),(x,56)],fill=G4 if u<.06 or u>.93 else (G3 if u<.18 or u>.66 else (G1 if .30<u<.38 else G2)))
for y in (44,54): d.line([(50,y),(77,y)],fill=G4); d.line([(50,y-1),(77,y-1)],fill=G1)      # 띠
for x in (53,74):
    for y in (47,51): d.point((x,y),fill=K); d.point((x,y-1),fill=G1)                       # 못
d.rectangle([58,46,69,52],fill=K); d.rectangle([59,47,68,51],fill=G3); d.rectangle([60,47,67,50],fill=G1); d.rectangle([62,48,65,50],fill=G3)      # 동전 무늬 문패
# 돈통 지붕: 관에서 어깨처럼 넓어짐 (한 덩어리로 이어지게)
d.polygon([(48,55),(79,55),(92,62),(35,62)],fill=K); d.polygon([(49,56),(78,56),(88,61),(39,61)],fill=G2); d.line([(49,56),(78,56)],fill=G1)
d.rectangle([4,61,123,67],fill=K); d.rectangle([5,62,122,66],fill=B2); d.line([(5,62),(122,62)],fill=B1); d.rectangle([5,65,122,66],fill=G3)
d.rectangle([54,62,73,67],fill=(30,15,11,255))      # 동전이 나오는 구멍
d.rectangle([53,61,53,67],fill=G1); d.rectangle([74,61,74,67],fill=G3)
for x in (4,118):                             # 돈통 기둥
    d.rectangle([x,61,x+5,147],fill=K); d.rectangle([x+1,62,x+4,146],fill=G3); d.line([(x+1,62),(x+1,146)],fill=G1); d.line([(x+4,62),(x+4,146)],fill=G4)
d.rectangle([2,133,125,147],fill=K); d.rectangle([3,134,124,146],fill=B2); d.line([(3,134),(124,134)],fill=G1); d.rectangle([3,135,124,135],fill=G2); d.line([(3,136),(124,136)],fill=K); d.line([(3,145),(124,145)],fill=B3)
d.line([(12,70),(12,96)],fill=(235,252,255,46)); d.line([(14,70),(14,84)],fill=(235,252,255,34)); d.line([(113,104),(113,130)],fill=(235,252,255,26))
f.save(O+'front.png')
# ── 눕힌 동전 (게임에서 2배: 28x16 → 56x32). 타원 윗면 + 두툼한 옆면
W2,H2,TOP,TH=28,16,9,6
c=Image.new('RGBA',(W2,H2)); px=c.load()
def ell(x,y,cy,rx,ry): return ((x-(W2-1)/2)/rx)**2+((y-cy)/ry)**2<=1.0
for y in range(H2):
    for x in range(W2):
        cy=(TOP-1)/2; rx,ry=W2/2,TOP/2
        body=any(ell(x,y,cy+k,rx,ry) for k in range(TH+2)); inner=any(ell(x,y,cy+k,rx-1.1,ry-1.0) for k in range(1,TH+1))
        if body: px[x,y]=K
        if inner: px[x,y]=G4 if x%4==1 else (G2 if x<9 else G3)
        if ell(x,y,cy,rx,ry): px[x,y]=K
        if ell(x,y,cy,rx-1.1,ry-1.0): px[x,y]=G2
        if ell(x,y,cy,rx-1.1,ry-1.0) and not ell(x,y,cy+1,rx-1.1,ry-1.0): px[x,y]=G1
        if ell(x,y,cy,rx-5,ry-2.4): px[x,y]=G1
        if abs(y-cy)<0.6 and abs(x-(W2-1)/2)<3: px[x,y]=G3
c.save(O+'coin_flat.png')
# ── 포대 (게임에서 2배: 44x42 → 88x84). 둥근 몸통에 명암, 묶은 목, 앞 무늬 (12/23 사용자: 동전처럼 입체로, 크게)
import math
W3,H3=44,42
c=Image.new('RGBA',(W3,H3)); px=c.load()
T=[(92,58,34,255),(134,90,52,255),(178,128,76,255),(212,164,104,255),(238,200,140,255),(252,226,176,255)]
def hw(y):            # 높이별 몸통 절반 너비
    if y<6: return 5+ (6-y)*0.9                     # 묶고 남은 윗자락 (위로 벌어짐)
    if y<10: return 5.0                              # 목
    t=(y-10)/(H3-1-10); return 5+15.5*math.sin(min(1,t*1.55)*math.pi/2)**0.75 - (3.2*max(0,(t-0.82)/0.18)**2)
cx=(W3-1)/2
for y in range(H3):
    w=hw(y)
    for x in range(W3):
        u=(x-cx)/w
        if abs(u)>1: continue
        nz=math.sqrt(max(0,1-u*u)); ny=-0.55+1.35*((y-10)/(H3-10)) if y>=10 else -0.2
        l=0.62*nz-0.42*u-0.34*ny+0.10*math.sin(x*0.9+y*0.35)*(1 if 9<y<22 else 0.35)
        k=max(0,min(5,int(1.0+l*4.6)))
        px[x,y]=T[k]
def inside(x,y): return 0<=x<W3 and 0<=y<H3 and px[x,y][3]>0
edge=[(x,y) for y in range(H3) for x in range(W3) if inside(x,y) and not all(inside(x+a,y+b) for a,b in((1,0),(-1,0),(0,1),(0,-1)))]
for p in edge: px[p]=K
q=ImageDraw.Draw(c)
q.rectangle([15,7,28,10],fill=K); q.rectangle([16,8,27,9],fill=(206,92,58,255)); q.line([(17,8),(23,8)],fill=(244,146,98,255))      # 끈
for a,b in((28,10),(29,11),(29,12)): px[a,b]=(206,92,58,255)
for y in range(20,35):                                                                    # 앞에 찍힌 동전 무늬
    for x in range(12,32):
        d=((x-cx)/7.2)**2+((y-27)/6.4)**2
        if 0.62<d<=1.0 or (abs(x-cx)<1.2 and abs(y-27)<3): px[x,y]=T[1] if px[x,y] in(T[3],T[4],T[5]) else T[0]
c.save(O+'sack_big.png')
