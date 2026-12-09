#!/usr/bin/env python3
"""스노우 루프 레이스 배경음악 3곡을 코드로 직접 합성해요 (샘플·외부 음원 없음, 멜로디도 새로 지은 곡).

    python3 tools/make_bgm.py out_dir

만들어지는 파일 (Roblox에 올릴 수 있는 .ogg, 44.1kHz 스테레오, 끊김 없이 반복되게 끝과 처음을 이어 붙였어요):
    SnowRoofRace-로비.ogg   100 BPM, 오르골 + 따뜻한 현악 패드 + 썰매 방울 (약 58초)
    SnowRoofRace-레이스.ogg 160 BPM, 글로켄슈필 멜로디 + 베이스 + 브라스 + 드럼 + 썰매 방울 (약 96초)
    SnowRoofRace-하늘길.ogg 140 BPM, 반짝이는 아르페지오 + 합창 패드 (약 41초)
"""
import os
import subprocess
import sys

import numpy as np
from scipy.signal import fftconvolve, lfilter, butter

SR = 44100
rng = np.random.default_rng(7)


def midi(m):
    return 440.0 * 2 ** ((m - 69) / 12)


def env_adsr(n, a, d, s, r, sr=SR):
    a, d, r = int(a * sr), int(d * sr), int(r * sr)
    sus = max(0, n - a - d)
    e = np.concatenate([
        np.linspace(0, 1, max(a, 1)),
        np.linspace(1, s, max(d, 1)),
        np.full(sus, s),
    ])[:n]
    tail = np.linspace(s if len(e) == 0 else e[-1], 0, max(r, 1))
    return np.concatenate([e, tail])


def lowpass(x, cutoff, order=2):
    b, a = butter(order, min(cutoff / (SR / 2), 0.99), "low")
    return lfilter(b, a, x)


def highpass(x, cutoff, order=2):
    b, a = butter(order, min(cutoff / (SR / 2), 0.99), "high")
    return lfilter(b, a, x)


def bandpass(x, lo, hi, order=2):
    b, a = butter(order, [lo / (SR / 2), min(hi / (SR / 2), 0.99)], "band")
    return lfilter(b, a, x)


# ---------------------------------------------------------------- 악기
def glock(f, dur):
    n = int((dur + 1.6) * SR)
    t = np.arange(n) / SR
    out = np.zeros(n)
    for ratio, amp, dec in ((1, 1.0, 1.6), (2.76, 0.35, 0.5), (5.4, 0.18, 0.2), (8.93, 0.06, 0.08)):
        out += amp * np.sin(2 * np.pi * f * ratio * t) * np.exp(-t / dec)
    out *= np.minimum(1, t / 0.002)
    return out * 0.5


def musicbox(f, dur):
    n = int((dur + 2.0) * SR)
    t = np.arange(n) / SR
    out = (np.sin(2 * np.pi * f * t) * np.exp(-t / 1.2)
           + 0.4 * np.sin(2 * np.pi * f * 2 * t) * np.exp(-t / 0.5)
           + 0.15 * np.sin(2 * np.pi * f * 4.2 * t) * np.exp(-t / 0.15))
    return out * np.minimum(1, t / 0.001) * 0.45


def saw(f, t, harmonics=14):
    out = np.zeros_like(t)
    for k in range(1, harmonics + 1):
        if f * k > SR / 2.2:
            break
        out += np.sin(2 * np.pi * f * k * t) / k
    return out


def pluck_bass(f, dur):
    n = int((dur + 0.15) * SR)
    t = np.arange(n) / SR
    x = saw(f, t, 10) * np.exp(-t / 0.35)
    x = lowpass(x, 900)
    return x * env_adsr(n, 0.004, 0.05, 0.8, 0.0)[:n] * 0.55


def pad(freqs, dur, bright=1800, choir=False):
    n = int((dur + 0.8) * SR)
    t = np.arange(n) / SR
    out = np.zeros(n)
    for f in freqs:
        for det in (-0.12, 0.0, 0.11):
            ff = f * 2 ** (det / 12)
            if choir:
                vib = 1 + 0.004 * np.sin(2 * np.pi * 5.2 * t + rng.uniform(0, 6))
                out += (np.sin(2 * np.pi * ff * vib * t) + 0.3 * np.sin(4 * np.pi * ff * vib * t)) / 3
            else:
                out += saw(ff, t, 8) / 3
    out = lowpass(out, bright)
    return out * env_adsr(n, 0.35, 0.3, 0.8, 0.8)[:n] * (0.10 if not choir else 0.13) / max(1, len(freqs) / 3)


def brass(freqs, dur):
    n = int((dur + 0.12) * SR)
    t = np.arange(n) / SR
    out = np.zeros(n)
    for f in freqs:
        out += saw(f, t, 12) + 0.5 * saw(f * 1.003, t, 12)
    cutoff_env = 600 + 2600 * np.exp(-t / 0.08)
    # 필터 엔벨로프 대신 두 대역을 섞어 흉내 내요
    bright = lowpass(out, 3200)
    dark = lowpass(out, 700)
    w = (cutoff_env - 600) / 2600
    out = bright * w + dark * (1 - w)
    return out * env_adsr(n, 0.01, 0.08, 0.55, 0.08)[:n] * 0.09


def kick():
    n = int(0.35 * SR)
    t = np.arange(n) / SR
    f = 45 + 80 * np.exp(-t / 0.04)
    ph = 2 * np.pi * np.cumsum(f) / SR
    return np.sin(ph) * np.exp(-t / 0.12) * 0.9


def snare():
    n = int(0.25 * SR)
    t = np.arange(n) / SR
    noise = bandpass(rng.standard_normal(n), 1500, 8000) * np.exp(-t / 0.07)
    tone = np.sin(2 * np.pi * 190 * t) * np.exp(-t / 0.05)
    return (noise * 0.35 + tone * 0.3)


def hat(open_=False):
    n = int((0.25 if open_ else 0.06) * SR)
    t = np.arange(n) / SR
    return highpass(rng.standard_normal(n), 7000) * np.exp(-t / (0.08 if open_ else 0.018)) * 0.12


def sleigh(strength=1.0):
    """썰매 방울: 아주 높은 금속 소리 여러 개가 조금씩 어긋나 흔들려요"""
    n = int(0.22 * SR)
    t = np.arange(n) / SR
    out = np.zeros(n)
    for _ in range(7):
        f = rng.uniform(3800, 7800)
        off = int(rng.uniform(0, 0.025) * SR)
        tt = t[: n - off]
        out[off:] += np.sin(2 * np.pi * f * tt) * np.exp(-tt / rng.uniform(0.03, 0.08))
    out += highpass(rng.standard_normal(n), 6000) * np.exp(-t / 0.03) * 0.5
    return out * 0.05 * strength


# ---------------------------------------------------------------- 믹서
class Track:
    def __init__(self, bpm, bars):
        self.bpm = bpm
        self.beat = 60 / bpm
        self.bars = bars
        self.length = bars * 4 * self.beat
        n = int(self.length * SR) + 4 * SR
        self.dry = np.zeros((n, 2))
        self.wet = np.zeros((n, 2))

    def add(self, sig, beat, pan=0.0, gain=1.0, send=0.25):
        i = int(beat * self.beat * SR)
        if i >= len(self.dry):
            return
        sig = sig[: len(self.dry) - i]
        l = np.cos((pan + 1) * np.pi / 4) * gain
        r = np.sin((pan + 1) * np.pi / 4) * gain
        self.dry[i: i + len(sig), 0] += sig * l
        self.dry[i: i + len(sig), 1] += sig * r
        self.wet[i: i + len(sig), 0] += sig * l * send
        self.wet[i: i + len(sig), 1] += sig * r * send

    def render(self, room=2.2):
        # 리버브: 지수적으로 줄어드는 잡음 임펄스 (좌우 따로)
        ir_n = int(room * SR)
        t = np.arange(ir_n) / SR
        out = self.dry.copy()
        for ch in range(2):
            ir = rng.standard_normal(ir_n) * np.exp(-t / (room / 6.5))
            ir = lowpass(ir, 5000)
            ir /= np.sqrt(np.sum(ir ** 2))
            out[:, ch] += fftconvolve(self.wet[:, ch], ir)[: len(out)] * 0.9
        # 반복 이음새: 곡 길이 뒤로 넘친 꼬리를 처음에 겹쳐요
        L = int(self.length * SR)
        tail = out[L:]
        loop = out[:L].copy()
        loop[: len(tail)] += tail
        # 음량 맞추기(평균 -17dBFS 근처) + 넘치는 봉우리만 살짝 눌러요 (게임 효과음보다 튀지 않게)
        loop *= 0.14 / np.sqrt(np.mean(loop ** 2))
        a = np.abs(loop)
        knee = 0.75
        over = a > knee
        loop[over] = np.sign(loop[over]) * (knee + 0.22 * np.tanh((a[over] - knee) / 0.22))
        return loop


def chord_notes(root, kind):
    third = 3 if kind == "m" else 4
    return [root, root + third, root + 7]


def write(path, audio):
    tmp = path + ".wav"
    pcm = (np.clip(audio, -1, 1) * 32767).astype("<i2")
    import wave
    with wave.open(tmp, "wb") as w:
        w.setnchannels(2)
        w.setsampwidth(2)
        w.setframerate(SR)
        w.writeframes(pcm.tobytes())
    subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-i", tmp, "-c:a", "libvorbis", "-q:a", "6", path], check=True)
    os.remove(tmp)


# ---------------------------------------------------------------- 레이스 (D장조 160BPM)
def race():
    tr = Track(160, 64)
    D, Bm, G, A, Fsm = (50, ""), (47, "m"), (43, ""), (45, ""), (42, "m")
    prog_a = [D, Bm, G, A]
    prog_b = [G, A, Fsm, Bm, G, A, D, D]
    mel_a1 = [(0, .5, 69), (.5, .5, 74), (1, .5, 78), (1.5, .5, 78), (2, .5, 76), (2.5, .5, 74), (3, 1, 76),
              (4, .5, 74), (4.5, .5, 71), (5, .5, 74), (5.5, .5, 78), (6, 1, 81), (7, 1, 78),
              (8, .5, 79), (8.5, .5, 78), (9, .5, 76), (9.5, .5, 74), (10, .5, 71), (10.5, .5, 74), (11, 1, 79),
              (12, .5, 78), (12.5, .5, 76), (13, .5, 73), (13.5, .5, 76), (14, 2, 69)]
    mel_a2 = mel_a1[:-5] + [(12, .5, 76), (12.5, .5, 78), (13, .5, 79), (13.5, .5, 81), (14, 2, 74)]
    mel_b = [(0, 1.5, 83), (1.5, .5, 81), (2, 2, 79), (4, 1.5, 81), (5.5, .5, 79), (6, 2, 76),
             (8, 1, 78), (9, 1, 81), (10, 1, 85), (11, 1, 81), (12, 3, 83), (15, 1, 78),
             (16, 1, 79), (17, 1, 81), (18, 1, 83), (19, 1, 79), (20, 1, 81), (21, 1, 79), (22, 1, 76), (23, 1, 73),
             (24, 4, 74), (28, .5, 69), (28.5, .5, 71), (29, .5, 73), (29.5, .5, 74), (30, .5, 76), (30.5, .5, 78), (31, 1, 81)]

    # 구성: 인트로 4 · A 16 · B 16 · A' 16 · 쉬어가기 8 · 마무리 4  = 64마디
    sections = [("intro", 4), ("A", 16), ("B", 16), ("A", 16), ("break", 8), ("outro", 4)]
    bar = 0
    for name, length in sections:
        for b in range(length):
            beat0 = (bar + b) * 4
            if name == "B":
                root = prog_b[b % 8]
            else:
                root = prog_a[b % 4]
            notes = chord_notes(root[0], root[1])
            # 패드
            tr.add(pad([midi(n + 12) for n in notes], 4 * tr.beat, bright=1500 if name != "B" else 2400), beat0, pan=0, gain=1, send=0.5)
            # 베이스 (쿵-짝 8분)
            if name != "break":
                r = notes[0]
                pattern = [r, r + 7, r + 12, r + 7, r, r + 7, r + 12, r + 7]
                for k, m in enumerate(pattern):
                    tr.add(pluck_bass(midi(m - 12 if m - 12 >= 28 else m), 0.5 * tr.beat), beat0 + k * 0.5, gain=0.9, send=0.05)
            # 드럼
            if name in ("A", "B", "outro") or (name == "intro" and b >= 2):
                for k in (0, 2):
                    tr.add(kick(), beat0 + k, gain=0.9, send=0.02)
                if name == "B":
                    tr.add(kick(), beat0 + 2.5, gain=0.6, send=0.02)
                for k in (1, 3):
                    tr.add(snare(), beat0 + k, gain=0.8, send=0.2)
                for k in range(8):
                    tr.add(hat(open_=(k == 7)), beat0 + k * 0.5, pan=0.3, gain=0.8, send=0.05)
            if name == "break" and b == length - 1:
                for k in range(16):  # 다시 달리기 전 스네어 몰아치기
                    tr.add(snare(), beat0 + k * 0.25, gain=0.25 + 0.6 * k / 16, send=0.2)
            # 썰매 방울: 평소 8분, B에서는 16분
            step = 0.25 if name == "B" else 0.5
            for k in range(int(4 / step)):
                acc = 1.0 if (k * step) % 1 == 0 else 0.6
                tr.add(sleigh(acc), beat0 + k * step, pan=-0.45, gain=1, send=0.2)
            # 브라스 엇박 스탭 (A 구간)
            if name == "A":
                for k in (1.5, 3.5):
                    tr.add(brass([midi(n + 12) for n in notes], 0.35 * tr.beat), beat0 + k, pan=0.25, gain=1, send=0.25)
            # 쉬어가기: 오르골 아르페지오
            if name == "break":
                arp = [notes[0] + 24, notes[1] + 24, notes[2] + 24, notes[1] + 36]
                for k in range(8):
                    tr.add(musicbox(midi(arp[k % 4]), 0.5 * tr.beat), beat0 + k * 0.5, pan=0.2 * (-1) ** k, gain=0.9, send=0.5)
        # 멜로디
        if name == "A":
            for rep in range(4):
                mel = mel_a1 if rep % 2 == 0 else mel_a2
                for st, du, m in mel:
                    tr.add(glock(midi(m), du * tr.beat), bar * 4 + rep * 16 + st, pan=0.1, gain=0.85, send=0.35)
        if name == "B":
            for rep in range(2):
                for st, du, m in mel_b:
                    tr.add(glock(midi(m), du * tr.beat), bar * 4 + rep * 32 + st, pan=0.1, gain=0.85, send=0.35)
                    tr.add(brass([midi(m - 12)], du * tr.beat * 0.9), bar * 4 + rep * 32 + st, pan=-0.15, gain=0.7, send=0.3)
        bar += length
    return tr.render(room=1.8)


# ---------------------------------------------------------------- 로비 (G장조 100BPM, 오르골)
def lobby():
    tr = Track(100, 24)
    G, Em, C, D, Am, Bm = (43, ""), (40, "m"), (48, ""), (50, ""), (45, "m"), (47, "m")
    prog = [G, Em, C, D, G, Em, Am, D, C, D, Bm, Em, Am, D, G, G]
    mel = [(0, 1, 74), (1, .5, 71), (1.5, .5, 74), (2, 2, 79),
           (4, 1, 76), (5, .5, 74), (5.5, .5, 71), (6, 2, 67),
           (8, 1, 72), (9, 1, 76), (10, 1, 79), (11, 1, 76),
           (12, 1.5, 74), (13.5, .5, 72), (14, 2, 71),
           (16, 1, 74), (17, .5, 71), (17.5, .5, 74), (18, 2, 79),
           (20, 1, 81), (21, .5, 79), (21.5, .5, 76), (22, 2, 71),
           (24, 1, 72), (25, 1, 76), (26, 1, 74), (27, 1, 72),
           (28, 1, 71), (29, 1, 69), (30, 2, 67)]
    for b in range(24):
        beat0 = b * 4
        root = prog[b % 16]
        notes = chord_notes(root[0], root[1])
        tr.add(pad([midi(n + 12) for n in notes], 4 * tr.beat, bright=1100), beat0, gain=1.1, send=0.6)
        # 부드러운 베이스 (온음표 + 5도)
        tr.add(pluck_bass(midi(notes[0] - 12 if notes[0] - 12 >= 28 else notes[0]), 2 * tr.beat) * 0.7, beat0, send=0.1)
        tr.add(pluck_bass(midi(notes[0] - 5 if notes[0] - 5 >= 28 else notes[0] + 7), 2 * tr.beat) * 0.6, beat0 + 2, send=0.1)
        # 오르골 반주 (8분 아르페지오)
        arp = [notes[0] + 24, notes[2] + 24, notes[1] + 36, notes[2] + 24]
        for k in range(8):
            tr.add(musicbox(midi(arp[k % 4]), 0.5 * tr.beat), beat0 + k * 0.5, pan=0.35, gain=0.3, send=0.5)
        # 2·4박 썰매 방울 살짝
        for k in (1, 3):
            tr.add(sleigh(0.7), beat0 + k, pan=-0.4, send=0.3)
    for start in (0, 32, 64):
        if start >= 24 * 4:
            break
        for st, du, m in mel:
            if start + st < 24 * 4:
                tr.add(musicbox(midi(m + 12), du * tr.beat), start + st, pan=-0.1, gain=0.95, send=0.55)
    return tr.render(room=2.6)


# ---------------------------------------------------------------- 하늘길 (A장조 140BPM)
def sky():
    tr = Track(140, 24)
    Fsm, D, A, E = (42, "m"), (50, ""), (45, ""), (52, "")
    prog = [Fsm, D, A, E]
    lead = [(0, 3, 81), (3, 1, 80), (4, 2, 78), (6, 2, 81), (8, 3, 85), (11, 1, 83), (12, 4, 80)]
    for b in range(24):
        beat0 = b * 4
        root = prog[b % 4]
        notes = chord_notes(root[0], root[1])
        tr.add(pad([midi(n + 12) for n in notes] + [midi(notes[0] + 24)], 4 * tr.beat, choir=True), beat0, gain=1.2, send=0.7)
        tr.add(pluck_bass(midi(notes[0] - 12 if notes[0] - 12 >= 28 else notes[0]), 4 * tr.beat) * 0.8, beat0, send=0.1)
        # 반짝이 16분 아르페지오 (위아래로)
        arp = [notes[0] + 24, notes[1] + 24, notes[2] + 24, notes[0] + 36, notes[2] + 24, notes[1] + 24]
        for k in range(16):
            tr.add(glock(midi(arp[k % 6]), 0.25 * tr.beat), beat0 + k * 0.25, pan=0.5 * np.sin(k), gain=0.35, send=0.6)
        if b >= 4:
            for k in range(4):
                tr.add(kick(), beat0 + k, gain=0.55, send=0.05)
            for k in range(8):
                tr.add(sleigh(0.8 if k % 2 == 0 else 0.5), beat0 + k * 0.5, pan=-0.4, send=0.3)
    for start in range(16, 96, 16):
        for st, du, m in lead:
            tr.add(glock(midi(m), du * tr.beat), start + st, pan=0.0, gain=0.8, send=0.5)
    return tr.render(room=3.0)


if __name__ == "__main__":
    out = sys.argv[1] if len(sys.argv) > 1 else "."
    os.makedirs(out, exist_ok=True)
    for name, fn in (("로비", lobby), ("레이스", race), ("하늘길", sky)):
        audio = fn()
        path = os.path.join(out, f"SnowRoofRace-{name}.ogg")
        write(path, audio)
        print(f"{path}: {len(audio) / SR:.1f}s")
