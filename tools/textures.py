"""Generate three original 1K PNGs using only Python standard library."""
import random, struct, zlib, math, wave, array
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
    patch=int(6*math.sin(x/41)*math.sin(y/67)+4*math.cos((x+y)/23))
    fine=rng.randint(-4,4)
    return 69+n+patch+fine,71+n+patch+fine,73+n+patch+fine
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

def paving(x,y):
    row=y//64
    a=(x+(32 if row%2 else 0))%64
    b=y%64
    if a<3 or b<3:return (94,96,94)
    n=rng.randint(-12,12)
    return (173+n,171+n,157+n)
def glass(x,y):
    a,b=x%128,y%192
    if a<6 or b<7:return (120,131,135)
    if a>123 or b>186:return (47,59,67)
    n=rng.randint(-5,5)+int(9*math.sin((x+y)/160))
    return (52+n,80+n,102+n)
def stone(x,y):
    a=(x+(64 if (y//64)%2 else 0))%128
    b=y%64
    if a<3 or b<3:return (137,107,81)
    n=rng.randint(-11,11)+int(5*math.sin(x/11)*math.cos(y/17))
    return (197+n,157+n,119+n)
def shop(x,y):
    a=x%256
    n=rng.randint(-7,7)
    if y<210:
        col=[(39,89,116),(154,60,36),(48,103,78),(185,131,52)][x//256]
        if 38<a<220 and 82<y<114 and a%19<12:return (230,226,205)
        return tuple(c+n for c in col)
    if a<12 or a>244 or y%80<5:return (116+n,115+n,110+n)
    return (83+n,94+n,99+n)
for name,fn in [('paving',paving),('glass',glass),('stone',stone),('shop',shop)]:write(name,fn)
# Original one-second seamless engine loop (integer-frequency harmonics).
rate=22050
samples=array.array('h')
for i in range(rate):
    t=i/rate
    v=sum(a*math.sin(2*math.pi*f*t) for f,a in [(72,.52),(144,.24),(216,.12),(288,.05),(360,.03)])
    v*=.82+.18*math.sin(2*math.pi*12*t)
    samples.append(int(14000*v))
with wave.open(str(out/'engine.wav'),'wb') as wf:
    wf.setnchannels(1)
    wf.setsampwidth(2)
    wf.setframerate(rate)
    wf.writeframes(samples.tobytes())

# Short two-tone original horn with a fade-in and fade-out.
samples=array.array('h')
for i in range(int(rate*.42)):
    t=i/rate
    envelope=min(1,t/.025,(.42-t)/.045)
    v=.6*math.sin(2*math.pi*430*t)+.32*math.sin(2*math.pi*530*t)
    samples.append(int(15000*max(0,envelope)*v))
with wave.open(str(out/'horn.wav'),'wb') as wf:
    wf.setnchannels(1)
    wf.setsampwidth(2)
    wf.setframerate(rate)
    wf.writeframes(samples.tobytes())
