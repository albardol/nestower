#!/usr/bin/env python3
"""Converte um projeto do FamiStudio exportado em texto nas tabelas de src/music.s.

Uso: gen_music.py musica.txt music.inc

Aceita só o que o tocador sabe tocar: uma música em loop desde o começo, andamento
FamiStudio, um instrumento por canal com envelope de volume e timbre fixo.
"""
import re
import sys
from pathlib import Path

CPU_HZ = 1789773
CHANNELS = ("Square1", "Square2", "Triangle", "Noise")     # ordem dos registradores
NOISE = 3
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


def parse(text):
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
    require(songs[0]["LoopPoint"] == "0", "o loop deve voltar ao começo (LoopPoint 0)")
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


def note_code(value, channel, periods):
    """Byte gravado na música: 0 é silêncio."""
    match = re.fullmatch(r"([A-G]#?)(\d)", value)
    require(match, f"nota não suportada: {value}")
    semitone = SEMITONES[match[1]] + 12 * int(match[2])     # C0 = 0
    if channel == NOISE:                                    # período do ruído + 1
        return (((semitone + 1) & 15) ^ 15) + 1
    frequency = 440 * 2 ** ((semitone - 57) / 12)           # A4 = 57
    period = round(CPU_HZ / (16 * frequency)) - 1
    require(8 <= period <= 0x7FF, f"nota fora do alcance do NES: {value}")
    if period not in periods:
        periods.append(period)
    return periods.index(period) + 1


def convert(text):
    """Devolve (períodos, canais); cada canal é (envelope, timbre, [(quadros, nota)])."""
    song, instruments, channels = parse(text)
    note_length = int(song["NoteLength"])
    groove = [int(v) for v in song["Groove"].split(",")]
    require(song["GroovePaddingMode"] == "Middle", "use o groove com preenchimento no meio")
    pattern_length = int(song["PatternLength"]) * note_length
    total = int(song["Length"]) * pattern_length

    def frame(time):
        return frame_of(time, note_length, groove)

    periods, result = [], []
    for index, name in enumerate(CHANNELS):
        data = channels.get(name, {"patterns": {}, "order": {}})
        notes, used = [], set()
        for position, pattern in sorted(data["order"].items()):
            for note in data["patterns"][pattern]:
                start = position * pattern_length + int(note["Time"])
                notes.append((start, start + int(note["Duration"]), note["Value"]))
                used.add(note["Instrument"])
        require(len(used) <= 1, f"{name}: use um só instrumento por canal")
        instrument = instruments[used.pop()] if used else {"Volume": [0]}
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
            add(frame(end), note_code(value, index, periods))
        add(frame(total), 0)
        result.append((volume, duty[0], events))
    return periods, result


def table(label, values):
    lines = [f"{label}:"]
    for i in range(0, len(values), 16):
        lines.append("    .byte " + ",".join(str(v) for v in values[i:i + 16]))
    return "\n".join(lines) + "\n"


def source(text):
    periods, channels = convert(text)
    envelopes, starts, lengths = [], [], []
    for volume, _, _ in channels:
        starts.append(len(envelopes))
        lengths.append(len(volume))
        envelopes += volume
    require(len(envelopes) <= 256, "envelopes grandes demais")
    out = [
        table("period_lo", [p & 255 for p in periods]),
        table("period_hi", [p >> 8 for p in periods]),
        table("envelopes", envelopes),
        table("envelope_start", starts),
        table("envelope_length", lengths),
        # timbre, sem contador de duração e com volume constante
        table("volume_bits", [duty << 6 | 0x30 for _, duty, _ in channels]),
        "song_start_lo:\n    .byte " + ",".join(f"<song_{i}" for i in range(4)) + "\n",
        "song_start_hi:\n    .byte " + ",".join(f">song_{i}" for i in range(4)) + "\n",
    ]
    for i, (_, _, events) in enumerate(channels):     # pares (quadros, nota); 0 encerra
        out.append(table(f"song_{i}", [v for event in events for v in event] + [0]))
    return "".join(out)


def main():
    music, out = map(Path, sys.argv[1:3])
    try:
        text = source(music.read_text(encoding="utf-8-sig"))
    except MusicError as error:
        sys.exit(f"{music}: {error}")
    out.parent.mkdir(parents=True, exist_ok=True)
    out.write_text(text)


if __name__ == "__main__":
    main()
