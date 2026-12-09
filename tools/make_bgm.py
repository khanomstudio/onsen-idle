# 仮のBGM（琴の音色の陽音階・約58秒のループ）を作る。 python3 tools/make_bgm.py → /tmp/bgm/main.wav、ffmpeg で ogg にして art/bgm/main.ogg へ
import numpy as np, wave, random
SR=32000; BPM=66; beat=60/BPM; bars=16; L=bars*4*beat; N=int(L*SR)
random.seed(7); np.random.seed(7)
out=np.zeros(N+SR*6)
def ks(freq,dur,amp=0.3,bright=0.5):
    n=int(dur*SR); p=int(SR/freq)
    buf=(np.random.rand(p)*2-1)
    # soften
    for _ in range(2): buf=0.5*(buf+np.roll(buf,1))
    y=np.zeros(n); d=0.996
    for i in range(n):
        y[i]=buf[i%p]
        j=i%p; buf[j]=d*(bright*buf[j]+(1-bright)*0.5*(buf[j]+buf[(j-1)%p]))
    env=np.minimum(1,np.arange(n)/(0.003*SR))
    return y*env*amp
def add(sig,t):
    s=int(t*SR); out[s:s+len(sig)]+=sig[:len(out)-s]
# yo scale on D: D E G A B
base=146.83
deg=[0,2,5,7,9]
def note(i):  # scale index -> freq
    o,k=divmod(i,5); return base*2**((deg[k]+12*o)/12)
# chord roots per 2 bars
prog=[0,3,1,2, 0,3,4,2]   # scale-degree roots
# pad: soft sine drone per 2 bars
t=np.arange(int(2*4*beat*SR))/SR
for b,r in enumerate(prog):
    f1=note(r)/2; f2=f1*1.5
    pad=(np.sin(2*np.pi*f1*t)+0.6*np.sin(2*np.pi*f2*t)+0.3*np.sin(2*np.pi*f1*2*t))*(1+0.05*np.sin(2*np.pi*0.3*t))
    env=np.minimum(1,t/1.5)*np.minimum(1,(t[-1]-t)/1.5+0.0)
    env=np.clip(env,0,1)
    add(pad*env*0.05, b*2*4*beat)
# koto arpeggio & melody
for bar in range(bars):
    r=prog[(bar//2)%len(prog)]
    t0=bar*4*beat
    # arpeggio on beats (sparse)
    pat=[0,2,4,2] if bar%2==0 else [0,4,2,5]
    for k,step in enumerate(pat):
        if random.random()<0.85:
            add(ks(note(r+step),2.5,0.18,0.55), t0+k*beat)
    # melody (upper) every other half-beat sometimes
    if bar%4 in (1,2,3):
        pos=0
        while pos<4:
            if random.random()<0.55:
                i=r+5+random.choice([0,1,2,3,4,-1])
                add(ks(note(i),3.0,0.22,0.65), t0+pos*beat)
            pos+=random.choice([1,1,2,0.5])
# wrap tail
tail=out[N:]; out=out[:N].copy(); out[:len(tail)]+=tail
# simple reverb (feedback delays)
y=out.copy()
for dly,g in [(0.113,0.35),(0.171,0.28),(0.239,0.22),(0.337,0.15)]:
    d=int(dly*SR)
    z=np.roll(out,d)*g
    y+=z
    y+=np.roll(z,d)*g
y=y/np.max(np.abs(y))*0.6
st=np.stack([y, np.roll(y,int(0.012*SR))],1)
with wave.open('/tmp/bgm/main.wav','wb') as w:
    w.setnchannels(2); w.setsampwidth(2); w.setframerate(SR)
    w.writeframes((st*32767).astype(np.int16).tobytes())
print(L)
