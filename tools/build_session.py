"""Render original dry multisamples. Rebuild with python -B tools/build_session.py."""
from pathlib import Path
import wave
import numpy as np

OUT = Path(__file__).resolve().parents[1] / "game/assets/session"
OUT.mkdir(exist_ok=True)
SR = 32000
TAU = 2*np.pi
rng = np.random.default_rng(6212)


def render(name, y, peak=.68):
    y -= y.mean()
    y[-256:] *= np.linspace(1, 0, 256)
    y = np.tanh(y * 1.15 / np.max(np.abs(y)))
    pcm = np.round(y * peak * 32767).astype('<i2')
    with wave.open(str(OUT / (name + '.wav')), 'wb') as f:
        f.setparams((1, 2, SR, 0, 'NONE', ''))
        f.writeframes(pcm)


def noise(t, low, high):
    f = np.fft.rfftfreq(len(t), 1/SR)
    spec = np.fft.rfft(rng.normal(size=len(t)))
    n = np.fft.irfft(spec*(1-np.exp(-(f/low)**4))*np.exp(-(f/high)**4), len(t))
    return n/n.std()


for kind, notes in [('bass', range(28,73,6)), ('piano', range(21,109,6)), ('synth', range(36,97,6))]:
    for note in notes:
        hz = 440*2**((note-69)/12)
        t = np.arange(4*SR)/SR
        phase = TAU*hz*t
        y = np.zeros_like(t)
        if kind == 'bass':
            for h in range(1, min(36,int(14000/hz))):
                amplitude = np.sin(.23*np.pi*h)*np.sin(.12*np.pi*h)/h**1.36
                y += amplitude*np.sin(h*phase*(1+.000012*h*h)+.085*h*(1-np.exp(-38*t)))*np.exp(-(.93+h*.31)*t)
            y += .045*noise(t,480,3500)*np.exp(-145*t)
        elif kind == 'piano':
            for h,amp in enumerate([1,.42,.24,.085,.045,.061,.034,.016,.011],1):
                if h*hz > 14300:
                    break
                p = h*phase*np.sqrt(1+.00013*(h*h-1))
                y += amp*(np.sin(p)+.28*np.sin(p*1.00098))*np.exp(-t*(.74+hz/1200+.15*h*h))
            y += .041*noise(t,220,2900)*np.exp(-93*t)
        else:
            y = (np.sin(phase+1.22*np.exp(-2.4*t)*np.sin(phase*2))+.33*np.sin(phase*.997)+.18*np.sin(phase*.5))*np.exp(-.64*t)
        render(f'{kind}_{note}', y*(1-np.exp(-t*(100 if kind=='synth' else 410))))

for i,(hz,tail) in enumerate([(51,.23),(185,.16),(132,.255),(89,.34),(6800,.038),(6300,.33),(4300,.63),(3100,.8)]):
    t = np.arange(round(SR*min(3,tail*8)))/SR
    if i<4:
        p = TAU*hz*(t+(.024 if i==0 else .006)*(1-np.exp(-90*t)))
        y = (np.sin(p)+.31*np.sin(p*1.54)*np.exp(-20*t)+.21*np.sin(p*2.18))*np.exp(-t/tail)
        y += .22*noise(t,440,5200)*np.exp(-230*t)
        if i==1:
            y += .7*noise(t,850,10500)*np.exp(-9*t)
    else:
        y = noise(t,hz*.69,14600)
        for f in rng.uniform(hz*.46,13200,62):
            y += .119*np.sin(TAU*f*t)*np.exp(-t*rng.uniform(.1,4))
        if i==6:
            y += 1.2*np.sin(TAU*2540*t)*np.exp(-7*t)
        y *= np.exp(-t/tail)
    render('kit_'+str(i),y*(1-np.exp(-t*3700)),.85 if i<4 else .52)
