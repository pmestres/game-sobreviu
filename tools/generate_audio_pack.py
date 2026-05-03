import math
import random
import struct
import wave
from pathlib import Path

SAMPLE_RATE = 22050
ROOT = Path("assets/audio")
MUSIC_DIR = ROOT / "music"
SFX_DIR = ROOT / "sfx"


NOTE_TO_SEMITONE = {
    "C": 0,
    "C#": 1,
    "D": 2,
    "D#": 3,
    "E": 4,
    "F": 5,
    "F#": 6,
    "G": 7,
    "G#": 8,
    "A": 9,
    "A#": 10,
    "B": 11,
}


def note_frequency(note: str) -> float:
    if note == "R":
        return 0.0
    if len(note) == 2:
        pitch = note[0]
        octave = int(note[1])
    else:
        pitch = note[:2]
        octave = int(note[2])
    midi = (octave + 1) * 12 + NOTE_TO_SEMITONE[pitch]
    return 440.0 * (2.0 ** ((midi - 69) / 12.0))


def square_wave(freq: float, t: float, duty: float = 0.5) -> float:
    if freq <= 0.0:
        return 0.0
    phase = (t * freq) % 1.0
    return 1.0 if phase < duty else -1.0


def triangle_wave(freq: float, t: float) -> float:
    if freq <= 0.0:
        return 0.0
    phase = (t * freq) % 1.0
    return 4.0 * abs(phase - 0.5) - 1.0


def saw_wave(freq: float, t: float) -> float:
    if freq <= 0.0:
        return 0.0
    phase = (t * freq) % 1.0
    return 2.0 * phase - 1.0


def envelope(local_t: float, attack: float, decay: float, sustain: float, release: float, note_len: float) -> float:
    if local_t < 0.0 or local_t > note_len + release:
        return 0.0
    if local_t < attack:
        return local_t / max(attack, 1e-6)
    if local_t < attack + decay:
        ratio = (local_t - attack) / max(decay, 1e-6)
        return 1.0 + (sustain - 1.0) * ratio
    if local_t < note_len:
        return sustain
    ratio = (local_t - note_len) / max(release, 1e-6)
    return max(sustain * (1.0 - ratio), 0.0)


def write_wav(path: Path, samples: list[float]) -> None:
    path.parent.mkdir(parents=True, exist_ok=True)
    frames = bytearray()
    for sample in samples:
        clipped = max(-1.0, min(1.0, sample))
        frames += struct.pack("<h", int(clipped * 32767.0))
    with wave.open(str(path), "wb") as wav_file:
        wav_file.setnchannels(1)
        wav_file.setsampwidth(2)
        wav_file.setframerate(SAMPLE_RATE)
        wav_file.writeframes(frames)


def render_music(path: Path, bpm: int, melody: list[str], bass: list[str], harmony: list[str], palette: dict, gain: float = 0.42) -> None:
    beat = 60.0 / bpm
    step = beat / 4.0
    total_samples = int(len(melody) * step * SAMPLE_RATE)
    samples: list[float] = []

    kick_steps = {0, 8}
    snare_steps = {4, 12}
    hat_steps = {2, 6, 10, 14}

    for index in range(total_samples):
        t = index / SAMPLE_RATE
        step_index = int(t / step) % len(melody)
        local_t = t % step
        beat_step = step_index % 16

        mel_freq = note_frequency(melody[step_index])
        bass_freq = note_frequency(bass[step_index])
        harm_freq = note_frequency(harmony[step_index])

        mel_env = envelope(local_t, 0.002, 0.05, palette["mel_sustain"], 0.03, step * 0.82)
        bass_env = envelope(local_t, 0.001, 0.07, palette["bass_sustain"], 0.03, step * 0.95)
        harm_env = envelope(local_t, 0.002, 0.05, palette["harm_sustain"], 0.025, step * 0.72)

        melody_voice = square_wave(mel_freq, t, palette["mel_duty"]) * mel_env * palette["mel_gain"]
        harmony_voice = square_wave(harm_freq, t, palette["harm_duty"]) * harm_env * palette["harm_gain"]
        bass_voice = triangle_wave(bass_freq, t) * bass_env * palette["bass_gain"]
        texture_voice = saw_wave(harm_freq * 0.5, t) * harm_env * palette["texture_gain"]

        kick = 0.0
        if beat_step in kick_steps:
            kick_env = envelope(local_t, 0.0, 0.08, 0.0, 0.0, 0.08)
            kick_pitch = palette["kick_pitch"] - local_t * 420.0
            kick = math.sin(2.0 * math.pi * max(kick_pitch, 30.0) * local_t) * kick_env * 0.48

        snare = 0.0
        if beat_step in snare_steps:
            snare_env = envelope(local_t, 0.0, 0.06, 0.0, 0.0, 0.06)
            snare = random.uniform(-1.0, 1.0) * snare_env * palette["snare_gain"]

        hat = 0.0
        if beat_step in hat_steps:
            hat_env = envelope(local_t, 0.0, 0.015, 0.0, 0.0, 0.018)
            hat = random.uniform(-1.0, 1.0) * hat_env * palette["hat_gain"]

        sample = (melody_voice + harmony_voice + bass_voice + texture_voice + kick + snare + hat) * gain
        samples.append(sample)

    write_wav(path, samples)


def render_sfx(path: Path, duration: float, generator) -> None:
    total_samples = int(duration * SAMPLE_RATE)
    samples = [generator(i / SAMPLE_RATE, duration) for i in range(total_samples)]
    write_wav(path, samples)


def shoot_sfx(t: float, duration: float) -> float:
    env = max(1.0 - t / duration, 0.0)
    pitch = 860.0 - t * 540.0
    return (square_wave(pitch, t, 0.22) * 0.7 + random.uniform(-0.25, 0.25)) * env * 0.55


def chest_sfx(t: float, duration: float) -> float:
    env = max(1.0 - t / duration, 0.0)
    tone = square_wave(320.0 + t * 180.0, t, 0.5) * 0.35
    sparkle = square_wave(940.0, t, 0.15) * max(0.0, 1.0 - abs(t - 0.08) * 10.0) * 0.24
    return (tone + sparkle) * env


def monster_hit_sfx(t: float, duration: float) -> float:
    env = max(1.0 - t / duration, 0.0)
    growl = saw_wave(180.0 - t * 70.0, t) * 0.38
    crunch = random.uniform(-1.0, 1.0) * 0.18
    return (growl + crunch) * env


def monster_die_sfx(t: float, duration: float) -> float:
    env = max(1.0 - t / duration, 0.0)
    tone = saw_wave(240.0 - t * 180.0, t) * 0.42
    pulse = square_wave(120.0 - t * 80.0, t, 0.3) * 0.22
    noise = random.uniform(-1.0, 1.0) * 0.15
    return (tone + pulse + noise) * env


def player_hit_sfx(t: float, duration: float) -> float:
    env = max(1.0 - t / duration, 0.0)
    tone = square_wave(260.0 - t * 120.0, t, 0.5) * 0.32
    alarm = square_wave(620.0, t, 0.5) * 0.14
    return (tone + alarm) * env


def player_die_sfx(t: float, duration: float) -> float:
    env = max(1.0 - t / duration, 0.0)
    falling = triangle_wave(440.0 - t * 520.0, t) * 0.4
    noise = random.uniform(-1.0, 1.0) * 0.14
    return (falling + noise) * env


def build_music() -> None:
    themes = {
        "main_theme.wav": {
            "bpm": 138,
            "melody": ["E5","G5","A5","R","E5","D5","B4","R","E5","G5","B5","R","A5","G5","E5","R"] * 4,
            "bass": ["E2","R","E2","R","C2","R","D2","R","E2","R","G2","R","A1","R","B1","R"] * 4,
            "harmony": ["B4","R","C5","R","B4","R","A4","R","B4","R","D5","R","C5","R","B4","R"] * 4,
            "palette": {"mel_sustain":0.28,"bass_sustain":0.35,"harm_sustain":0.2,"mel_duty":0.22,"harm_duty":0.5,"mel_gain":0.52,"harm_gain":0.24,"bass_gain":0.46,"texture_gain":0.08,"kick_pitch":86.0,"snare_gain":0.22,"hat_gain":0.07},
        },
        "level_2_theme.wav": {
            "bpm": 126,
            "melody": ["D5","F5","G5","R","D5","C5","A4","R","D5","F5","A5","R","G5","F5","D5","R"] * 4,
            "bass": ["D2","R","D2","R","A1","R","C2","R","D2","R","F2","R","G1","R","A1","R"] * 4,
            "harmony": ["A4","R","A#4","R","A4","R","G4","R","A4","R","C5","R","A#4","R","A4","R"] * 4,
            "palette": {"mel_sustain":0.24,"bass_sustain":0.34,"harm_sustain":0.18,"mel_duty":0.18,"harm_duty":0.42,"mel_gain":0.5,"harm_gain":0.22,"bass_gain":0.44,"texture_gain":0.11,"kick_pitch":80.0,"snare_gain":0.18,"hat_gain":0.06},
        },
        "level_3_theme.wav": {
            "bpm": 118,
            "melody": ["F5","A5","C6","R","F5","E5","C5","R","F5","A5","D6","R","C6","A5","F5","R"] * 4,
            "bass": ["F2","R","F2","R","C2","R","D2","R","F2","R","A2","R","C2","R","D2","R"] * 4,
            "harmony": ["C5","R","D5","R","C5","R","A4","R","C5","R","F5","R","E5","R","C5","R"] * 4,
            "palette": {"mel_sustain":0.22,"bass_sustain":0.3,"harm_sustain":0.16,"mel_duty":0.16,"harm_duty":0.35,"mel_gain":0.54,"harm_gain":0.2,"bass_gain":0.42,"texture_gain":0.12,"kick_pitch":74.0,"snare_gain":0.2,"hat_gain":0.06},
        },
        "level_4_theme.wav": {
            "bpm": 144,
            "melody": ["C5","D#5","G5","R","C5","A#4","G4","R","D#5","G5","A#5","R","G5","D#5","C5","R"] * 4,
            "bass": ["C2","R","C2","R","G1","R","A#1","R","C2","R","D#2","R","G1","R","A#1","R"] * 4,
            "harmony": ["G4","R","G4","R","F4","R","D#4","R","G4","R","A#4","R","G4","R","F4","R"] * 4,
            "palette": {"mel_sustain":0.26,"bass_sustain":0.36,"harm_sustain":0.18,"mel_duty":0.14,"harm_duty":0.28,"mel_gain":0.5,"harm_gain":0.18,"bass_gain":0.48,"texture_gain":0.1,"kick_pitch":92.0,"snare_gain":0.16,"hat_gain":0.09},
        },
        "level_5_theme.wav": {
            "bpm": 112,
            "melody": ["E5","F5","A5","R","E5","D5","C5","R","E5","G5","B5","R","A5","F5","D5","R"] * 4,
            "bass": ["E2","R","E2","R","C2","R","D2","R","E2","R","G1","R","A1","R","B1","R"] * 4,
            "harmony": ["C5","R","D5","R","C5","R","A4","R","D5","R","E5","R","D5","R","C5","R"] * 4,
            "palette": {"mel_sustain":0.2,"bass_sustain":0.28,"harm_sustain":0.14,"mel_duty":0.12,"harm_duty":0.25,"mel_gain":0.56,"harm_gain":0.18,"bass_gain":0.5,"texture_gain":0.14,"kick_pitch":68.0,"snare_gain":0.22,"hat_gain":0.05},
        },
        "victory_theme.wav": {
            "bpm": 132,
            "melody": ["G5","A5","B5","R","D6","B5","A5","R","G5","A5","B5","R","D6","E6","D6","R"] * 4,
            "bass": ["G2","R","G2","R","D2","R","E2","R","G2","R","B2","R","D2","R","G2","R"] * 4,
            "harmony": ["D5","R","E5","R","G5","R","F#5","R","D5","R","E5","R","G5","R","A5","R"] * 4,
            "palette": {"mel_sustain":0.3,"bass_sustain":0.38,"harm_sustain":0.22,"mel_duty":0.24,"harm_duty":0.45,"mel_gain":0.5,"harm_gain":0.22,"bass_gain":0.46,"texture_gain":0.06,"kick_pitch":90.0,"snare_gain":0.16,"hat_gain":0.08},
        },
    }

    for filename, config in themes.items():
        render_music(MUSIC_DIR / filename, config["bpm"], config["melody"], config["bass"], config["harmony"], config["palette"])


def build_sfx() -> None:
    render_sfx(SFX_DIR / "shoot.wav", 0.11, shoot_sfx)
    render_sfx(SFX_DIR / "chest_open.wav", 0.24, chest_sfx)
    render_sfx(SFX_DIR / "monster_hit.wav", 0.16, monster_hit_sfx)
    render_sfx(SFX_DIR / "monster_die.wav", 0.38, monster_die_sfx)
    render_sfx(SFX_DIR / "player_hit.wav", 0.18, player_hit_sfx)
    render_sfx(SFX_DIR / "player_die.wav", 0.6, player_die_sfx)


if __name__ == "__main__":
    random.seed(7)
    build_music()
    build_sfx()
