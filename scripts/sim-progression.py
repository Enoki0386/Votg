# Simulation de la progression (hypothèses dans docs/CAHIER-DES-CHARGES.md) : python3 scripts/sim-progression.py
import random, statistics as st
def mk(m): return [[round(x*m) for x in g] for g in V5]
W=[60,25,10,4,1]; SC=[1,1.5,2,3,4]
V5=[[10,12,14,18,20],[45,55,65],[180,220],[700,900],[5000]]
STEPS=[(.5,.15),(.75,.3),(1.25,.5)]
def run(cfg,seed,maxh=60):
    R=random.Random(seed); t=0.;money=0.;inv=[];sh=[];z=0;xp=0;ref=1;tool=0;shelves=8
    book=set();ev=[];nextc=900.;crates=0;clean=[0]
    Z=cfg['zones']
    def roll(z,w=W):
        r=R.choices(range(5),w)[0]; g=Z[z]['items'][r]; i=R.randrange(len(g)); return (z,r,i,g[i])
    def add(it):
        nonlocal xp
        inv.append([it,0]); k=it[:3]
        if k not in book: book.add(k); xp+=cfg['xpnew']*(1+it[1])*Z[it[0]]['xp']
    def collect():
        nonlocal money,xp
        for s in sh[:]:
            if s[0]<=t: money+=s[1]; sh.remove(s); xp+=s[2]
    def lvl(): 
        l=1;x=xp
        while x>=cfg['lvl'](l): x-=cfg['lvl'](l); l+=1
        return l
    def buy():
        nonlocal money,ref,tool,z,shelves
        ch=True
        while ch:
            ch=False
            if ref<3 and money>=[0,250,2000][ref]: money-=[0,250,2000][ref]; ref+=1; ev.append((t,'step%d'%ref)); ch=True
            if tool+1<len(cfg['tools']) and money>=cfg['tools'][tool+1][1]: 
                tool+=1; money-=cfg['tools'][tool][1]; ch=True
            if z+1<len(Z) and lvl()>=Z[z+1]['lvl'] and money>=Z[z+1]['cost'] and sum(k[0]==z for k in book)>=Z[z+1]['book']:
                z+=1; ev.append((money*3600,'money%d'%(z+1))); money-=Z[z]['cost']; ev.append((t,'zone%d'%(z+1))); ev.append((lvl()*3600,'lvl%d'%(z+1))); ch=True
    total=sum(len(g) for q in Z for g in q['items'])
    while t<maxh*3600:
        collect(); buy()
        if len(book)==total: ev.append((t,'book')); ev.append((clean[0],'zclean')); ev.append((crates*3600,'zcrates')); break
        if len(inv)>=12 and len(sh)<=shelves/2:
            t+=12; inv.sort(key=lambda a:-a[0][3])
            while len(sh)<shelves and inv:
                it,l=inv.pop(0)
                for s in range(ref):
                    c=it[3]*STEPS[s][1]
                    if money>=c: money-=c; t+=cfg['rts'][z]; clean[0]+=cfg['rts'][z]; l+=1; xp+=2*Z[it[0]]['xp']
                    else: break
                v=it[3]*(1+sum(STEPS[s][0] for s in range(l))); t+=3
                sh.append((t+R.uniform(75,180)*SC[it[1]],v,3*Z[it[0]]['xp'])); collect()
            inv=inv[:80]; t+=8
        else:
            q=next((k for k in range(z+1) if z==len(Z)-1 and len(Z)>1 and sum(b[0]==k for b in book)<sum(len(g) for g in Z[k]['items'])),z); hp=Z[q]['hp']; d=cfg['tools'][tool][0]*(1+cfg['eq'])
            t+=cfg['walk']+cfg['hit']*-(-hp//d); crates+=1; xp+=5*Z[z]['xp']
            for _ in range(R.choices([1,2,3],[60,30,10])[0]): add(roll(q))
        if t>=nextc and cfg.get('cont',1):
            nextc+=900; ev0=sum(W[r]*sum(Z[z]['items'][r])/len(Z[z]['items'][r]) for r in range(5))/100
            if money>ev0*3: 
                money-=ev0*3; t+=75
                for _ in range(4): add(roll(z,[20,38,30,11,1]))
    return ev
def rep(cfg,n=40,maxh=60):
    d={}
    for s in range(n):
        for t,k in run(cfg,s,maxh): d.setdefault(k,[]).append(t/3600)
    for k,v in sorted(d.items(),key=lambda a:st.median(a[1])): print(f"{k:7} n={len(v)} med {st.median(v):.2f}h  p10 {sorted(v)[len(v)//10]:.2f} p90 {sorted(v)[len(v)*9//10]:.2f}")

base=dict(zones=[dict(items=V5,hp=100,xp=1)],tools=[(25,0)],xpnew=0,lvl=lambda l:1e9,walk=6,hit=.5,rts=[15]*5,eq=.4)

M=[1,5,22,90,350]
tools=[(25,0),(40,1500),(65,8000),(110,4e4),(180,1.5e5),(300,6e5),(500,2.5e6),(800,9e6),(1300,3e7)]
def plan(L,C,rts): 
    Zs=[dict(items=mk(M[i]),hp=[100,350,1100,3200,9000][i],xp=[1,2,4,7,12][i],lvl=L[i],cost=C[i],book=[0,8,8,8,8][i]) for i in range(5)]
    rep(dict(base,zones=Zs,tools=tools,xpnew=15,rts=rts,lvl=lambda l:60*l),60,80)
print('V5');rep(base,200)
L=[1,6,14,24,35]; C=[0,5e3,7.5e4,8e5,7e6]
print('A');plan(L,C,[15,12,10,8,7])
print('B scrub 15s partout');plan(L,C,[15]*5)
