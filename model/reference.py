"""Direct convolution oracle; no third-party dependencies."""
import argparse
import random
from pathlib import Path

C=(4096,12288,12288,4096)
def direct(x):
    return sum(a*b for a,b in zip(C,x))

def shiftadd(x):
    a=x[0]+x[3]
    b=x[1]+x[2]
    w=a+b+(b<<1)
    assert -(1<<16)<=a<(1<<16) and -(1<<16)<=b<(1<<16)
    assert -(1<<18)<=w<(1<<18)
    return w<<12

def selftest():
    from itertools import product
    edges=(-32768,-32767,-1,0,1,32766,32767)
    cases=list(product(edges,repeat=4))
    rng=random.Random(19)
    cases.extend(tuple(rng.randint(-32768,32767) for _ in range(4)) for _ in range(100000))
    for x in cases:
        assert direct(x)==shiftadd(x),x
        assert -32768<=direct(x)//32768<=32767
    assert [direct([0]*i+[16384]+[0]*(3-i))//32768 for i in range(4)]==[2048,6144,6144,2048]
    print(f"PASS arithmetic: {len(cases)} edge/random cases (Python only)")

def generate(seed,count,path):
    rng=random.Random(seed)
    hist=[0]*4
    pending=None
    rows=[]
    accepted=retired=flushed=stalls=0
    def cycle(r,v,q,s):
        nonlocal pending,hist,accepted,retired,flushed,stalls
        ready=int(not r and (pending is None or q))
        valid=int(not r and pending is not None)
        raw=pending if valid else 0
        rows.append((r,v,q,s,ready,valid,raw//32768,raw))
        if r:
            flushed+=int(pending is not None); hist=[0]*4; pending=None
        else:
            if valid and q:
                retired+=1; pending=None
            if valid and not q:
                stalls+=1
            if v and ready:
                hist=[s]+hist[:3]
                pending=direct(hist); accepted+=1
    cycle(1,0,0,0)
    for s in [16384,0,0,0,0]+[32767]*8+[-32768]*8+[32767,-32768]*8:
        cycle(0,1,1,s)
    cycle(0,0,1,0)
    cycle(0,1,0,12345)
    for _ in range(32): cycle(0,1,0,-12345)
    cycle(1,1,1,-12345)
    cycle(0,0,1,0)
    held=None
    for _ in range(count):
        r=int(rng.random()<.02); q=int(rng.random()<.65)
        if held is None and rng.random()<.8: held=rng.randint(-32768,32767)
        cycle(r,int(held is not None),q,held if held is not None else 0)
        if r or rows[-1][4]: held=None
    if held is not None: cycle(0,1,1,held)
    cycle(0,0,1,0); cycle(0,0,1,0)
    assert pending is None and accepted==retired+flushed
    for a,b in zip(rows,rows[1:]):
        if not a[0] and a[5] and not a[2] and not b[0]:
            assert b[5:] == a[5:],(a,b)
        if not a[0] and a[1] and not a[4] and not b[0]:
            assert b[1] and b[3]==a[3],(a,b)
    path.parent.mkdir(parents=True,exist_ok=True)
    path.write_text("".join(" ".join(map(str,row))+"\n" for row in rows))
    print(f"seed={seed} cycles={len(rows)} accepted={accepted} retired={retired} reset_flushed={flushed} stalled={stalls}")

if __name__=="__main__":
    p=argparse.ArgumentParser()
    p.add_argument("--seed",type=int,default=42)
    p.add_argument("--count",type=int,default=10000)
    p.add_argument("--out",type=Path,default=Path("build/vectors.txt"))
    a=p.parse_args()
    selftest()
    generate(a.seed,a.count,a.out)
