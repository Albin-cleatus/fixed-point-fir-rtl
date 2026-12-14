"""Generate reproducible 256-word golden ROM. Independent integer convolution."""
from pathlib import Path
import argparse,hashlib
def generate():
    xs=[16384,0,0,0,0]+[32767]*8+[-32768]*8+[32767 if i%2==0 else -32768 for i in range(16)]+[0]*8
    state=0x1badb002
    while len(xs)<256:
        state=(state*1664525+1013904223)&0xffffffff
        x=state>>16
        xs.append(x if x<32768 else x-65536)
    hist=[0]*4
    rows=[]
    for x in xs:
        hist=[x]+hist[:3]
        raw=sum(a*b for a,b in zip(hist,(4096,12288,12288,4096)))
        assert -32768<=raw//32768<=32767
        rows.append(f"{((x&65535)<<34)|(raw&((1<<34)-1)):013x}")
    return ("\n".join(rows)+"\n").encode("ascii")
if __name__=="__main__":
    p=argparse.ArgumentParser()
    p.add_argument("--check",action="store_true")
    a=p.parse_args()
    path=Path("fpga/vectors/golden.hex")
    data=generate()
    if a.check:
        assert path.read_bytes()==data,"Golden ROM drift"
    else:
        path.write_bytes(data)
    print("Golden ROM 256 vectors SHA256",hashlib.sha256(data).hexdigest())
