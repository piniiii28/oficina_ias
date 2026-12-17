"""Música y efectos de la prueba de 5 s, sintetizados, sincronizados con window.EV (events.json) → out/mix.wav"""
import json, os, sys
import numpy as np
import soundfile as sf

LIB = os.environ['LIB']
sys.path.insert(0, os.path.join(LIB, 'core', 'audio'))
import sfx
from sfx import SR, add, t_, env_exp, hp, lp, norm

HERE = os.path.dirname(os.path.abspath(__file__))
E = json.load(open(os.path.join(HERE, 'events.json')))
DUR, EV = E['dur'], E['ev']
at = {e['type']: e['t'] for e in EV}

BEAT = 0.5
music = np.zeros((int(DUR * SR), 2))
foley = np.zeros_like(music)


def midi(m): return 440 * 2 ** ((m - 69) / 12)


def marimba(m, d=.45, v=1.0):
    """barra de madera: fundamental + parcial de 4× (afinado ~3.9) que muere rápido, ataque de mazo"""
    tt = t_(d); f = midi(m)
    x = np.sin(2 * np.pi * f * tt) * env_exp(d, .16) + .35 * np.sin(2 * np.pi * f * 3.93 * tt) * env_exp(d, .025)
    x += hp(sfx.noise(d), 3000) * env_exp(d, .002) * .15
    return norm(x) * v


def bass(m, d=.42, v=1.0):
    """bajo con 2.º y 3.er armónico, para que se oiga en altavoces pequeños"""
    tt = t_(d); f = midi(m)
    x = sum(a * np.sin(2 * np.pi * f * k * tt) for k, a in [(1, 1), (2, .45), (3, .2)])
    e = np.minimum(1, tt / .005) * env_exp(d, .22)
    return norm(lp(x * e, 1800)) * v


def kick(v=1.0):
    """bombo de fieltro: seco, sin reverb"""
    return sfx.thump(v, f=62)


# —— Pulso: A (0–1.5) y C (2.0–4.5); B (1.5–2.0) en silencio ——
beats = [i * BEAT for i in range(int(DUR / BEAT))]
for b in beats:
    if b < at['leave'] or at['pull'] <= b < at['stop']:
        add(music, kick(.9 if b != at['hit'] else 1.2), b, .55)

# marimba en corcheas, pentatónica de do menor; un instrumento más en C (el bajo)
PENTA = [72, 75, 77, 79, 82, 84]
pat_a = [0, 2, 1, 3, 2, 4]                         # 0–1.5 s, sube con los puestos
pat_c = [5, 3, 4, 2, 3, 1, 2, 0]                    # 2.0–4.0 s, baja hacia el final
for i, k in enumerate(pat_a):
    add(music, marimba(PENTA[k], v=.8), i * .25, .28, pan=-.25 + .1 * (i % 3))
for i, k in enumerate(pat_c):
    add(music, marimba(PENTA[k], v=.8), at['pull'] + i * .25, .28, pan=.2 - .1 * (i % 3))
for i, m in enumerate([48, 48, 51, 46]):            # do, do, mi♭, si♭ (sin notas por debajo de MIDI 46)
    add(music, bass(m), at['pull'] + i * BEAT, .32)
# golpe final: acorde de marimba
for m in (60, 67, 72, 75):
    add(music, marimba(m, d=.5, v=.9), at['hit'], .2)

# —— Foley de imprenta: seco y cercano ——
add(foley, kick(1.1), at['thump'], .5)                                         # el Cerebro encaja
for e in EV:
    if e['type'] == 'clack':                                                  # un tipo por puesto
        add(foley, sfx.clack(1.0 + .04 * (e['i'] % 4)), e['t'], .22, pan=max(-.6, min(.6, e['pan'])))
    if e['type'] == 'paper':                                                  # barrido de papel por planta
        add(foley, hp(sfx.whoosh(.18), 1500), e['t'] - .05, .12, pan=.4)
add(foley, lp(sfx.whoosh(1.0), 2500), at['pull'], .18, pan=.3)                # la cámara se aleja

# —— Casi silencio de 1.5 a 2.0 s: se cortan las colas de la base (rampa de 20 ms); solo queda el Cerebro ——
a, b, r = int(at['leave'] * SR), int(at['pull'] * SR), int(.02 * SR)
for buf in (music, foley):
    buf[a:a + r] *= np.linspace(1, 0, r)[:, None]; buf[a + r:b] = 0

# —— La excepción: lo único que «canta», un seno que sube con el Cerebro (cruza el corte B → C) ——
d = at['roof'] - at['leave'] + .25; tt = t_(d)
f = np.where(tt < at['roof'] - at['leave'], 660 + 660 * tt / (at['roof'] - at['leave']), 1320)
glide = np.sin(2 * np.pi * np.cumsum(f) / SR) * np.minimum(1, tt / .03) * np.clip((d - tt) / .25, 0, 1)
add(music, glide, at['leave'], .09, pan=.35)

# —— Parada seca en 4.5 s (10 ms de rampa para no hacer clic) ——
mix = sfx.compress(music[:, 0] + foley[:, 0]), sfx.compress(music[:, 1] + foley[:, 1])
mix = np.stack(mix, 1)
s = int(at['stop'] * SR); r = int(.01 * SR)
mix[s:s + r] *= np.linspace(1, 0, r)[:, None]; mix[s + r:] = 0
# Las colas de los sonidos de antes de 4.5 se cortan con la parada; el silencio es intencional.
mix = np.stack([sfx.limit(mix[:, 0]), sfx.limit(mix[:, 1])], 1)

os.makedirs(os.path.join(HERE, 'out'), exist_ok=True)
sf.write(os.path.join(HERE, 'out', 'mix.wav'), mix.astype(np.float32), SR, subtype='FLOAT')
print('out/mix.wav', f'{len(mix) / SR:.3f} s')
