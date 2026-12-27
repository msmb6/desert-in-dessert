"""전체 시험 한 벌: python3 suite.py <빌드 폴더> <포트> [이름 일부 ...]   (오류까지 보려면 buildD.sh 로 만든 디버그 빌드로)
시험 파일마다 '# 전체 시험: 이름 | 인자' 줄이 있으면 여기서 찾아 돌림 → 새 시험을 넣을 때 이 파일을 안 고쳐도 됨 (항목끼리 안 겹쳐 하나만 되돌리기 쉬움)
이름을 주면 그것만: python3 suite.py <빌드 폴더> 12000 저장 한글"""
import subprocess,sys,time,os,glob,re,concurrent.futures
B,port,pick=sys.argv[1],int(sys.argv[2]),sys.argv[3:]; H=os.path.dirname(os.path.abspath(__file__)); T=[]
T.append(('데이터 검사',['bash',os.path.join(H,'../check/run.sh')]))
for f in sorted(glob.glob(os.path.join(H,'*.py'))):
    if f.endswith('suite.py'): continue
    for m in re.finditer(r'^# 전체 시험: ([^|\n]+)(?:\|(.*))?$',open(f,encoding='utf-8').read(),re.M): T.append((m[1].strip(),[os.path.basename(f),*(m[2] or '').split()]))
# 사파리 엔진(DD_BROWSER=webkit)으로는 시험 도구가 못 하는 것 → 크롬으로만 (복사와 전체 화면은 real_t.py가 진짜 누름으로 봄 — 자동 작업 217)
NO={'복사하기':'클립보드를 바로 읽음','붙여 넣기':'클립보드를 바로 읽음','전체 화면 안내':'누르지 않고 전체 화면을 켬','동작 줄이기':'브라우저 설정을 바꿈','불러오기 화면':'네트워크를 막음','확대·축소':'개발자 도구로 배율을 바꿈','더블 클릭':'드라이버가 느려 두 번 누름이 0.6초 벌어짐'} if os.environ.get('DD_BROWSER')=='webkit' else {}
for n in [t[0] for t in T if NO.get(t[0])]: print('건너뜀',n,'—',NO[n])
T=[t for t in T if not NO.get(t[0])]
if pick: T=[t for t in T if any(q in t[0] for q in pick)]
def one(k,n,cmd,again=False):
    c=cmd if cmd[0]=='bash' else [sys.executable,os.path.join(H,cmd[0]),B,str(port+k+(500 if again else 0)),*cmd[1:]]
    t=time.time()
    try: r=subprocess.run(c,capture_output=True,text=True,encoding='utf-8',errors='replace',timeout=900,env=dict(os.environ,PYTHONUTF8='1',PYTHONIOENCODING='utf-8')); out=r.stdout+r.stderr; code=r.returncode
    except subprocess.TimeoutExpired: out='시간 넘김 (900초)'; code=1
    last=[l for l in out.split('\n') if l.startswith('결과')]; good=code==0 and '실패 ' not in out and 'Traceback' not in out and 'SCRIPT ERROR' not in out and '[오류 줄]' not in out
    print('통과' if good else '실패',n,'%d초'%(time.time()-t),last[-1] if last else '','(혼자 다시)' if again else '',flush=True)
    if not good and (again or JOBS==1): print(out[-1500:],flush=True)
    return good
# 둘씩 함께 돌림(JOBS=1이면 하나씩). 느려져서 실패했을 수 있으니 실패한 것은 끝난 뒤 혼자 한 번 더 (자동 작업 142)
JOBS=int(os.environ.get('JOBS','2')); t0=time.time()
with concurrent.futures.ThreadPoolExecutor(JOBS) as ex: res=list(ex.map(lambda a:(one(a[0],*a[1]),a[1][0],a[0]),enumerate(T)))
if JOBS>1: res=[(g or one(k,n,T[k][1],True),n,k) for g,n,k in res]
print('전체',sum(g for g,*_ in res),'/',len(res),'%.0f분'%((time.time()-t0)/60),*[n for g,n,_ in res if not g]); sys.exit(0 if all(g for g,*_ in res) else 1)
