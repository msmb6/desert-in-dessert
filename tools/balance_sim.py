"""Desert in Dessert 난이도 시뮬 (12/22) — game_state.gd·field_3d.gd·main.gd 공식을 옮김.
⚠ 장 길이는 실측과 크게 다름(12/22: 2장 시뮬 19분, 실측 6분). 장 길이·구매 간격은 브라우저 봇으로 잴 것 (browser_test.md).
사람 모델: 흡입 70%(잘못 빠는 곳·창 보기), 살 수 있으면 가장 싼 것부터 삼(반응 지연 react초), 팔기는 바로."""
import math, random
N=72; CELL=0.4
def cells(r):
    rr=(r+CELL*0.35)/CELL; return math.pi*rr*rr
def layers(s):
    dm=40+6*s; c=(N-1)/2; t=0; b=0
    bf=[0,0,0.38,0][s-1]
    for z in range(N):
        for x in range(N):
            r=math.hypot(x-c,z-c)/(N*0.5); shape=max(0,min(1,1-r)); h=round(dm*shape); sh=0
            if s==4:
                pd=int(max(abs(x-c),abs(z-c))); sh=max(0,20-pd); h=sh+3+round(dm*0.13*shape); b+=sh
            elif bf>0:
                sh=max(0,min(h-3,int(dm*bf*max(0,min(1,1-r*1.6))))); b+=sh
            t+=h-sh
    return t,b
LAY={s:layers(s) for s in range(1,5)}
U={"vacuum":(1500,1.0,1,2),"radius":(300,2.35,15,2),"speed":(360,2.20,15,2),"bin":(200,2.10,20,1),
   "partner":(600,2.20,20,2),"shovel":(150,2.05,12,1),"drill":(3000,2.15,40,3),"pour":(280,2.10,15,1),
   "sack":(400,2.10,20,1),"price":(600,2.25,30,1)}
CAP=[3,6,10,99]
def run(cfg, loop=1, start=None, verbose=False, seed=1):
    random.seed(seed)
    lv=dict(start["lv"]) if start else {k:0 for k in U}
    money=start["money"] if start else 0.0
    T=0.0; buys=[]; st_times=[]; gifts=0.0; sales=0.0; gaps=[]; last_buy=0.0
    hmult=(1+cfg.get("loop_hard",0.5)*(loop-1)) if loop>1 else 1.0
    vmult=1+0.25*(loop-1)
    for s in range(1,5):
        L,B=LAY[s]; t0=T
        clear_frac=cfg["clear"][s-1]          # 제단까지 길을 내려면 치워야 하는 몫
        need=L*clear_frac; removed=0.0
        bricks=B*cfg.get("brick_frac",0.35) if s==3 else 0
        pyr=B if s==4 else 0
        price=0.1*2**(s-1)*vmult
        nq=len(cfg["quests"][s-1]) if loop==1 else 0
        q_at=[ (k+1)/(nq+1)*cfg["quest_span"] for k in range(nq)]
        qi=0; sp_t=random.uniform(50,100); ms=0
        if loop==1 and s>=2 and lv["vacuum"]==0: pass
        dt=1.0
        while T<6*3600:
            prog=removed/max(1,need) if s<4 else 1-(pyr/max(1,B))*(1-min(1,removed/max(1,need)))
            # 경도
            pall=removed/L
            hard=(1+int(min(pall,0.99)*3))*1.8**(min(s,3)-1)*hmult+0.5
            # 플레이어
            if lv["vacuum"]==0:
                rad=0.55 if lv["shovel"]>=3 else 0.3
                hits=(10+2*lv["shovel"])*cells(rad)/0.42*cfg["shovel_eff"]   # 같은 칸 깊이 → 실효
                val=0.6*(1.5 if lv["shovel"]>=6 else 1)
            else:
                r=1+0.06*lv["radius"]; n=1+(lv["radius"]>=4)+(lv["radius"]>=8)
                c=cells(r)+(n-1)*cells(r*0.75)
                te=5 if lv["speed"]>=8 else (8 if lv["speed"]>=4 else 0)
                if te: c*= (1+(1.8**2-1)/te)
                hits=c*4.5*(1+0.12*lv["speed"]); val=1.0
            hits*=cfg["active"]; rhythm=1.4
            cats=min(s,4) if loop==1 or not cfg.get("keep_cats") else 4
            ch=cats*cells(0.65+0.04*lv["partner"])*1.5*(1+0.45*lv["partner"])*cfg["cat_eff"]
            cval=2 if lv["partner"]>=4 else 1
            sand_in=hits*val*rhythm+ch*cval
            pour=220*(1+0.5*lv["pour"])*cfg["pour_eff"]
            f=min(1.0,pour/max(1,sand_in))
            sand=sand_in*f; dig=(hits+ch)*f
            # 벽돌·피라미드: 드릴 몫(시간의 일부를 드릴에)
            dmgP=1+1.5*lv["drill"]; dmgC=dmgP*(1.5 if lv["partner"]>=8 else 0.5)
            if s==3 and bricks>0 and removed>=need*0.5:
                ex=cfg["expose3"]; hp=4.0
                bricks-=dt*(hits*f*dmgP+ch*f*dmgC)*ex/hp; dig*=(1-ex); sand*=(1-ex)
            if s==4 and removed>=need:
                ex=cfg["expose4"]; hp=4*2.6*1.2
                pyr-=dt*(hits*f*dmgP+ch*f*dmgC)*ex/hp; dig*=(1-ex); sand*=(1-ex)
            removed+=dig/hard*dt
            earn=sand*price*(1+0.25*lv["price"])*dt
            earn*=1+cfg["order_share"]*(cfg["order_mult"]-1)
            money+=earn; sales+=earn
            # 반짝이
            sp_t-=dt
            if sp_t<=0:
                sp_t=random.uniform(50,100)*(0.5 if (loop==2) else 1)
                if random.random()<0.25:
                    g=earn*cfg["sparkle_secs"]; money+=g; gifts+=g
            # 10% 치움
            m=int(min(prog,0.99)*10)
            while ms<m:
                ms+=1; g=cfg["milestone"](price,lv,s,L,hard); money+=g; gifts+=g
            # 부탁
            tt=T-t0
            while qi<nq and tt>=q_at[qi]:
                qi+=1; g=cfg["quest"](price,lv,s,L); money+=g; gifts+=g
            # 사기 (사람: 살 수 있으면 가장 싼 것)
            while True:
                best=None
                for k,(b,g,mx,show) in U.items():
                    if k=="vacuum":
                        if s<2 or lv[k]>=1: continue
                    elif k in("radius","speed") and lv["vacuum"]==0: continue
                    elif k=="shovel" and lv["vacuum"]>=1: continue
                    elif k=="drill" and s<3: continue
                    elif k=="partner" and s<2: continue
                    capk=mx if loop>1 else min(mx,CAP[s-1])
                    if lv[k]>=capk: continue
                    cost=b*g**lv[k]
                    if best is None or cost<best[1]: best=(k,cost)
                if not best or best[1]>money: break
                money-=best[1]; lv[best[0]]+=1; buys.append((T,best[0],lv[best[0]])); gaps.append(T-last_buy); last_buy=T
            T+=dt
            done = (removed>=need and (s!=3 or bricks<=0)) if s<4 else (pyr<=B*cfg.get("crumble",0.12))
            if done: break
        g=cfg["altar"](price*(1+0.25*lv["price"]),lv,s,L); money+=g; gifts+=g
        st_times.append(round((T-t0)/60,1))
    out=dict(total=round(T/60,1), stages=st_times, gifts=round(gifts/max(1,sales)*100), buys=len(buys),
             gap_max=round(max(gaps)/60,1) if gaps else 0, lv=lv, money=money)
    # 장별 구매 간격 중앙값
    if verbose:
        print(out)
    return out, buys

OLD=dict(shovel_eff=1.0,expose3=0.3,expose4=0.5,crumble=0.04,active=0.55,cat_eff=0.55,pour_eff=0.75,clear=[0.45,0.45,0.45,1.0],brick_frac=0.35,drill_hits=6,quest_span=300,
    quests=[[0]*8,[0]*7,[0]*3,[0]*3],order_share=0.4,order_mult=1.9,sparkle_secs=30,
    milestone=lambda p,lv,s,L,h: p*(1+0.25*lv["price"])*250*(1+0.5*lv["sack"])*6,
    quest=lambda p,lv,s,L: p*(1+0.25*lv["price"])*250*(1+0.5*lv["sack"])*4,
    altar=lambda p,lv,s,L: p*250*(1+0.5*lv["sack"])*30)
def sv(p,lv,s,L,loop=1): return p*(1+0.25*lv["price"])*L*(2*1.8**(s-1)+0.5)
NEW=dict(OLD, order_mult=1.27, sparkle_secs=12, milestone=lambda p,lv,s,L,h:0,
    quest=lambda p,lv,s,L: sv(p,lv,s,L)*0.008, altar=lambda p,lv,s,L: p*L*(2*1.8**(s-1)+0.5)*0.06)
if __name__=="__main__":
    for name,c in (("OLD",OLD),("NEW",NEW)):
        o,b=run(c); print(name,o["total"],"분",o["stages"],"공짜%",o["gifts"],"구매",o["buys"],"최대공백",o["gap_max"],"분")
