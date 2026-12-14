"""Generate three original 1K PNGs using only Python standard library."""
import random, struct, zlib
from pathlib import Path
N=1024
out=Path(__file__).resolve().parent.parent/'assets'
out.mkdir(exist_ok=True)
rng=random.Random(20261214)
def chunk(t,d):
    return struct.pack('>I',len(d))+t+d+struct.pack('>I',zlib.crc32(t+d)&0xffffffff)
def write(name,fn):
    buf=bytearray()
    for y in range(N):
        buf.append(0)
        for x in range(N):
            buf.extend(max(0,min(255,v)) for v in fn(x,y))
    (out/(name+'.png')).write_bytes(b'\x89PNG\r\n\x1a\n'+chunk(b'IHDR',struct.pack('>IIBBBBB',N,N,8,2,0,0,0))+chunk(b'IDAT',zlib.compress(buf,6))+chunk(b'IEND',b''))
def asphalt(x,y):
    n=rng.randint(-17,17)
    return 83+n,85+n,83+n
def ground(x,y):
    n=rng.randint(-23,23)
    return 101+n,116+n,76+n
def facade(x,y):
    a,b=x%256,y%256
    n=rng.randint(-7,7)
    if 47<a<209 and 55<b<195:
        if abs(a-128)<5 or abs(b-125)<4:return 150+n,151+n,139+n
        return 52+n,72+n,78+n
    if 43<a<213 and 51<b<199:return 154+n,151+n,138+n
    if b<9:return 145+n,139+n,126+n
    return 202+n,194+n,174+n
for name,fn in [('asphalt',asphalt),('ground',ground),('facade',facade)]:write(name,fn)
