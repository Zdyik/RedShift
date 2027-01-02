"""Original ambience. Bake from the repository root using stock Python 3."""
from array import array
from math import exp, sin, sqrt, tau, tanh
from pathlib import Path
from random import Random
import wave

RATE = 22050
rng = Random(32580)


def band(n, low, high):
    # Settle the filters on the end of each noise bed so the seam wraps.
    noise = [rng.uniform(-1., 1.) for _ in range(n)]
    a, b = (1. - exp(-tau * f / RATE) for f in (low, high))
    slow = fast = 0.
    for i in range(-4096, n):
        fast += b * (noise[i] - fast)
        slow += a * (fast - slow)
        if i >= 0:
            noise[i] = fast - slow
    return noise


def rain(n, sheet):
    low = band(n, 125 if sheet else 450, 1100)
    air = band(n, 970, 4500)
    for i in range(n):
        t = tau * i / n
        low[i] = (low[i] + (.29 if sheet else .42) * air[i]) * (
            .94 + .08 * sin(3*t) + .04 * sin(13*t) + .03 * sin(29*t))
    # Near drops on different materials, each with a short resonant cavity
    # and an aperiodic attack. Carry tails into the start of the loop.
    for _ in range(int(n / RATE * (380 if sheet else 72))):
        pos = rng.randrange(n)
        hz = rng.uniform(600, 4600)
        level = rng.uniform(.15, .84) * (.49 if sheet else 1.)
        duration = rng.randint(66, 390)
        for j in range(duration):
            u = j / duration
            sample = .5*sin(tau*hz*j*(1.+.14*u)/RATE) + rng.uniform(-1., 1.)
            low[(pos+j) % n] += level * sample * (1.-u)**4
    return low


def squall(n):
    low, mist = band(n, 40, 235), band(n, 160, 710)
    return [(x + .23*y) * (1. + .16*sin(tau*3*i/n) + .11*sin(tau*7*i/n))
            for i, (x, y) in enumerate(zip(low, mist))]


def roll(n, near):
    bass, body, tearing = band(n, 32, 95), band(n, 65, 240), band(n, 240, 2400)
    signal = [0.] * n
    # Successive sections of the channel arrive at different times.
    for k, start in enumerate([0, .057, .215, .78, 1.36, 2.34, 3.19, 4.12]):
        delay = int((start + (.0 if k == 0 else rng.random()*.096)) * RATE)
        fade = .42 + .14*k if near else .87 + .1*k
        level = (1. if k != 2 else 1.37) * exp(-.17*k)
        for i in range(delay, n):
            t = (i-delay) / RATE
            pulse = level * (1.-exp(-t*(154 if near else 29))) * exp(-t/fade)
            crack = (.62 if near else .055)*exp(-t*15.-.86*k)
            signal[i] += pulse * (bass[i] + .42*body[i] + crack*tearing[i])
    return [tanh(x*2.8)*min(1., (n-i-1)/RATE) for i, x in enumerate(signal)]


def impacts(seconds, surface):
    """One stereo point per hit. Wrap the entire decay across the loop seam."""
    seed, density, low, high, decay = {
        'paving': (31571, 165, 750, 2350, .0048),
        'film': (72491, 96, 840, 2160, .0042),
        'canopy': (50657, 125, 370, 1000, .019),
    }[surface]
    random = Random(seed)
    n = RATE * seconds
    channels = [[0.] * n, [0.] * n]
    for _ in range(seconds * density):
        start = random.randrange(n)
        pan = random.uniform(-.89, .89)
        left, right = (sqrt(.5*(1. + p)) for p in (-pan, pan))
        delay = round(.00051 * RATE * pan)
        size = random.random()
        hz = low + (high-low)*(1.-size)
        power = random.uniform(.3, 1.)*(.25 + .75*size)
        lifetime = decay * random.uniform(.71, 1.34)
        if surface == 'film':
            # A second much smaller spray follows some impacts. Pitch rises
            # as a small entrained bubble contracts in a shallow puddle.
            count = 1 + int(random.random() < .65)
            body, grit, bend = .33, 1.23, .13
        elif surface == 'canopy':
            # Two damped panel modes over a very narrow attack.
            count = 1
            body, grit, bend = .085, 1., -.006
        else:
            count = 1
            body, grit, bend = .11, 1.4, -.038
        for k in range(count):
            if k:
                start += random.randint(125, 566)
                hz *= 1.67
                power *= .41
                lifetime *= .68
            fall = exp(-1./(RATE*lifetime))
            amp = power
            early = 1.
            lp = slow = 0.
            for i in range(round(4.3*lifetime*RATE)):
                phase = tau*hz*i/RATE
                lp += .65*(random.uniform(-1., 1.)-lp)
                slow += .26*(lp-slow)
                ring = sin(phase*(1.+bend*i/(RATE*lifetime)))
                if surface == 'canopy':
                    ring += .81*sin(phase*2.67)*early
                    hiss = slow + .72*lp*early**4
                else:
                    hiss = (lp - .58*slow)*early
                value = amp * min(1., i*.23) * (body*ring + grit*hiss)
                channels[0][(start+i+delay) % n] += value * left
                channels[1][(start+i) % n] += value * right
                amp *= fall
                early *= .995
    return channels


def write(name, channels):
    n = len(channels[0])
    gain = 29500. / max(max(map(abs, c)) for c in channels)
    pcm = array('h', (round(x*gain) for row in zip(*channels) for x in row))
    path = Path('game/audio') / ('weather_' + name + '.wav')
    with wave.open(str(path), 'wb') as f:
        f.setparams((len(channels), 2, RATE, n, 'NONE', 'not compressed'))
        f.writeframes(pcm.tobytes())
    print(path, 'rms', round((sum(x*x for x in pcm)/len(pcm))**.5/32768, 4))


def bake(name, seconds, voice, stereo=True):
    write(name, [voice(seconds * RATE) for _ in range(2 if stereo else 1)])


def bake_impacts():
    for name, seconds in [('paving', 7), ('film', 9), ('canopy', 10)]:
        write(name, impacts(seconds, name))


if __name__ == '__main__':
    bake('drops', 11, lambda n: rain(n, False))
    bake('sheets', 13, lambda n: rain(n, True))
    bake('gust', 9, squall)
    bake('close', 7, lambda n: roll(n, True), False)
    bake('distant', 8, lambda n: roll(n, False), False)
    bake_impacts()
