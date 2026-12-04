"""Gera a trilha sonora do jogo em audio/musica/ (WAV 16-bit, 22.05 kHz, mono).

Cada faixa é composta aqui (notas escritas no código) e sintetizada, sem arquivos de
terceiros. As faixas emendam sem corte: o final "dá a volta" no começo e o WAV leva o
ponto de loop (chunk "smpl"), que a Godot lê sozinha na importação.

A Godot comprime o WAV (QOA) ao importar, então o jogo exportado fica leve. Quando a
equipe tiver as músicas definitivas, substitua o arquivo mantendo o nome (pode ser .ogg;
nesse caso marque Loop na aba Import e ajuste a extensão em scripts/comum/sons.gd).

Uso:  python ferramentas/gerar_musica.py              (gera todas)
      python ferramentas/gerar_musica.py combate      (só a indicada)

Requer numpy.
"""
import struct
import sys
from pathlib import Path

import numpy as np

TAXA = 22050
PASTA = Path(__file__).resolve().parent.parent / "audio" / "musica"
rng = np.random.default_rng(11)
NYQUIST = TAXA / 2

NOMES = {"C": 0, "C#": 1, "Db": 1, "D": 2, "D#": 3, "Eb": 3, "E": 4, "F": 5, "F#": 6,
         "Gb": 6, "G": 7, "G#": 8, "Ab": 8, "A": 9, "A#": 10, "Bb": 10, "B": 11}


def freq(nota):
    """'A4' -> 440 Hz.  Aceita sustenido/bemol: 'C#5', 'Bb3'."""
    nome, oitava = nota[:-1], int(nota[-1])
    midi = 12 * (oitava + 1) + NOMES[nome]
    return 440.0 * 2 ** ((midi - 69) / 12)


def t_de(dur):
    return np.arange(int(dur * TAXA)) / TAXA


def env(dur, ataque, queda, sustentar=0.0, soltar=0.05):
    t = t_de(dur)
    e = np.exp(-np.maximum(t - ataque, 0) / queda) * (1 - sustentar) + sustentar
    e *= np.clip(t / max(ataque, 1e-4), 0, 1)
    n = min(int(soltar * TAXA), len(e))
    if n:
        e[-n:] *= np.linspace(1, 0, n)
    return e


def aditivo(f, dur, harmonicos, vibrato=0.0, vel_vib=5.0):
    """Soma de harmônicos [(numero, amplitude)], cortando acima da Nyquist (sem chiado)."""
    t = t_de(dur)
    f_t = f * (1 + vibrato * np.sin(2 * np.pi * vel_vib * t))
    fase = 2 * np.pi * np.cumsum(f_t) / TAXA
    s = np.zeros_like(t)
    for n, a in harmonicos:
        if f * n < NYQUIST * 0.9:
            s += a * np.sin(n * fase)
    return s


def passa_baixa(x, corte):
    a = 1 - np.exp(-2 * np.pi * corte / TAXA)
    y = np.empty_like(x)
    acc = 0.0
    for i in range(len(x)):
        acc += a * (x[i] - acc)
        y[i] = acc
    return y


# ------------------------------------------------------------------ instrumentos

def orgao(f, dur):
    h = [(1, 0.6), (2, 0.35), (3, 0.18), (4, 0.12), (6, 0.05), (8, 0.04)]
    s = aditivo(f, dur, h, 0.002, 5.5) + aditivo(f * 1.003, dur, h, 0.002, 4.7)
    return s * env(dur, 0.12, 3.0, 0.75, 0.25) * 0.5


def cravo(f, dur):
    t = t_de(dur)
    s = np.zeros_like(t)
    fase = 2 * np.pi * f * t
    for n in range(1, 10):
        if f * n < NYQUIST * 0.9:
            s += np.sin(n * fase) * (0.8 / n ** 0.7) * np.exp(-t * (2.5 + n * 1.8))
    return s * env(dur, 0.002, 10, 1.0, 0.04)


def flauta(f, dur):
    h = [(1, 1.0), (2, 0.2), (3, 0.08)]
    sopro = passa_baixa(rng.uniform(-1, 1, int(dur * TAXA)), 2500) * 0.04
    return (aditivo(f, dur, h, 0.006, 5.0) + sopro) * env(dur, 0.06, 2.0, 0.8, 0.12)


def baixo_suave(f, dur):
    h = [(1, 1.0), (2, 0.3), (3, 0.1)]
    return aditivo(f, dur, h) * env(dur, 0.01, 0.9, 0.4, 0.08)


def baixo_pulsado(f, dur):
    h = [(n, 1 / n) for n in range(1, 9)]          # serra suave
    return aditivo(f, dur, h) * env(dur, 0.003, 0.12, 0.25, 0.02) * 0.8


def pulso(f, dur, vib=0.004):
    """Lead estilo chiptune: quadrada com harmônicos ímpares limitados."""
    h = [(n, 1 / n) for n in range(1, 16, 2)]
    return aditivo(f, dur, h, vib, 6.0) * env(dur, 0.008, 0.5, 0.6, 0.04) * 0.6


def acorde_curto(f, dur):
    h = [(n, 1 / n) for n in range(1, 12)]
    return aditivo(f, dur, h) * env(dur, 0.002, 0.07, 0.0, 0.02) * 0.35


def timpano(f, dur):
    t = t_de(dur)
    s = np.sin(2 * np.pi * f * t) + 0.5 * np.sin(2 * np.pi * f * 1.5 * t) + 0.25 * np.sin(2 * np.pi * f * 1.98 * t)
    golpe = passa_baixa(rng.uniform(-1, 1, len(t)), 500) * np.exp(-t * 40)
    return (s * np.exp(-t * 2.2) + golpe) * env(dur, 0.002, 10, 1.0, 0.05) * 0.7


def bumbo(_f, dur):
    t = t_de(dur)
    f_t = 45 + 110 * np.exp(-t * 35)
    return np.sin(2 * np.pi * np.cumsum(f_t) / TAXA) * np.exp(-t * 9) * env(dur, 0.001, 10, 1.0, 0.02)


def caixa(_f, dur):
    t = t_de(dur)
    r = rng.uniform(-1, 1, len(t))
    corpo = np.sin(2 * np.pi * 190 * t) * np.exp(-t * 30)
    chiado = (r - passa_baixa(r, 1200)) * np.exp(-t * 16)
    return (corpo * 0.6 + chiado) * 0.7


def chimbal(_f, dur):
    t = t_de(dur)
    r = rng.uniform(-1, 1, len(t))
    return (r - passa_baixa(r, 6000)) * np.exp(-t * 60) * 0.5


def prato(_f, dur):
    t = t_de(dur)
    r = rng.uniform(-1, 1, len(t))
    return (r - passa_baixa(r, 4000)) * np.exp(-t * 2.5) * 0.35


def sino(f, dur):
    """Sino de cristal: parciais inarmônicas que somem devagar (brilho do Abismo)."""
    t = t_de(dur)
    s = np.zeros_like(t)
    for razao, amp, queda in [(1.0, 1.0, 2.2), (2.76, 0.45, 3.5), (5.4, 0.25, 6.0), (8.93, 0.12, 9.0)]:
        if f * razao < NYQUIST * 0.9:
            s += amp * np.sin(2 * np.pi * f * razao * t) * np.exp(-t * queda)
    return s * env(dur, 0.002, 10, 1.0, 0.05) * 0.5


def coro(f, dur):
    """Pad de "vozes": várias serras levemente desafinadas e filtradas, ataque lento."""
    s = np.zeros(int(dur * TAXA))
    for desafino in (-0.006, -0.002, 0.003, 0.007):
        s += aditivo(f * (1 + desafino), dur, [(n, 1 / n ** 1.4) for n in range(1, 7)], 0.004, 4.0 + desafino * 300)
    return passa_baixa(s, 1600) * env(dur, 0.6, 4.0, 0.85, 0.5) * 0.22


def cordas(f, dur):
    """Naipe de cordas: três serras desafinadas, filtradas, com vibrato e arco lento."""
    s = np.zeros(int(dur * TAXA))
    for desafino in (-0.004, 0.0, 0.005):
        s += aditivo(f * (1 + desafino), dur, [(n, 1 / n) for n in range(1, 11)], 0.005, 5.2 + desafino * 120)
    return passa_baixa(s, 2600) * env(dur, 0.28, 4.0, 0.9, 0.3) * 0.17


def cordas_tremolo(f, dur):
    """Cordas em tremolo (arco rápido): tensão."""
    t = t_de(dur)
    return cordas(f, dur) * (0.6 + 0.4 * np.abs(np.sin(2 * np.pi * 6.5 * t)))


def harpa(f, dur):
    """Corda dedilhada: harmônicos que somem mais rápido quanto mais agudos."""
    t = t_de(dur)
    s = np.zeros_like(t)
    for n in range(1, 9):
        if f * n < NYQUIST * 0.9:
            s += np.sin(2 * np.pi * f * n * t * (1 + 0.0004 * n)) * (1 / n ** 1.6) * np.exp(-t * (1.0 + n * 0.8))
    return s * env(dur, 0.003, 10, 1.0, 0.08) * 0.55


def pizzicato(f, dur):
    """Cordas beliscadas: curtinho e redondo."""
    t = t_de(dur)
    s = np.zeros_like(t)
    for n in range(1, 7):
        if f * n < NYQUIST * 0.9:
            s += np.sin(2 * np.pi * f * n * t) * (1 / n ** 1.2) * np.exp(-t * (7 + n * 3))
    return s * env(dur, 0.002, 10, 1.0, 0.03) * 0.6


def trompa(f, dur):
    """Trompa: metal redondo que cresce no ataque (fanfarras e temas heroicos)."""
    t = t_de(dur)
    h = [(1, 1.0), (2, 0.55), (3, 0.35), (4, 0.2), (5, 0.1), (6, 0.05)]
    brilho = np.clip(t / 0.12, 0, 1)
    s = aditivo(f, dur, h[:3], 0.003, 4.5) * (1 - 0.4 * brilho) + aditivo(f, dur, h, 0.003, 4.5) * 0.4 * brilho
    return passa_baixa(s, 2200) * env(dur, 0.06, 3.0, 0.8, 0.15) * 0.45


def fagote(f, dur):
    """Fagote: palheta grave e "engraçada" (os kobolds)."""
    h = [(1, 0.5), (2, 1.0), (3, 0.6), (4, 0.4), (5, 0.3), (6, 0.15), (7, 0.1)]
    return aditivo(f, dur, h, 0.004, 5.5) * env(dur, 0.02, 0.5, 0.55, 0.05) * 0.3


# ------------------------------------------------------------------ montagem

class Faixa:
    """Buffer circular: o que passa do fim volta no começo (loop sem emenda)."""

    def __init__(self, bpm, compassos, tempos=4):
        self.batida = 60.0 / bpm
        self.n = int(round(compassos * tempos * self.batida * TAXA))
        self.buf = np.zeros(self.n)

    def nota(self, instrumento, inicio, duracao, nota=None, vol=1.0, cauda=0.0):
        f = freq(nota) if isinstance(nota, str) else (nota or 0)
        s = instrumento(f, duracao * self.batida + cauda) * vol
        i = int(inicio * self.batida * TAXA)
        idx = (i + np.arange(len(s))) % self.n
        np.add.at(self.buf, idx, s)

    def sequencia(self, instrumento, inicio, notas, vol=1.0, cauda=0.0):
        """notas: lista de (nota_ou_None, duracao_em_tempos)."""
        pos = inicio
        for nota, d in notas:
            if nota:
                self.nota(instrumento, pos, d, nota, vol, cauda)
            pos += d
        return pos

    def sala(self, mistura=0.25):
        """Reverberação simples (ecos curtos), também circular."""
        seco = self.buf.copy()
        for atraso, ganho in [(0.029, 0.5), (0.041, 0.45), (0.067, 0.4), (0.089, 0.35),
                              (0.113, 0.3), (0.149, 0.25), (0.191, 0.2), (0.239, 0.15)]:
            self.buf += np.roll(seco, int(atraso * TAXA)) * ganho * mistura
        seco = self.buf.copy()
        for atraso, ganho in [(0.31, 0.3), (0.43, 0.2)]:
            self.buf += np.roll(passa_baixa(seco, 2000), int(atraso * TAXA)) * ganho * mistura


def salvar(nome, x, volume=0.8):
    x = x / (np.max(np.abs(x)) or 1) * volume
    dados = (np.clip(x, -1, 1) * 32767).astype("<i2").tobytes()
    n = len(x)
    fmt = struct.pack("<HHIIHH", 1, 1, TAXA, TAXA * 2, 2, 16)
    # chunk "smpl" com um loop do início ao fim: a Godot importa já em loop
    smpl = struct.pack("<9I", 0, 0, int(1e9 / TAXA), 60, 0, 0, 0, 1, 0)
    smpl += struct.pack("<6I", 0, 0, 0, n - 1, 0, 0)
    corpo = (b"WAVE" + b"fmt " + struct.pack("<I", len(fmt)) + fmt
             + b"smpl" + struct.pack("<I", len(smpl)) + smpl
             + b"data" + struct.pack("<I", len(dados)) + dados)
    PASTA.mkdir(parents=True, exist_ok=True)
    (PASTA / f"{nome}.wav").write_bytes(b"RIFF" + struct.pack("<I", len(corpo)) + corpo)
    print(f"  {nome}.wav  ({n / TAXA:.1f}s, loop)")


# ------------------------------------------------------------------ faixas

def sala_do_trono():
    """Ré menor, lenta e solene: o salão do Imperador Zork."""
    f = Faixa(bpm=84, compassos=16)
    # (acorde do órgão, baixo, notas do arpejo)
    harmonia = [
        (["D4", "F4", "A4"], "D2", ["D4", "F4", "A4", "D5"]),
        (["D4", "F4", "Bb4"], "Bb1", ["Bb3", "D4", "F4", "Bb4"]),
        (["D4", "G4", "Bb4"], "G1", ["G3", "Bb3", "D4", "G4"]),
        (["C#4", "E4", "A4"], "A1", ["A3", "C#4", "E4", "A4"]),
        (["D4", "F4", "A4"], "D2", ["D4", "F4", "A4", "D5"]),
        (["C4", "F4", "A4"], "F1", ["F3", "A3", "C4", "F4"]),
        (["D4", "G4", "Bb4"], "G1", ["G3", "Bb3", "D4", "G4"]),
        (["C#4", "E4", "A4"], "A1", ["A3", "C#4", "E4", "A4"]),
        (["D4", "F4", "Bb4"], "Bb1", ["Bb3", "D4", "F4", "Bb4"]),
        (["C4", "F4", "A4"], "F1", ["F3", "A3", "C4", "F4"]),
        (["D4", "G4", "Bb4"], "G1", ["G3", "Bb3", "D4", "G4"]),
        (["D4", "F4", "A4"], "D2", ["D4", "F4", "A4", "D5"]),
        (["D4", "F4", "Bb4"], "Bb1", ["Bb3", "D4", "F4", "Bb4"]),
        (["C4", "E4", "G4"], "C2", ["C4", "E4", "G4", "C5"]),
        (["C#4", "E4", "A4"], "A1", ["A3", "C#4", "E4", "A4"]),
        (["C#4", "G4", "A4"], "A1", ["A3", "C#4", "E4", "G4"]),
    ]
    padrao = [0, 1, 2, 3, 2, 1, 0, 1]
    for c, (acorde, baixo, arp) in enumerate(harmonia):
        ini = c * 4
        for n in acorde:
            f.nota(orgao, ini, 4, n, 0.28, cauda=0.3)
        f.nota(baixo_suave, ini, 2, baixo, 0.6)
        f.nota(baixo_suave, ini + 2, 2, baixo, 0.45)
        for k, i in enumerate(padrao):
            f.nota(cravo, ini + k * 0.5, 0.5, arp[i], 0.22 if k % 2 else 0.3, cauda=0.6)
        if c % 2 == 0:
            f.nota(timpano, ini, 2, baixo[:-1] + "2", 0.5)
    # rufar do tímpano chegando ao fim (volta para o começo)
    for k in range(8):
        f.nota(timpano, 15 * 4 + 2 + k * 0.25, 0.25, "A1", 0.15 + k * 0.03)

    # melodia na segunda metade (compassos 9 a 16)
    melodia = [
        ("F5", 2), ("D5", 1), ("Bb4", 1),
        ("C5", 2), ("A4", 1), ("C5", 1),
        ("D5", 1.5), ("C5", 0.5), ("Bb4", 1), ("G4", 1),
        ("A4", 4),
        ("D5", 2), ("F5", 2),
        ("E5", 2), ("G5", 1), ("E5", 1),
        ("C#5", 2), ("E5", 2),
        ("A4", 2), ("G4", 1), ("E4", 1),
    ]
    f.sequencia(flauta, 8 * 4, melodia, 0.32, cauda=0.15)
    # uma resposta discreta na primeira metade
    f.sequencia(flauta, 4 * 4, [("A4", 2), ("D5", 2), ("C5", 3), (None, 1), ("Bb4", 2), ("A4", 1), ("G4", 1), ("A4", 4)], 0.2, cauda=0.15)
    # trompa dobra a melodia uma oitava abaixo; cordas sustentam a segunda metade
    f.sequencia(trompa, 8 * 4, [((n[:-1] + str(int(n[-1]) - 1)) if n else None, d) for n, d in melodia], 0.22, cauda=0.2)
    for c in range(8, 16):
        acorde = harmonia[c][0]
        for n in acorde:
            f.nota(cordas, c * 4, 4, n, 0.3, cauda=0.3)
    # fanfarra curta de trompas abrindo o salão
    f.sequencia(trompa, 0, [("D4", 0.5), ("D4", 0.5), ("A4", 2), ("F4", 1)], 0.25)
    f.sala(0.35)
    return f.buf


def combate():
    """Lá menor, 150 BPM: batalha contra os mercenários."""
    f = Faixa(bpm=150, compassos=24)
    secao_a = [("A", "Am"), ("A", "Am"), ("F", "F"), ("G", "G"),
               ("A", "Am"), ("A", "Am"), ("F", "F"), ("E", "E")]
    secao_b = [("D", "Dm"), ("D", "Dm"), ("A", "Am"), ("A", "Am"),
               ("F", "F"), ("G", "G"), ("E", "E"), ("E", "E")]
    acordes = {"Am": ["A3", "C4", "E4"], "F": ["F3", "A3", "C4"], "G": ["G3", "B3", "D4"],
               "E": ["E3", "G#3", "B3"], "Dm": ["D3", "F3", "A3"]}
    graus = secao_a + secao_b + secao_a

    for c, (raiz, acorde) in enumerate(graus):
        ini = c * 4
        oit = "1" if raiz in "GA" else "2"
        r1 = raiz + oit
        r2 = raiz + str(int(oit) + 1)
        for k, n in enumerate([r1, r1, r2, r1, r1, r2, r1, r2]):
            f.nota(baixo_pulsado, ini + k * 0.5, 0.5, n, 0.5)
        # acordes curtos no contratempo
        for k in (0.5, 1.5, 2.5, 3.5):
            for n in acordes[acorde]:
                f.nota(acorde_curto, ini + k, 0.4, n, 0.3)
        # bateria
        for k in (0, 1.5, 2):
            f.nota(bumbo, ini + k, 0.5, None, 0.9)
        for k in (1, 3):
            f.nota(caixa, ini + k, 0.4, None, 0.6)
        for k in range(8):
            f.nota(chimbal, ini + k * 0.5, 0.2, None, 0.35 if k % 2 else 0.22)
        if c in (0, 8, 16):
            f.nota(prato, ini, 4, None, 0.6)
    # virada de caixa no fim de cada seção
    for fim in (8, 16, 24):
        for k in range(4):
            f.nota(caixa, (fim - 1) * 4 + 2 + k * 0.5, 0.3, None, 0.35 + k * 0.08)

    melodia_a = [
        ("A4", .5), ("C5", .5), ("E5", 1), ("D5", .5), ("C5", .5), ("D5", 1),
        ("E5", 1.5), ("D5", .5), ("C5", 1), ("B4", 1),
        ("A4", .5), ("C5", .5), ("F5", 1), ("E5", 1), ("C5", 1),
        ("D5", 1.5), ("B4", .5), ("G4", 1), ("B4", 1),
        ("A4", .5), ("C5", .5), ("E5", 1), ("A5", 1), ("G5", 1),
        ("E5", 2), ("C5", 1), ("E5", 1),
        ("F5", 1), ("E5", 1), ("D5", 1), ("C5", 1),
        ("B4", 2), ("G#4", 1), ("E4", 1),
    ]
    melodia_b = [
        ("D5", 1), ("F5", 1), ("A5", 1.5), ("G5", .5),
        ("F5", 1), ("E5", 1), ("D5", 2),
        ("C5", 1), ("E5", 1), ("A5", 1.5), ("G5", .5),
        ("E5", 3), ("D5", 1),
        ("C5", 1), ("D5", 1), ("F5", 1), ("A5", 1),
        ("G5", 1.5), ("F5", .5), ("D5", 1), ("B4", 1),
        ("G#4", 1), ("B4", 1), ("E5", 1), ("G#5", 1),
        ("B5", 2), ("E5", 1), ("B4", 1),
    ]
    f.sequencia(pulso, 0, melodia_a, 0.35)
    f.sequencia(pulso, 32, melodia_b, 0.35)
    f.sequencia(pulso, 64, melodia_a, 0.3)
    # na repetição, uma segunda voz uma oitava abaixo dá mais peso
    oitava_abaixo = [((n[:-1] + str(int(n[-1]) - 1)) if n else None, d) for n, d in melodia_a]
    f.sequencia(pulso, 64, oitava_abaixo, 0.18)
    # seção B: cordas em síncope; volta do A: trompas em contracanto
    for c in range(8, 16):
        raiz, acorde = graus[c]
        for k in (0, 1.5, 3):
            for n in acordes[acorde]:
                f.nota(cordas, c * 4 + k, 1.0, n[:-1] + str(int(n[-1]) + 1), 0.35)
    contracanto = [("E4", 4), ("E4", 4), ("F4", 4), ("G4", 4), ("A4", 4), ("C5", 4), ("A4", 4), ("G#4", 4)]
    f.sequencia(trompa, 64, contracanto, 0.3, cauda=0.1)
    f.sala(0.18)
    return f.buf


def tela_inicial():
    """Ré menor, 70 BPM: tema do menu principal, misterioso e solene (vozes e sinos de cristal)."""
    f = Faixa(bpm=70, compassos=16)
    harmonia = [("Dm", "D2"), ("Bb", "Bb1"), ("Gm", "G1"), ("A", "A1"),
                ("Dm", "D2"), ("F", "F1"), ("Gm", "G1"), ("A", "A1"),
                ("Bb", "Bb1"), ("F", "F1"), ("Gm", "G1"), ("Dm", "D2"),
                ("Bb", "Bb1"), ("C", "C2"), ("A", "A1"), ("A", "A1")]
    acordes = {"Dm": ["D3", "F3", "A3", "D4"], "Bb": ["D3", "F3", "Bb3", "D4"], "Gm": ["D3", "G3", "Bb3", "D4"],
               "A": ["C#3", "E3", "A3", "E4"], "F": ["C3", "F3", "A3", "C4"], "C": ["C3", "E3", "G3", "C4"]}
    for c, (acorde, baixo) in enumerate(harmonia):
        ini = c * 4
        for n in acordes[acorde]:
            f.nota(coro, ini, 4, n, 0.5, cauda=0.6)
        f.nota(baixo_suave, ini, 4, baixo, 0.55)
        if c % 4 == 0:
            f.nota(timpano, ini, 3, baixo[:-1] + "2", 0.45)
    # sinos de cristal: notas soltas do acorde, como gotas caindo
    gotas = ["A5", "D6", "F5", "E6", "D6", "A5", "C6", "A5"]
    for k in range(32):
        if k % 3 != 1:
            f.nota(sino, k * 2 + (0.5 if k % 2 else 0), 2, gotas[k % len(gotas)], 0.18, cauda=1.5)
    # melodia (segunda metade)
    melodia = [("A4", 2), ("D5", 1), ("F5", 1), ("E5", 3), ("D5", 1), ("C#5", 2), ("E5", 2), ("A4", 4),
               ("Bb4", 2), ("A4", 1), ("G4", 1), ("A4", 3), ("F4", 1), ("G4", 2), ("A4", 1), ("Bb4", 1), ("A4", 4)]
    f.sequencia(flauta, 8 * 4, melodia, 0.3, cauda=0.3)
    # cordas graves sob a melodia e um glissando de harpa a cada quatro compassos
    for c in range(8, 16):
        for n in acordes[harmonia[c][0]][1:3]:
            f.nota(cordas, c * 4, 4, n, 0.32, cauda=0.4)
    for c in range(0, 16, 4):
        notas = acordes[harmonia[c][0]]
        subida = [n[:-1] + str(int(n[-1]) + o) for o in (1, 2) for n in notas]
        for k, n in enumerate(subida):
            f.nota(harpa, c * 4 + k * 0.17, 3, n, 0.2, cauda=1.0)
    f.sala(0.45)
    return f.buf


def masmorra():
    """Lá menor (dórico), 64 BPM: exploração das salas — eco de caverna, gotas e um tema distante."""
    f = Faixa(bpm=64, compassos=24)
    graus = [("A1", ["A2", "E3"]), ("A1", ["A2", "E3"]), ("G1", ["G2", "D3"]), ("F1", ["F2", "C3"]),
             ("A1", ["A2", "E3"]), ("D2", ["D3", "A3"]), ("G1", ["G2", "D3"]), ("E1", ["E2", "B2"])] * 2
    # seção C (compassos 17 a 24): mais aberta, com trompa distante
    graus += [("F1", ["F2", "C3"]), ("G1", ["G2", "D3"]), ("A1", ["A2", "E3"]), ("A1", ["A2", "E3"]),
              ("D2", ["D3", "A3"]), ("E1", ["E2", "B2"]), ("F1", ["F2", "C3"]), ("E1", ["E2", "B2"])]
    for c, (baixo, quinta) in enumerate(graus):
        ini = c * 4
        f.nota(baixo_suave, ini, 4, baixo, 0.6)
        for n in quinta:
            f.nota(coro, ini, 4, n, 0.35, cauda=0.5)
        # pulso discreto (passos ao longe)
        f.nota(timpano, ini, 1, baixo[:-1] + "2", 0.12)
        f.nota(timpano, ini + 2, 1, baixo[:-1] + "2", 0.08)
    # gotas de cristal em escala dórica, em lugares fixos (o loop soa sempre igual)
    escala = ["A5", "C6", "D6", "E6", "G5", "B5", "F#5"]
    lugares = [0.5, 3, 5.5, 9, 10.5, 14, 17.5, 20, 23, 26.5, 29, 33, 35.5, 38, 42.5, 45, 49, 51.5, 54, 58.5, 61,
               65, 69.5, 74, 77, 81.5, 86, 89, 93.5]
    for k, pos in enumerate(lugares):
        f.nota(sino, pos, 2, escala[(k * 3) % len(escala)], 0.14, cauda=1.8)
    tema = [("E4", 1.5), ("D4", 0.5), ("C4", 1), ("D4", 1), ("A3", 4), ("C4", 1), ("D4", 1), ("E4", 1), ("G4", 1), ("F#4", 4)]
    f.sequencia(flauta, 16, tema, 0.22, cauda=0.3)
    f.sequencia(flauta, 48, tema, 0.18, cauda=0.3)
    # cordas bem baixas no segundo bloco; harpa em arpejos lentos
    for c in range(8, 24):
        for n in graus[c][1]:
            f.nota(cordas, c * 4, 4, n[:-1] + str(int(n[-1]) + 1), 0.22, cauda=0.4)
    for c in range(0, 24, 2):
        raiz = graus[c][1][0]
        arp = [raiz[:-1] + "3", graus[c][1][1][:-1] + "3", raiz[:-1] + "4"]
        for k, n in enumerate(arp):
            f.nota(harpa, c * 4 + 1 + k * 0.5, 2, n, 0.16, cauda=1.0)
    chamado = [("E4", 2), ("D4", 1), ("C4", 1), ("B3", 4), ("C4", 2), ("D4", 1), ("E4", 1), ("A3", 4),
               ("F4", 2), ("E4", 1), ("D4", 1), ("B3", 4), ("C4", 2), ("D4", 2), ("E4", 4)]
    f.sequencia(trompa, 64, chamado, 0.2, cauda=0.3)
    f.sala(0.5)
    return f.buf


def misterio():
    """Mi frígio, 76 BPM: biblioteca saqueada e prisões — cravo inquieto sobre órgão grave."""
    f = Faixa(bpm=76, compassos=16)
    graus = [("E2", ["E3", "G3", "B3"]), ("F2", ["F3", "A3", "C4"]), ("E2", ["E3", "G3", "B3"]), ("D2", ["D3", "F3", "A3"]),
             ("C2", ["C3", "E3", "G3"]), ("F2", ["F3", "A3", "C4"]), ("E2", ["E3", "G#3", "B3"]), ("E2", ["E3", "G#3", "B3"])] * 2
    for c, (baixo, acorde) in enumerate(graus):
        ini = c * 4
        for n in acorde:
            f.nota(orgao, ini, 4, n, 0.16, cauda=0.3)
        f.nota(baixo_suave, ini, 2, baixo, 0.5)
        f.nota(baixo_suave, ini + 2.5, 1.5, baixo, 0.35)
        arpejo = [acorde[0], acorde[1], acorde[2], acorde[1]] * 2
        for k, n in enumerate(arpejo):
            oit = n[:-1] + str(int(n[-1]) + 1)
            f.nota(cravo, ini + k * 0.5, 0.5, oit, 0.2 if k % 2 else 0.26, cauda=0.4)
    tema = [("B4", 1), ("C5", 1), ("B4", 1), ("A4", 1), ("G#4", 2), ("E4", 2),
            ("F4", 1), ("G#4", 1), ("A4", 1), ("B4", 1), ("E4", 4)]
    f.sequencia(flauta, 32, tema, 0.26, cauda=0.2)
    f.sequencia(flauta, 48, tema, 0.22, cauda=0.2)
    # pizzicato andando no grave (passos furtivos) e cordas em tremolo no fim de cada frase
    for c, (baixo, acorde) in enumerate(graus):
        andando = [acorde[0], acorde[2], acorde[1], acorde[2]]
        for k, n in enumerate(andando):
            f.nota(pizzicato, c * 4 + k + 0.5, 0.5, n[:-1] + str(int(n[-1]) - 1), 0.4)
        if c % 4 == 3:
            for n in acorde:
                f.nota(cordas_tremolo, c * 4, 4, n[:-1] + str(int(n[-1]) + 1), 0.28, cauda=0.3)
    f.sala(0.35)
    return f.buf


def chefe():
    """Ré menor, 168 BPM: confronto final com o Mercenário Líder — mais pesado que o combate comum."""
    f = Faixa(bpm=168, compassos=24)
    sec_a = ["Dm", "Dm", "Bb", "C", "Dm", "Dm", "Gm", "A"]
    sec_b = ["Gm", "Gm", "Dm", "Dm", "Bb", "C", "A", "A"]
    acordes = {"Dm": ["D3", "F3", "A3"], "Bb": ["Bb2", "D3", "F3"], "C": ["C3", "E3", "G3"],
               "Gm": ["G2", "Bb2", "D3"], "A": ["A2", "C#3", "E3"]}
    raizes = {"Dm": "D", "Bb": "Bb", "C": "C", "Gm": "G", "A": "A"}
    graus = sec_a + sec_b + sec_a
    for c, ac in enumerate(graus):
        ini = c * 4
        r = raizes[ac]
        r1, r2 = r + "1", r + "2"
        for k in range(8):
            f.nota(baixo_pulsado, ini + k * 0.5, 0.5, r2 if k % 4 == 2 else r1, 0.55)
        for k in (0, 1.5, 3):
            for n in acordes[ac]:
                f.nota(orgao, ini + k, 0.9, n, 0.14)
        for k in (0, 0.75, 2, 2.75):
            f.nota(bumbo, ini + k, 0.5, None, 0.95)
        for k in (1, 3):
            f.nota(caixa, ini + k, 0.4, None, 0.65)
        for k in range(8):
            f.nota(chimbal, ini + k * 0.5, 0.2, None, 0.3 if k % 2 else 0.18)
        if c % 4 == 0:
            f.nota(timpano, ini, 2, r + "2", 0.6)
            f.nota(prato, ini, 4, None, 0.55)
    for fim in (8, 16, 24):
        for k in range(8):
            f.nota(timpano, (fim - 1) * 4 + 2 + k * 0.25, 0.25, "A1", 0.25 + k * 0.05)
    tema_a = [("D5", 1), ("A4", .5), ("D5", .5), ("F5", 1), ("E5", 1), ("D5", 1), ("C5", 1), ("Bb4", 2),
              ("A4", 1), ("C5", 1), ("E5", 1.5), ("D5", .5), ("C5", 2), ("A4", 2),
              ("D5", 1), ("F5", 1), ("A5", 1.5), ("G5", .5), ("F5", 1), ("E5", 1), ("D5", 2),
              ("Bb4", 1), ("D5", 1), ("G5", 2), ("E5", 1), ("C#5", 1), ("A4", 2)]
    tema_b = [("G5", 2), ("F5", 1), ("D5", 1), ("Bb4", 2), ("D5", 2),
              ("A5", 2), ("G5", 1), ("F5", 1), ("D5", 4),
              ("F5", 1), ("E5", 1), ("D5", 1), ("C5", 1), ("E5", 2), ("G5", 2),
              ("E5", 1.5), ("F5", .5), ("E5", 1), ("C#5", 1), ("A4", 4)]
    f.sequencia(pulso, 0, tema_a, 0.33)
    f.sequencia(pulso, 32, tema_b, 0.33)
    f.sequencia(pulso, 64, tema_a, 0.3)
    f.sequencia(pulso, 64, [((n[:-1] + str(int(n[-1]) - 1)) if n else None, d) for n, d in tema_a], 0.17)
    # cordas em tremolo o tempo todo; trompas em B; coro dramático no último bloco
    for c, ac in enumerate(graus):
        for n in acordes[ac]:
            f.nota(cordas_tremolo, c * 4, 4, n[:-1] + str(int(n[-1]) + 1), 0.22, cauda=0.2)
        if c >= 16:
            for n in acordes[ac]:
                f.nota(coro, c * 4, 4, n[:-1] + str(int(n[-1]) + 1), 0.3, cauda=0.3)
    f.sequencia(trompa, 32, [((n[:-1] + str(int(n[-1]) - 1)) if n else None, d) for n, d in tema_b], 0.3, cauda=0.1)
    f.sala(0.2)
    return f.buf


def kobolds():
    """Fá maior, 116 BPM: a sala dos comerciantes kobolds e a loja — saltitante e meio atrapalhada."""
    f = Faixa(bpm=116, compassos=16)
    graus = ["F", "F", "C7", "F", "Bb", "F", "C7", "F", "Dm", "Gm", "C7", "F", "Bb", "C7", "F", "C7"]
    acordes = {"F": ["F3", "A3", "C4"], "C7": ["E3", "G3", "Bb3"], "Bb": ["F3", "Bb3", "D4"],
               "Dm": ["F3", "A3", "D4"], "Gm": ["G3", "Bb3", "D4"]}
    raiz = {"F": ("F2", "C2"), "C7": ("C2", "G1"), "Bb": ("Bb1", "F2"), "Dm": ("D2", "A1"), "Gm": ("G1", "D2")}
    for c, g in enumerate(graus):
        ini = c * 4
        r, q = raiz[g]
        # "um-pá": fagote no 1 e 3, acordes beliscados no 2 e 4
        f.nota(fagote, ini, 0.8, r, 0.55)
        f.nota(fagote, ini + 2, 0.8, q, 0.5)
        for k in (1, 3):
            for n in acordes[g]:
                f.nota(pizzicato, ini + k, 0.5, n, 0.32)
        for k in range(8):
            f.nota(chimbal, ini + k * 0.5, 0.1, None, 0.16 if k % 2 else 0.08)
        if c % 4 == 3:
            f.nota(caixa, ini + 3.5, 0.3, None, 0.3)
    tema_a = [("C5", .5), ("A4", .5), ("C5", .5), ("F5", .5), ("E5", .5), ("F5", .5), (None, 1),
              ("A5", 1), ("G5", .5), ("F5", .5), ("E5", .5), ("D5", .5), ("C5", 1),
              ("Bb4", .5), ("C5", .5), ("D5", .5), ("E5", .5), ("G5", 1), ("E5", 1),
              ("F5", 1), ("C5", 1), ("A4", 1), (None, 1),
              ("D5", .5), ("F5", .5), ("Bb5", 1), ("A5", .5), ("G5", .5), ("F5", 1),
              ("C5", .5), ("F5", .5), ("A5", 1), ("G5", .5), ("F5", .5), ("E5", 1),
              ("G5", .5), ("F5", .5), ("E5", .5), ("D5", .5), ("C5", 1), ("Bb4", 1),
              ("A4", 2), (None, 2)]
    resposta = [("D3", 1), ("F3", .5), ("A3", .5), ("D4", 1), ("A3", 1),
                ("G3", 1), ("Bb3", .5), ("D4", .5), ("G3", 1), (None, 1),
                ("C3", .5), ("E3", .5), ("G3", .5), ("Bb3", .5), ("C4", 1), ("G3", 1),
                ("A3", 1), ("F3", 1), ("C3", 2)]
    final = [("F5", .5), ("D5", .5), ("Bb4", .5), ("D5", .5), ("F5", 1), ("Bb5", 1),
             ("G5", .5), ("E5", .5), ("C5", .5), ("E5", .5), ("G5", 1), ("Bb5", 1),
             ("A5", 1), ("F5", 1), ("C5", 1), ("A4", 1),
             ("G4", .5), ("A4", .5), ("Bb4", .5), ("B4", .5), ("C5", 2)]
    f.sequencia(flauta, 0, [(n, d * 0.85 if n else d) for n, d in tema_a], 0.3)
    f.sequencia(fagote, 32, resposta, 0.5)
    f.sequencia(sino, 32, [("A5", 4), ("Bb5", 4), ("Bb5", 4), ("A5", 4)], 0.08, cauda=1.0)
    f.sequencia(flauta, 48, [(n, d * 0.85 if n else d) for n, d in final], 0.3)
    f.sala(0.25)
    return f.buf


def conclusao():
    """Dó maior, 100 BPM: fanfarra da fase concluída — trompas, cordas e tímpanos."""
    f = Faixa(bpm=100, compassos=12)
    graus = ["C", "C", "F", "C", "Am", "F", "G", "G", "F", "G", "C", "G7"]
    acordes = {"C": ["C4", "E4", "G4"], "F": ["C4", "F4", "A4"], "G": ["B3", "D4", "G4"],
               "Am": ["C4", "E4", "A4"], "G7": ["B3", "F4", "G4"]}
    baixos = {"C": "C2", "F": "F1", "G": "G1", "Am": "A1", "G7": "G1"}
    for c, g in enumerate(graus):
        ini = c * 4
        for n in acordes[g]:
            f.nota(cordas, ini, 4, n, 0.4, cauda=0.3)
        f.nota(baixo_suave, ini, 2, baixos[g], 0.55)
        f.nota(baixo_suave, ini + 2, 2, baixos[g], 0.45)
        # harpa em colcheias
        arp = acordes[g] + [acordes[g][0][:-1] + "5"]
        for k in range(8):
            f.nota(harpa, ini + k * 0.5, 1, arp[[0, 1, 2, 3, 2, 1, 2, 3][k]], 0.14, cauda=0.6)
        # marcha leve
        for k in (0, 2):
            f.nota(timpano, ini + k, 1, baixos[g][:-1] + "2", 0.35)
        for k in (1, 3, 3.5):
            f.nota(caixa, ini + k, 0.3, None, 0.18)
        if c in (0, 8):
            f.nota(prato, ini, 4, None, 0.4)
    for fim in (8, 12):
        for k in range(8):
            f.nota(timpano, (fim - 1) * 4 + 2 + k * 0.25, 0.25, "G1", 0.15 + k * 0.035)
    tema = [("G4", .5), ("G4", .5), ("C5", 1.5), ("E5", .5), ("G5", 1),
            ("E5", 2), ("C5", 1), ("G4", 1),
            ("A4", 1), ("C5", 1), ("F5", 1.5), ("E5", .5),
            ("E5", 2), ("D5", 1), ("C5", 1),
            ("C5", 1), ("E5", 1), ("A5", 1.5), ("G5", .5),
            ("F5", 1), ("E5", 1), ("D5", 1), ("C5", 1),
            ("D5", 2), ("G4", 1), ("B4", 1),
            ("D5", 4),
            ("C5", 1), ("F5", 1), ("A5", 2),
            ("B4", 1), ("D5", 1), ("G5", 2),
            ("G5", 1), ("E5", 1), ("C5", 2),
            ("D5", 1), ("B4", 1), ("G4", 2)]
    f.sequencia(trompa, 0, tema, 0.45, cauda=0.15)
    f.sequencia(trompa, 0, [((n[:-1] + str(int(n[-1]) - 1)) if n else None, d) for n, d in tema], 0.2, cauda=0.15)
    f.sequencia(flauta, 32, [("C6", 4), ("B5", 4), ("C6", 2), ("G5", 2), ("B5", 4)], 0.16, cauda=0.2)
    f.sala(0.35)
    return f.buf


def tensao():
    """Lá menor, 96 BPM: perigo à vista (antes do resgate, depois da emboscada, a sala final)."""
    f = Faixa(bpm=96, compassos=12)
    graus = ["Am", "Am", "Bb", "Am", "Dm", "Dm", "E", "E", "F", "F", "E", "E"]
    acordes = {"Am": ["A3", "C4", "E4"], "Bb": ["Bb3", "D4", "F4"], "Dm": ["A3", "D4", "F4"],
               "E": ["G#3", "B3", "E4"], "F": ["A3", "C4", "F4"]}
    ostinato = {"Am": ["A2", "A2", "C3", "A2", "Bb2", "A2", "E3", "A2"],
                "Bb": ["Bb2", "Bb2", "D3", "Bb2", "A2", "Bb2", "F3", "Bb2"],
                "Dm": ["D2", "D2", "F2", "D2", "Eb2", "D2", "A2", "D2"],
                "E": ["E2", "E2", "G#2", "E2", "F2", "E2", "B2", "E2"],
                "F": ["F2", "F2", "A2", "F2", "Gb2", "F2", "C3", "F2"]}
    for c, g in enumerate(graus):
        ini = c * 4
        for k, n in enumerate(ostinato[g]):
            f.nota(pizzicato, ini + k * 0.5, 0.5, n, 0.55 if k % 4 == 0 else 0.4)
        for n in acordes[g]:
            f.nota(cordas_tremolo, ini, 4, n, 0.3, cauda=0.2)
        # batimento: dois golpes graves, como um coração
        f.nota(bumbo, ini, 0.5, None, 0.55)
        f.nota(bumbo, ini + 0.5, 0.5, None, 0.35)
        f.nota(bumbo, ini + 2, 0.5, None, 0.5)
        f.nota(bumbo, ini + 2.5, 0.5, None, 0.3)
        if c % 4 == 0:
            f.nota(timpano, ini, 3, ostinato[g][0][:-1] + "2", 0.35)
    for k in range(8):
        f.nota(timpano, 11 * 4 + 2 + k * 0.25, 0.25, "E2", 0.12 + k * 0.03)
    motivo = [(None, 16), ("A3", 2), ("C4", 1), ("B3", 1), ("Bb3", 4), ("A3", 2), ("G#3", 2), ("E3", 4),
              ("F3", 2), ("A3", 2), ("C4", 4), ("B3", 2), ("G#3", 2), ("E3", 4)]
    f.sequencia(trompa, 0, motivo, 0.32, cauda=0.2)
    f.sequencia(sino, 0, [("E6", 8), ("F6", 8), (None, 16), ("E6", 8), ("D#6", 8)], 0.07, cauda=2.0)
    f.sala(0.4)
    return f.buf


def descanso():
    """Fá maior, 72 BPM: um momento de calma na cela, com Thyr na equipe — harpa e flauta."""
    f = Faixa(bpm=72, compassos=16)
    graus = ["F", "Am", "Bb", "C", "F", "Dm", "Gm", "C", "Bb", "F", "Gm", "Dm", "Bb", "C", "F", "F"]
    acordes = {"F": ["F3", "A3", "C4", "E4"], "Am": ["E3", "A3", "C4", "E4"], "Bb": ["F3", "Bb3", "D4", "A4"],
               "C": ["E3", "G3", "C4", "D4"], "Dm": ["F3", "A3", "D4", "E4"], "Gm": ["G3", "Bb3", "D4", "F4"]}
    baixos = {"F": "F2", "Am": "A1", "Bb": "Bb1", "C": "C2", "Dm": "D2", "Gm": "G1"}
    for c, g in enumerate(graus):
        ini = c * 4
        ac = acordes[g]
        for k, i in enumerate([0, 1, 2, 3, 2, 1, 2, 1]):
            n = ac[i] if k < 4 else ac[i][:-1] + str(int(ac[i][-1]) + (1 if k == 4 else 0))
            f.nota(harpa, ini + k * 0.5, 1.5, n, 0.26 if k == 0 else 0.18, cauda=1.0)
        f.nota(baixo_suave, ini, 4, baixos[g], 0.4)
        for n in ac[1:3]:
            f.nota(cordas, ini, 4, n, 0.2, cauda=0.4)
    viola = [("A4", 4), ("A4", 2), ("G4", 2), ("Bb4", 4), ("G4", 4)]
    f.sequencia(cordas, 16, viola, 0.32, cauda=0.3)
    melodia = [("F5", 2), ("D5", 1), ("C5", 1), ("C5", 2), ("A4", 2),
               ("Bb4", 1), ("D5", 1), ("G5", 1.5), ("F5", .5), ("D5", 3), (None, 1),
               ("D5", 1), ("F5", 1), ("Bb5", 1.5), ("A5", .5), ("G5", 2), ("E5", 1), ("C5", 1),
               ("F5", 4), (None, 2), ("C5", 1), ("A4", 1)]
    f.sequencia(flauta, 32, melodia, 0.3, cauda=0.3)
    for pos, n in [(6, "C6"), (22, "A5"), (38, "F6"), (54, "C6")]:
        f.nota(sino, pos, 2, n, 0.1, cauda=2.0)
    f.sala(0.45)
    return f.buf


FAIXAS = [sala_do_trono, combate, tela_inicial, masmorra, misterio, chefe, kobolds, conclusao, tensao, descanso]

if __name__ == "__main__":
    filtro = sys.argv[1:]
    print(f"Gerando em {PASTA}")
    for faixa in FAIXAS:
        if filtro and faixa.__name__ not in filtro:
            continue
        salvar(faixa.__name__, faixa())
