import balance_sim as S, statistics, sys
K=1.85   # 시뮬 1분 → 봇 실측 1.85분 (OLD 설정 28.1분 = 봇 52분)
BASE=dict(shovel_eff=3.0, clear=[0.5,0.5,0.5,1.0], active=0.4)
def analyze(cfg, U, label, show=False):
    S.U=U
    o,b=S.run(dict(cfg,**BASE))
    ends=[0]
    for x in o["stages"]: ends.append(ends[-1]+x*60)
    print(f"== {label}: 1회차 {o['total']*K:.0f}분, 공짜 {o['gifts']}%, 구매 {o['buys']}, 첫 구매 {b[0][0]*K:.0f}초")
    for s in range(4):
        ts=[ends[s]]+[t for t,k,l in b if ends[s]<=t<ends[s+1]]+[ends[s+1]]
        gaps=[(ts[i+1]-ts[i])*K for i in range(len(ts)-1)]
        print(f"  {s+1}장 {o['stages'][s]*K:4.1f}분 구매 {len(ts)-2:2d} 간격 중앙 {statistics.median(gaps):3.0f}초 최대 {max(gaps):3.0f}초 60초+ {sum(g>60 for g in gaps)}번 120초+ {sum(g>120 for g in gaps)}번")
        if show: print("    ",[(round((t-ends[s])*K),k,l) for t,k,l in b if ends[s]<=t<ends[s+1]])
    return o,b
U0=dict(S.U)
G4={k:(b,g+0.4,mx,sh) for k,(b,g,mx,sh) in U0.items() if k!="sack"}
if __name__=="__main__":
    analyze(S.OLD,U0,"12/21 전")
    analyze(S.NEW,G4,"지금(12/22)",show=True)
