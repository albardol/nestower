#!/usr/bin/env python3
"""Converte projetos do FamiStudio exportados em texto nas tabelas de src/music.s.

Uso: gen_music.py musica.txt music.inc efeito.txt...

Os efeitos vêm na ordem das constantes SFX_* de include/common.inc, da menor
prioridade para a maior.

Aceita só o que o tocador sabe tocar: andamento FamiStudio e um instrumento por
canal, com envelope de volume e timbre fixo. A música volta ao começo (LoopPoint 0);
os efeitos e jingles tocam uma vez (-1) e não usam o triângulo.
"""
import re
import sys
from pathlib import Path

CPU_HZ = 1789773
CHANNELS = ("Square1", "Square2", "Triangle", "Noise")     # ordem dos registradores
NOISE = 3
SFX_CHANNELS = (0, 1, NOISE)
# pelos .wav que vieram com os primeiros efeitos, eles soam uma oitava acima do nome da nota
SFX_OCTAVE = 1
SEMITONES = {"C": 0, "C#": 1, "D": 2, "D#": 3, "E": 4, "F": 5,
             "F#": 6, "G": 7, "G#": 8, "A": 9, "A#": 10, "B": 11}
ATTRIBUTES = {
    "Project": {"Version", "TempoMode", "Name", "Author", "Copyright"},
    "Instrument": {"Name"},
    "Envelope": {"Type", "Length", "Values"},
    "Song": {"Name", "Length", "LoopPoint", "PatternLength", "BeatLength",
             "NoteLength", "Groove", "GroovePaddingMode"},
    "Channel": {"Type"},
    "Pattern": {"Name"},
    "PatternInstance": {"Time", "Pattern"},
    "Note": {"Time", "Value", "Duration", "Instrument"},
}


class MusicError(Exception):
    pass


def require(condition, message):
    if not condition:
        raise MusicError(message)


def parse(text, loop):
    """Lê o arquivo para (música, instrumentos, canais)."""
    songs, instruments, channels = [], {}, {}
    instrument = channel = pattern = None
    for line in text.splitlines():
        if not line.strip():
            continue
        tag = line.split()[0]
        require(tag in ATTRIBUTES, f"recurso não suportado: {tag}")
        values = dict(re.findall(r'(\w+)="([^"]*)"', line))
        extra = set(values) - ATTRIBUTES[tag]
        require(not extra, f"{tag}: atributo não suportado: {', '.join(sorted(extra))}")
        if tag == "Project":
            require(values.get("TempoMode") == "FamiStudio", "use o andamento FamiStudio")
        elif tag == "Instrument":
            instrument = instruments[values["Name"]] = {}
        elif tag == "Envelope":
            require(values["Type"] in ("Volume", "DutyCycle"), f"envelope não suportado: {values['Type']}")
            instrument[values["Type"]] = [int(v) for v in values["Values"].split(",")]
        elif tag == "Song":
            songs.append(values)
        elif tag == "Channel":
            channel = channels[values["Type"]] = {"patterns": {}, "order": {}}
        elif tag == "Pattern":
            pattern = channel["patterns"][values["Name"]] = []
        elif tag == "PatternInstance":
            channel["order"][int(values["Time"])] = values["Pattern"]
        else:
            pattern.append(values)
    require(len(songs) == 1, "o arquivo deve ter exatamente uma música")
    require(songs[0]["LoopPoint"] == loop, f"LoopPoint deve ser {loop}")
    for name, data in channels.items():
        require(name in CHANNELS or not data["order"], f"canal não suportado: {name}")
    return songs[0], instruments, channels


def frame_of(time, note_length, groove):
    """Quadro em que cai o instante "time", contado em note_length por nota."""
    notes, rest = divmod(time, note_length)
    start = sum(groove[i % len(groove)] for i in range(notes))
    length = groove[notes % len(groove)]
    # nota alongada pelo groove: o quadro extra entra no meio
    if length > note_length and rest >= note_length // 2:
        rest += length - note_length
    return start + rest


def note_code(value, channel, periods, octave=0):
    """Byte gravado na música: 0 é silêncio."""
    match = re.fullmatch(r"([A-G]#?)(\d)", value)
    require(match, f"nota não suportada: {value}")
    semitone = SEMITONES[match[1]] + 12 * int(match[2])     # C0 = 0
    if channel == NOISE:                                    # período do ruído + 1
        return (((semitone + 1) & 15) ^ 15) + 1
    frequency = 440 * 2 ** ((semitone - 57) / 12 + octave)  # A4 = 57
    period = round(CPU_HZ / (16 * frequency)) - 1
    require(8 <= period <= 0x7FF, f"nota fora do alcance do NES: {value}")
    if period not in periods:
        periods.append(period)
    return periods.index(period) + 1


def read_song(text, loop, periods, octave=0):
    """Devolve [(envelope, timbre, [(quadros, nota)])], um por canal de CHANNELS.

    Canal sem notas vem como None. A música (loop "0") é completada até o fim,
    para os canais voltarem juntos; o efeito termina na última nota.
    """
    song, instruments, channels = parse(text, loop)
    note_length = int(song["NoteLength"])
    groove = [int(v) for v in song["Groove"].split(",")]
    require(song["GroovePaddingMode"] == "Middle", "use o groove com preenchimento no meio")
    pattern_length = int(song["PatternLength"]) * note_length
    total = int(song["Length"]) * pattern_length

    def frame(time):
        return frame_of(time, note_length, groove)

    result = []
    for index, name in enumerate(CHANNELS):
        data = channels.get(name, {"patterns": {}, "order": {}})
        notes, used = [], set()
        for position, pattern in sorted(data["order"].items()):
            for note in data["patterns"][pattern]:
                start = position * pattern_length + int(note["Time"])
                notes.append((start, start + int(note["Duration"]), note["Value"]))
                used.add(note["Instrument"])
        if not notes:
            result.append(None)
            continue
        require(len(used) == 1, f"{name}: use um só instrumento por canal")
        instrument = instruments[used.pop()]
        duty = instrument.get("DutyCycle", [0])
        require(len(set(duty)) == 1, f"{name}: o timbre (DutyCycle) deve ser fixo")
        volume = instrument.get("Volume", [15])
        require(len(volume) <= 255 and all(0 <= v <= 15 for v in volume), f"{name}: envelope de volume inválido")

        events, now = [], 0

        def add(end, code):
            nonlocal now
            while now < end:
                length = min(end - now, 255)
                require(code == 0 or length == end - now, f"{name}: nota com mais de 255 quadros")
                events.append((length, code))
                now += length

        notes.sort()
        for i, (start, end, value) in enumerate(notes):
            end = min(end, notes[i + 1][0] if i + 1 < len(notes) else total)
            add(frame(start), 0)
            add(frame(end), note_code(value, index, periods, octave))
        if loop == "0":
            add(frame(total), 0)
        result.append((volume, duty[0], events))
    return result


def convert(text, effects=()):
    """Devolve (períodos, canais da música, efeitos); cada efeito é {canal: dados}."""
    periods = []
    music = read_song(text, "0", periods)
    # canal sem notas na música: um silêncio do tamanho do loop
    total = max(sum(frames for frames, _ in c[2]) for c in music if c)
    silence = [(min(255, total - i), 0) for i in range(0, total, 255)]
    music = [c or ([0], 0, silence) for c in music]
    sfx = []
    for effect in effects:
        channels = read_song(effect, "-1", periods, SFX_OCTAVE)
        used = {i: c for i, c in enumerate(channels) if c}
        require(used and set(used) <= set(SFX_CHANNELS), "efeitos não usam o triângulo")
        sfx.append(used)
    return periods, music, sfx


def table(label, values):
    lines = [f"{label}:"]
    for i in range(0, len(values), 16):
        lines.append("    .byte " + ",".join(str(v) for v in values[i:i + 16]))
    return "\n".join(lines) + "\n"


def source(text, effects=()):
    periods, music, sfx = convert(text, effects)
    envelopes = []

    def envelope(volume):
        start = len(envelopes)
        envelopes.extend(volume)
        return start

    starts = [envelope(volume) for volume, _, _ in music]
    streams, parts = [], []
    for i, (_, _, events) in enumerate(music):
        streams.append((f"song_{i}", events))
    # 4 entradas por efeito, uma por canal; ponteiro 0 = canal não usado
    for n, used in enumerate(sfx):
        for channel in range(len(CHANNELS)):
            if channel not in used:
                parts.append(("0", 0, 0, 0))
                continue
            volume, duty, events = used[channel]
            label = f"sfx_{n}_{channel}"
            streams.append((label, events))
            parts.append((label, envelope(volume), len(volume), duty << 6 | 0x30))
    require(len(envelopes) <= 256, "envelopes grandes demais")

    def pointers(label, operator, names):
        return f"{label}:\n    .byte " + ",".join(f"{operator}{name}" for name in names) + "\n"

    out = [
        table("period_lo", [p & 255 for p in periods]),
        table("period_hi", [p >> 8 for p in periods]),
        table("envelopes", envelopes),
        table("envelope_start", starts),
        table("envelope_length", [len(volume) for volume, _, _ in music]),
        # timbre, sem contador de duração e com volume constante
        table("volume_bits", [duty << 6 | 0x30 for _, duty, _ in music]),
        pointers("song_start_lo", "<", [f"song_{i}" for i in range(4)]),
        pointers("song_start_hi", ">", [f"song_{i}" for i in range(4)]),
    ]
    if parts:
        out += [
            pointers("sfx_start_lo", "<", [p[0] for p in parts]),
            pointers("sfx_start_hi", ">", [p[0] for p in parts]),
            table("sfx_envelope_start", [p[1] for p in parts]),
            table("sfx_envelope_length", [p[2] for p in parts]),
            table("sfx_volume_bits", [p[3] for p in parts]),
        ]
    for label, events in streams:       # pares (quadros, nota); 0 encerra
        out.append(table(label, [v for event in events for v in event] + [0]))
    return "".join(out)


def main():
    music, out, *effects = map(Path, sys.argv[1:])
    try:
        text = source(music.read_text(encoding="utf-8-sig"),
                      [e.read_text(encoding="utf-8-sig") for e in effects])
    except MusicError as error:
        sys.exit(f"{music} ou efeitos: {error}")
    out.parent.mkdir(parents=True, exist_ok=True)
    out.write_text(text)


if __name__ == "__main__":
    main()
