"""Gera a trilha sonora PROVISÓRIA do jogo em audio/musica/ (WAV 16-bit, 22.05 kHz, mono).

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
    f.sala(0.18)
    return f.buf


FAIXAS = [sala_do_trono, combate]

if __name__ == "__main__":
    filtro = sys.argv[1:]
    print(f"Gerando em {PASTA}")
    for faixa in FAIXAS:
        if filtro and faixa.__name__ not in filtro:
            continue
        salvar(faixa.__name__, faixa())
