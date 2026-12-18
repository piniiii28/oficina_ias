"""Música y efectos del anuncio de 15 s, sintetizados → out/mix.wav
Tiempos del montaje (los mismos que build.sh): fundido perro→gato en 4.833 s, fundido al cierre en 9.6 s."""
import json, os, sys
import numpy as np
import soundfile as sf

LIB = os.environ['LIB']
sys.path.insert(0, os.path.join(LIB, 'core', 'audio'))
import sfx
from sfx import SR, add, t_, env_exp, hp, lp, norm

HERE = os.path.dirname(os.path.abspath(__file__))
DUR = 15.0
X1, X2 = 4.833, 9.6                         # fundidos
CIERRE = json.load(open(os.path.join(HERE, 'events.json')))['ev']
BEAT = 0.5                                  # 120 bpm; compás de 4 = 2 s

music = np.zeros((int(DUR * SR), 2)); fx = np.zeros_like(music)


def hz(m): return 440 * 2 ** ((m - 69) / 12)


def marimba(m, d=.5, v=1.0):
    tt = t_(d); f = hz(m)
    x = np.sin(2 * np.pi * f * tt) * env_exp(d, .18) + .3 * np.sin(2 * np.pi * f * 3.93 * tt) * env_exp(d, .03)
    return norm(x + hp(sfx.noise(d), 3000) * env_exp(d, .002) * .12) * v


def bell(m, d=1.2, v=1.0):
    tt = t_(d); f = hz(m)
    x = sum(a * np.sin(2 * np.pi * f * k * tt) * env_exp(d, tau) for k, a, tau in [(1, 1, .5), (2.76, .35, .2), (5.4, .15, .08)])
    return norm(x) * v


def bass(m, d=.9, v=1.0):
    tt = t_(d); f = hz(m)
    x = sum(a * np.sin(2 * np.pi * f * k * tt) for k, a in [(1, 1), (2, .5), (3, .22)])
    return norm(lp(x * np.minimum(1, tt / .006) * env_exp(d, .35), 1600)) * v


def shaker(v=1.0):
    d = .07; return norm(hp(sfx.noise(d), 5000) * np.sin(np.pi * t_(d) / d) ** 2) * v


# Progresión Fa – Do – Rem – Si♭ (I–V–vi–IV), un acorde por compás, 7.5 compases
CHORDS = [(53, [65, 69, 72]), (48, [60, 64, 67]), (50, [62, 65, 69]), (46, [58, 62, 65])]
# melodía en pentatónica de Fa mayor, corcheas con silencios (None)
MEL = [[77, None, 79, 81, None, 81, 79, 77], [76, None, 72, None, 74, 76, None, None],
       [74, None, 77, 81, None, 79, 77, None], [74, 77, None, 74, 72, None, None, None]]
end_music = 14.5
for bar in range(8):
    t0 = bar * 2.0
    if t0 >= end_music: break
    root, chord = CHORDS[bar % 4]
    add(music, bass(root), t0, .30); add(music, bass(root), t0 + 1.0, .22)
    for b in range(4):                                          # bombo suave en 1 y 3, palmada en 2 y 4
        tb = t0 + b * BEAT
        if tb >= end_music: break
        add(music, sfx.thump(1, f=58) if b % 2 == 0 else hp(sfx.step(1), 900), tb, .32 if b % 2 == 0 else .12)
    for i in range(8):                                          # shaker en corcheas
        ts = t0 + i * .25
        if ts < end_music: add(music, shaker(), ts, .05 if i % 2 else .03, pan=.4)
    for i, m in enumerate(MEL[bar % 4]):                        # marimba
        tm = t0 + i * .25
        if m and tm < end_music: add(music, marimba(m), tm, .26, pan=-.2)
    for m in chord:                                             # acorde suave de campanas al inicio del compás
        add(music, bell(m + 12, d=1.6), t0, .035, pan=.25)

# final: acorde de campanas en 14.0 y fundido de salida
for m in (65, 69, 72, 77):
    add(music, bell(m + 12, d=1.5), 14.0, .09)

# —— Efectos ——
add(fx, lp(sfx.whoosh(.7), 4000), X1 - .25, .16, pan=-.3)     # paso del perro al gato
add(fx, lp(sfx.whoosh(.7), 4000), X2 - .3, .16, pan=.3)       # paso al cierre
add(fx, sfx.ding(), X2 + .3, .10)                              # destello al entrar el título
for e in CIERRE:                                               # un «pop» por cada elemento del cierre
    add(fx, sfx.pop(), X2 + e['t'], .07, pan=-.3 + .12 * e['i'])

mix = music + fx
f0, f1 = int(14.4 * SR), int(DUR * SR)                          # fundido de salida
mix[f0:f1] *= np.linspace(1, 0, f1 - f0)[:, None] ** 1.5
r = int(.015 * SR); mix[:r] *= np.linspace(0, 1, r)[:, None]          # entrada de 15 ms: el AAC rebota con un golpe en la primera muestra
mix = np.stack([sfx.compress(mix[:, c]) for c in (0, 1)], 1)
# picos a 1.0 y limitador a −4.4 dB: deja la mezcla con poca distancia pico–promedio, para que la
# normalización a −14 LUFS sea una ganancia lineal y el pico real quede por debajo de −1 dB
mix /= np.abs(mix).max()
mix = np.stack([sfx.limit(mix[:, c], ceil=.6) for c in (0, 1)], 1)
os.makedirs(os.path.join(HERE, 'out'), exist_ok=True)
sf.write(os.path.join(HERE, 'out', 'mix.wav'), mix.astype(np.float32), SR, subtype='FLOAT')
print('out/mix.wav', f'{len(mix) / SR:.3f} s')
