"""전체 시험 한 벌: python3 suite.py <빌드 폴더> <포트> [이름 일부 ...]   (오류까지 보려면 buildD.sh 로 만든 디버그 빌드로)
시험 파일마다 '# 전체 시험: 이름 | 인자' 줄이 있으면 여기서 찾아 돌림 → 새 시험을 넣을 때 이 파일을 안 고쳐도 됨 (항목끼리 안 겹쳐 하나만 되돌리기 쉬움)
이름을 주면 그것만: python3 suite.py /tmp/gd/webF 12000 저장 한글"""
import subprocess,sys,time,os,glob,re
B,port,pick=sys.argv[1],int(sys.argv[2]),sys.argv[3:]; H=os.path.dirname(os.path.abspath(__file__)); res=[]; T=[]
CK=[os.path.join(H,'../check/run.sh'),'/home/claude/repo/3d/tools/check/run.sh']; T.append(('데이터 검사',['bash',[c for c in CK if os.path.exists(c)][0]]))
for f in sorted(glob.glob(os.path.join(H,'*.py'))):
    if f.endswith('suite.py'): continue
    for m in re.finditer(r'^# 전체 시험: ([^|\n]+)(?:\|(.*))?$',open(f).read(),re.M): T.append((m[1].strip(),[os.path.basename(f),*(m[2] or '').split()]))
if pick: T=[t for t in T if any(q in t[0] for q in pick)]
for k,(n,cmd) in enumerate(T):
    c=cmd if cmd[0]=='bash' else [sys.executable,os.path.join(H,cmd[0]),B,str(port+k),*cmd[1:]]
    t=time.time(); r=subprocess.run(c,capture_output=True,text=True,timeout=900); out=r.stdout+r.stderr
    last=[l for l in out.split('\n') if l.startswith('결과')]
    good=r.returncode==0 and '실패 ' not in out and 'Traceback' not in out and 'SCRIPT ERROR' not in out
    res.append((good,n)); print('통과' if good else '실패',n,'%d초'%(time.time()-t),last[-1] if last else '',flush=True)
    if not good: print(out[-1500:],flush=True)
print('전체',sum(g for g,_ in res),'/',len(res),*[n for g,n in res if not g]); sys.exit(0 if all(g for g,_ in res) else 1)
