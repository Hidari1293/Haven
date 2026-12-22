"""Generate Haven's original loopable outdoor ambience fixtures."""

from array import array
from math import cos, exp, pi, sin, sqrt, tau, tanh
from pathlib import Path
from random import Random
import wave


RATE = 16000
DURATION = 9
ASSETS = Path(__file__).resolve().parents[1] / 'game' / 'assets'
OUTDOOR_RATE = 24000


def render(name, noise_gain, smoothing, choir, shore):
    random = Random(244 + len(name))
    wind = 0.0
    samples = array('h')
    for index in range(RATE * DURATION):
        time = index / RATE
        wind += (random.uniform(-1.0, 1.0) - wind) * smoothing
        tide = (0.65 + 0.35 * sin(2 * pi * time / 3.0)) if shore else 0.9
        sound = wind * noise_gain * tide
        for start, frequency in choir:
            elapsed = time - start
            if 0.0 < elapsed < 0.31:
                envelope = min(1, elapsed * 77) * exp(-7.5 * elapsed) * min(1, (0.31 - elapsed) * 24)
                sound += envelope * 0.032 * sin(2 * pi * (frequency + 310 * elapsed) * elapsed)
        fade = min(1.0, time * 6, (DURATION - time) * 6)
        samples.append(int(max(-1.0, min(1.0, sound * fade)) * 32767))
    with wave.open(str(ASSETS / (name + '.wav')), 'wb') as file:
        file.setparams((1, 2, RATE, 0, 'NONE', 'not compressed'))
        file.writeframes(samples.tobytes())


def turbulence(rng, seconds, period):
    """Smooth a random wind / traffic envelope between independent knots."""
    span = round(period * OUTDOOR_RATE)
    left = rng.random()
    for start in range(0, seconds * OUTDOOR_RATE, span):
        right = rng.random()
        for index in range(min(span, seconds * OUTDOOR_RATE - start)):
            t = index / span
            yield left + (right - left) * (t * t * (3 - 2 * t))
        left = right


def outdoor_bed(rng, seconds, kind):
    """Band-limit the wind, distant tyre wash and scattered hiss of a shower."""
    bed = array('f')
    slow = rumble = road = splash = 0.0
    gusts = turbulence(rng, seconds, 3.6)
    ripples = turbulence(rng, seconds, 0.74)
    for gust, ripple in zip(gusts, ripples):
        noise = rng.uniform(-1, 1)
        slow += 0.013 * (noise - slow)
        rumble += 0.039 * (noise - rumble)
        road += 0.17 * (noise - road)
        splash += 0.65 * (noise - splash)
        bass = rumble - slow
        mid = road - rumble
        air = splash - road
        if kind == 'traffic':
            pressure = (1.7 * bass + 0.18 * mid + 0.012 * air) * (0.8 + 0.4 * gust)
        elif kind == 'wind':
            pressure = (bass + 0.14 * mid + 0.01 * air) * (0.39 + gust + 0.12 * ripple)
        else:
            pressure = (0.29 * bass + 0.21 * mid + 0.105 * air) * (0.6 + 0.32 * gust + 0.12 * ripple)
        bed.append(pressure)
    return bed


def traffic(rng, seconds):
    bed = outdoor_bed(rng, seconds, 'traffic')
    # Each pass has a low engine wash and a shorter tyre splash on the road.
    for _ in range(round(seconds * 0.63)):
        centre = rng.uniform(-2, seconds + 2)
        width = rng.uniform(0.30, 1.35)
        gain = rng.uniform(0.35, 1.8)
        engine = tyre = 0.0
        for index in range(max(0, round((centre - 5) * OUTDOOR_RATE)),
                           min(len(bed), round((centre + 5) * OUTDOOR_RATE))):
            offset = (index / OUTDOOR_RATE - centre) / width
            near = 1 / (1 + offset * offset)
            noise = rng.uniform(-1, 1)
            engine += (0.028 + 0.029 * near) * (noise - engine)
            tyre += (0.18 + 0.32 * near) * (noise - tyre)
            bed[index] += gain * near * (0.48 * engine + 0.12 * near * (tyre - engine))
    return bed


def rain(rng, seconds, pane):
    """Sparse drops on glass and denser, softer splatter outside the apartment."""
    bed = array('f', [0]) * (seconds * OUTDOOR_RATE) if pane else outdoor_bed(rng, seconds, 'rain')
    start = 0.0
    while True:
        start += rng.expovariate(9 if pane else 125)
        if start >= seconds:
            return bed
        # A heavy drop can break up into softer impacts 13-85 ms later.
        size = rng.random() ** 2
        amplitude = (0.17 + 0.83 * size) * (1 if pane else 0.40)
        for fragment in range(1 + (rng.randrange(1, 4) if rng.random() < 0.34 else 0)):
            onset = start + (rng.uniform(0.013, 0.085) if fragment else 0)
            decay = rng.uniform(0.006, 0.010) + 0.004 * size
            resonance = rng.uniform(540, 1970) * (1 - 0.45 * size)
            damping = rng.uniform(0.13, 0.39)
            spray = rng.uniform(2000, 6300) * (1 - 0.36 * size)
            wet = 0.055 + rng.random() ** 3 * (0.088 if pane else 0.46)
            damped = 0.0
            first = round(onset * OUTDOOR_RATE)
            for frame in range(first, min(len(bed), first + round(6 * decay * OUTDOOR_RATE))):
                t = (frame - first) / OUTDOOR_RATE
                damped += damping * (rng.uniform(-1, 1) - damped)
                envelope = min(1, t * 2000) * exp(-t / decay)
                # Short, heavily damped glass vibration under the impact noise.
                impact = damped * (1.1 if pane else 0.8)
                if pane:
                    phase = tau * resonance * t
                    impact += 0.17 * (sin(phase) + 0.66 * sin(phase * 1.53)) * exp(-135 * t)
                # Air entrained by a splash makes a short rising bubble transient.
                impact += wet * sin(tau * spray * t * (1 + 11 * t)) * exp(-220 * t)
                bed[frame] += amplitude * envelope * impact
            amplitude *= 0.48


def save_loop(name, samples, target_db):
    """Crossfade a full extra second into the head without a periodic silence."""
    n = len(samples) - OUTDOOR_RATE
    for index in range(OUTDOOR_RATE):
        phase = index / OUTDOOR_RATE * 0.5 * pi
        samples[index] = samples[n + index] * cos(phase) + samples[index] * sin(phase)
    del samples[n:]
    # Rotate to a quiet crossing so starting or wrapping a compressed clip
    # does not land in the attack of a drop.
    cut = min(range(1, OUTDOOR_RATE), key=lambda i: abs(samples[i - 1]) + abs(samples[i]))
    samples = samples[cut:] + samples[:cut]
    mean = sum(samples) / n
    rms = sqrt(sum((value - mean) ** 2 for value in samples) / n)
    gain = 10 ** (target_db / 20) / rms
    pcm = array('h', (round(32767 * 0.85 * tanh((v - mean) * gain / 0.85)) for v in samples))
    with wave.open(str(ASSETS / (name + '.wav')), 'wb') as file:
        file.setparams((1, 2, OUTDOOR_RATE, 0, 'NONE', 'not compressed'))
        file.writeframes(pcm.tobytes())


def sliding_window(opening):
    """Gasket release, uneven rail friction, short damped stop in the jamb."""
    rng = Random(167 if opening else 313)
    contacts = [(0.007, 0.62, 0.015), (0.041, 0.27, 0.011), (0.554, 0.51, 0.023)]
    if not opening:
        contacts = [(0.008, 0.29, 0.014), (0.548, 0.77, 0.028), (0.582, 0.32, 0.011)]
    pcm = array('h')
    rail = seal = frame = 0.0
    for i in range(round(OUTDOOR_RATE * 0.72)):
        t = i / OUTDOOR_RATE
        noise = rng.uniform(-1, 1)
        frame += 0.048 * (noise - frame)
        rail += 0.19 * (noise - rail)
        seal += 0.59 * (noise - seal)
        velocity = sin(pi * min(1, t / 0.56))
        sound = velocity * (0.29 * frame + 0.082 * rail + 0.024 * seal)
        for start, pressure, decay in contacts:
            age = t - start
            if age > 0:
                edge = min(1, age * 1300) * pressure
                sound += edge * (1.6 * frame + 0.36 * rail) * exp(-age / decay)
                sound += edge * 0.48 * seal * exp(-age / 0.004)
        pcm.append(round(32767 * tanh(sound)))
    with wave.open(str(ASSETS / ('window_open.wav' if opening else 'window_close.wav')), 'wb') as file:
        file.setparams((1, 2, OUTDOOR_RATE, 0, 'NONE', 'not compressed'))
        file.writeframes(pcm.tobytes())


if __name__ == '__main__':
    render('woodland_ambience', 0.37, 0.046, [(0.9, 1130), (1.23, 1335), (3.72, 1620), (5.9, 1210), (6.25, 1420)], False)
    render('lakeside_ambience', 0.59, 0.068, [(0.8, 1500), (3.65, 1420), (6.7, 1600)], True)
    # Unequal loop lengths and independent seeds keep the layers out of step.
    save_loop('city_at_night', traffic(Random(3189), 30), -24)
    save_loop('rain_ambience', rain(Random(901), 24, False), -23)
    save_loop('window_patter', rain(Random(5048), 32, True), -29)
    save_loop('weather_wind', outdoor_bed(Random(374), 20, 'wind'), -28)
    sliding_window(True)
    sliding_window(False)
