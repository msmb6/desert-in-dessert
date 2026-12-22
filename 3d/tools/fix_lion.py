# 사자 제단 모델: 받침(아래쪽)에 묻은 붉은 얼룩·얼룩덜룩한 계단 색을 고른 사암색으로 (12/23)
import json,struct,numpy as np
P='assets/models/lion_ai.glb'
d=bytearray(open(P,'rb').read()); n=struct.unpack('<I',d[12:16])[0]; j=json.loads(d[20:20+n]); o=28+n
pos=np.frombuffer(bytes(d[o:o+28152]),'<f4').reshape(-1,3); c=np.frombuffer(bytes(d[o+56304:o+56304+37536]),'<f4').reshape(-1,4).copy()
red=(c[:,0]>0.35)&(c[:,1]<c[:,0]*0.45)
print('red y', np.histogram(pos[red,1],10,(0,1))[0]); print('all y',np.histogram(pos[:,1],10,(0,1))[0])
for y in range(10):
    s=(pos[:,1]>=y/10)&(pos[:,1]<(y+1)/10)
    print(y,np.round(c[s,:3].mean(0),2),np.round(np.abs(pos[s][:,[0,2]]).max(0),2))
import sys
if len(sys.argv)>1:
    low=(pos[:,1]<0.45)&(red|(c[:,2]>0.25)); h=np.clip(pos[:,1]/0.45,0,1)
    c[low,:3]=np.array([0.80,0.64,0.42])*(0.80+0.20*h[low])[:,None]
    d[o+56304:o+56304+37536]=c.astype('<f4').tobytes(); open(P,'wb').write(d)
