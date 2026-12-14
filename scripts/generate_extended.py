"""Independent direct-convolution oracle for board ROM and stress streams."""
import argparse, hashlib, random
from pathlib import Path

DIRECTED=[16384,0,0,0,0]+[32767]*8+[-32768]*8+[32767 if i%2==0 else -32768 for i in range(16)]+[0]*8
def expected(xs):
    h=[0]*4
    for x in xs:
        h=[x]+h[:3]
        raw=sum(c*s for c,s in zip((4096,12288,12288,4096),h))
        assert raw%4096==0 and -32768<=raw//32768<=32767
        yield x,raw

def board_rom():
    xs=DIRECTED.copy()
    state=0x1badb002
    while len(xs)<4096:
        state=(state*1664525+1013904223)&0xffffffff
        x=state>>16
        xs.append(x if x<32768 else x-65536)
    return "".join(f"{((x&65535)<<19)|((raw//4096)&((1<<19)-1)):09x}\n" for x,raw in expected(xs)).encode()

def stress():
    path=Path("build/stress.hex")
    path.parent.mkdir(exist_ok=True)
    with path.open("w") as f:
        for epoch in range(25):
            rng=random.Random(20261214+epoch)
            xs=DIRECTED+[rng.randint(-32768,32767) for _ in range(4096-len(DIRECTED))]
            for x,raw in expected(xs):
                f.write(f"{((x&65535)<<34)|(raw&((1<<34)-1)):013x}\n")
    print("Generated 102400 oracle samples across 25 independently seeded reset epochs")

if __name__=="__main__":
    p=argparse.ArgumentParser()
    p.add_argument("--check",action="store_true")
    p.add_argument("--stress",action="store_true")
    a=p.parse_args()
    data=board_rom()
    path=Path("fpga/vectors/golden4096.hex")
    if a.check:
        assert path.read_bytes()==data,"Extended ROM drift"
    else:
        path.write_bytes(data)
    print("4096-word 35-bit board ROM SHA256",hashlib.sha256(data).hexdigest())
    if a.stress: stress()
