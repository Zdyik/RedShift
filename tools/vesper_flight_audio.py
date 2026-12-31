"""Bake two seamless 12-second mono mechanical loops for Vesper.
Run from the workspace root. All periodic components have whole cycle counts.
"""
from array import array
from math import exp, sin, tau
from pathlib import Path
from random import Random
import wave

RATE = 22050
SECONDS = 12
N = SECONDS * RATE


def airflow(rng, frequency):
    # Wrap the noise buffer before the first output sample to settle the poles.
    raw = [rng.uniform(-1, 1) for _ in range(N)]
    alpha = 1 - exp(-tau * frequency / RATE)
    value = 0
    for i in range(-4096, N):
        value += alpha * (raw[i] - value)
        if i >= 0:
            raw[i] = value
    return raw


def motor(ship):
    rng = Random(4593 + ship)
    low, mid, high, hiss = [airflow(rng, hz) for hz in (97, 420, 1240, 3600)]
    out = []
    for i in range(N):
        t = tau * i / N
        wander = .019*sin(3*t)+.011*sin(7*t)+.007*sin(13*t)
        if ship:
            # Four slightly asynchronous electric pods and one aft prop.
            pod = 655*t + 3*wander
            aft = 545*t - 6*wander
            tone = (.11*sin(pod) + .09*sin(656*t + .5*sin(7*t)) + .075*sin(654*t)
                    + .03*sin(657*t) + .07*sin(2*pod) + .033*sin(3*pod)
                    + .105*sin(aft) + .061*sin(2*aft) + .025*sin(5*aft))
            air = .73*low[i] + .18*mid[i] + .045*high[i]
            out.append(tone + air * (.8+.19*sin(aft)+.09*sin(2*pod)))
        else:
            # Five pulses per main shaft revolution. The returning blade
            # has a quieter pressure lobe, followed by turbulent broadband air.
            shaft = 58*t + wander
            blade = 5*shaft
            tail = 1120*t + .22*sin(9*t) + 6*wander
            x = (blade + tau/2) % tau - tau/2
            pulse = exp(-x*x*3.7)
            chop = pulse * (.76 + .15*sin(shaft) + .08*sin(2*shaft+1.3))
            air = .88*low[i] + .39*mid[i] + .18*high[i] + .076*hiss[i]
            turbine = .016*sin(8720*t + 14*sin(4*t)) + .018*sin(5344*t+6*sin(9*t))
            out.append(2.9*x*chop + air * (.58+1.4*chop) + .104*sin(tail)
                       + .041*sin(2*tail) + .012*sin(4*tail) + turbine
                       + .086*sin(2*blade+.3)+.061*sin(3*blade))
    scale = 29500 / max(map(abs, out))
    pcm = array('h', (round(x*scale) for x in out))
    path = Path('game/audio') / ('vesper_airship.wav' if ship else 'vesper_rotor.wav')
    with wave.open(str(path), 'wb') as f:
        f.setparams((1, 2, RATE, N, 'NONE', 'not compressed'))
        f.writeframes(pcm.tobytes())
    print(path, 'rms', round((sum(x*x for x in pcm)/N)**.5/32768, 4))


if __name__ == '__main__':
    motor(False)
    motor(True)
