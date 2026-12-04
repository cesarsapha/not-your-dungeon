"""Gera os efeitos sonoros do jogo em audio/sfx/ (WAV 16-bit, 44.1 kHz, mono).

Todos os sons são sintetizados aqui mesmo (sem arquivos de terceiros), então não há
problema de licença. A ideia é ter som no jogo já; quando a equipe gravar ou escolher
sons definitivos, basta substituir o .wav com o MESMO nome (o jogo procura pelo nome).

Uso:  python ferramentas/gerar_sfx.py            (gera todos)
      python ferramentas/gerar_sfx.py passo combo (gera só os indicados; prefixo vale)

Requer numpy.
"""
import sys
import wave
from pathlib import Path

import numpy as np

TAXA = 44100
PASTA = Path(__file__).resolve().parent.parent / "audio" / "sfx"
rng = np.random.default_rng(7)


# ------------------------------------------------------------------ primitivas

def t_de(dur):
    return np.arange(int(dur * TAXA)) / TAXA


def fase(freq, dur):
    """Fase acumulada; freq pode ser número ou array (varredura de tom)."""
    n = int(dur * TAXA)
    f = np.broadcast_to(np.asarray(freq, dtype=float), (n,))
    return 2 * np.pi * np.cumsum(f) / TAXA


def seno(freq, dur):
    return np.sin(fase(freq, dur))


def quadrada(freq, dur, ciclo=0.5):
    return np.where((fase(freq, dur) / (2 * np.pi)) % 1.0 < ciclo, 1.0, -1.0)


def serra(freq, dur):
    return 2 * ((fase(freq, dur) / (2 * np.pi)) % 1.0) - 1


def triangulo(freq, dur):
    return 2 * np.abs(serra(freq, dur)) - 1


def ruido(dur):
    return rng.uniform(-1, 1, int(dur * TAXA))


def varrer(f0, f1, dur, curva=1.0):
    x = np.linspace(0, 1, int(dur * TAXA)) ** curva
    return f0 * (f1 / f0) ** x  # varredura exponencial (soa natural)


def env(dur, ataque=0.005, queda=None, sustentar=0.0):
    """Envelope: sobe em `ataque` s e cai exponencialmente (constante `queda`)."""
    t = t_de(dur)
    queda = queda if queda is not None else dur / 4
    e = np.exp(-np.maximum(t - ataque, 0) / queda) * (1 - sustentar) + sustentar
    e *= np.clip(t / max(ataque, 1e-4), 0, 1)
    fim = min(int(0.004 * TAXA), len(e))  # sem estalo no final
    e[-fim:] *= np.linspace(1, 0, fim)
    return e


def passa_baixa(x, corte):
    """Filtro de 1 polo; corte pode variar no tempo (array)."""
    corte = np.broadcast_to(np.asarray(corte, dtype=float), x.shape)
    a = 1 - np.exp(-2 * np.pi * corte / TAXA)
    y = np.empty_like(x)
    acc = 0.0
    for i in range(len(x)):
        acc += a[i] * (x[i] - acc)
        y[i] = acc
    return y


def passa_banda(x, baixo, alto):
    return passa_baixa(x, alto) - passa_baixa(x, baixo)


def em(total, *partes):
    """Mistura (inicio_em_segundos, sinal) num buffer de `total` segundos."""
    saida = np.zeros(int(total * TAXA))
    for inicio, s in partes:
        i = int(inicio * TAXA)
        s = s[: len(saida) - i]
        saida[i: i + len(s)] += s
    return saida


def metal(freqs, dur, queda):
    """Sino/metal: parciais inarmônicas decaindo."""
    s = sum(seno(f, dur) * env(dur, 0.001, queda * (1 - k * 0.15)) / (k + 1)
            for k, f in enumerate(freqs))
    return s


def salvar(nome, x, volume=0.85):
    pico = np.max(np.abs(x)) or 1.0
    x = np.clip(x / pico * volume, -1, 1)
    PASTA.mkdir(parents=True, exist_ok=True)
    with wave.open(str(PASTA / f"{nome}.wav"), "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(TAXA)
        w.writeframes((x * 32767).astype("<i2").tobytes())
    print(f"  {nome}.wav  ({len(x) / TAXA:.2f}s)")


# ------------------------------------------------------------------ interface

def menu_mover():
    d = 0.045
    return quadrada(880, d, 0.25) * env(d, 0.001, 0.015)


def menu_confirmar():
    a = quadrada(660, 0.05, 0.25) * env(0.05, 0.001, 0.03)
    b = quadrada(990, 0.09, 0.25) * env(0.09, 0.001, 0.04)
    return em(0.14, (0, a), (0.045, b))


def menu_voltar():
    a = quadrada(660, 0.05, 0.25) * env(0.05, 0.001, 0.03)
    b = quadrada(440, 0.09, 0.25) * env(0.09, 0.001, 0.04)
    return em(0.14, (0, a), (0.045, b))


def menu_erro():
    p = passa_baixa(quadrada(140, 0.09), 1800) * env(0.09, 0.002, 0.08, 0.6)
    return em(0.22, (0, p), (0.12, p))


def dialogo_avancar():
    d = 0.06
    return triangulo(varrer(520, 600, d), d) * env(d, 0.002, 0.025)


# ------------------------------------------------------------------ exploração

def _passo(var):
    d = 0.11
    corte = 900 + var * 350
    raspa = passa_baixa(ruido(d), corte) * env(d, 0.002, 0.025)
    baque = seno(varrer(110 + var * 12, 55, d), d) * env(d, 0.001, 0.03)
    return raspa * 1.4 + baque * 0.8


def passo_1(): return _passo(0)
def passo_2(): return _passo(1)
def passo_3(): return _passo(2)
def passo_4(): return _passo(3)


def escada():
    """Descendo a escada: passos que somem + sopro de transição."""
    total = 0.9
    partes = [(0.05 + i * 0.17, _passo(i % 4) * (0.9 - i * 0.18)) for i in range(4)]
    sopro = passa_banda(ruido(0.8), 200, varrer(1800, 300, 0.8)) * env(0.8, 0.3, 0.25)
    return em(total, *partes, (0.1, sopro * 0.8))


# ------------------------------------------------------------------ combate: golpes

def _sopro(dur, f0, f1, largura=0.6):
    """Zunido de arma cortando o ar: ruído com banda varrendo."""
    centro = varrer(f0, f1, dur, 0.7)
    x = passa_banda(ruido(dur), centro * (1 - largura / 2), centro * (1 + largura / 2))
    e = np.sin(np.linspace(0, np.pi, int(dur * TAXA))) ** 2
    return x * e


def ataque_cimitarra():
    d = 0.28
    shing = metal([3100, 4650, 6200], 0.25, 0.08) * 0.12
    return em(d, (0, _sopro(d, 700, 3200)), (0.08, shing))


def ataque_tronco():
    d = 0.36
    return _sopro(d, 250, 900, 0.9)


def ataque_espada():
    d = 0.25
    return em(d, (0, _sopro(d, 900, 2600)), (0.07, metal([2600, 3900], 0.18, 0.06) * 0.1))


def impacto():
    d = 0.2
    corpo = seno(varrer(150, 45, d, 0.5), d) * env(d, 0.001, 0.06)
    estalo = passa_baixa(ruido(d), 2500) * env(d, 0.0005, 0.02)
    return corpo + estalo * 0.9


def impacto_forte():
    d = 0.42
    corpo = seno(varrer(120, 35, d, 0.5), d) * env(d, 0.001, 0.12)
    estalo = passa_baixa(ruido(d), varrer(4000, 400, d)) * env(d, 0.0005, 0.05)
    poeira = passa_baixa(ruido(d), 600) * env(d, 0.01, 0.15) * 0.4
    return corpo * 1.2 + estalo + poeira


def defender():
    d = 0.25
    pano = passa_banda(ruido(0.12), 600, 3000) * env(0.12, 0.02, 0.03)
    clinc = metal([820, 1310, 2140], d, 0.06)
    return em(d, (0, pano * 0.7), (0.06, clinc * 0.6))


def bloqueio():
    d = 0.4
    clang = metal([520, 1340, 2250, 3410], d, 0.12)
    estalo = passa_baixa(ruido(0.03), 5000) * env(0.03, 0.0005, 0.008)
    corpo = seno(varrer(120, 60, 0.12), 0.12) * env(0.12, 0.001, 0.04)
    return em(d, (0, clang), (0, estalo), (0, corpo * 0.6))


def derrotado():
    """Personagem caindo: tom descendo + baque no chão."""
    d = 0.75
    queda = passa_baixa(serra(varrer(300, 70, 0.45), 0.45), 1200) * env(0.45, 0.01, 0.25) * 0.5
    baque = impacto_forte() * 0.9
    return em(d, (0, queda), (0.33, baque))


# ------------------------------------------------------------------ combate: habilidades

def investida_esmeralda():
    """Spike: carga crescente com brilho verde e corte final."""
    d = 0.75
    carga = passa_baixa(serra(varrer(140, 520, 0.45, 1.5), 0.45), varrer(400, 3000, 0.45)) * env(0.45, 0.3, 0.2)
    brilho = sum(seno(f, 0.4) * env(0.4, 0.002, 0.12) for f in (1320, 1660, 1980)) / 3
    corte = _sopro(0.25, 1200, 4500, 0.5)
    return em(d, (0, carga * 0.6), (0.15, brilho * 0.35), (0.42, corte))


def investida_relampago():
    """Gordot: estalo elétrico e disparo veloz."""
    d = 0.65
    zap_f = 200 + rng.uniform(0, 1, int(0.5 * TAXA)) ** 3 * 1800
    zap = quadrada(passa_baixa(zap_f, 60), 0.5, 0.3) * env(0.5, 0.002, 0.18)
    estalos = (rng.uniform(0, 1, int(0.5 * TAXA)) > 0.997) * rng.uniform(-1, 1, int(0.5 * TAXA))
    estalos = passa_baixa(estalos, 6000) * 6
    disparo = _sopro(0.3, 400, 3800, 0.8)
    return em(d, (0, passa_baixa(zap, 3500) * 0.5), (0, estalos * 0.6), (0.3, disparo))


def golpe_maca():
    """Líder: preparação lenta e golpe pesado de cima para baixo."""
    d = 0.5
    return em(d, (0, _sopro(0.5, 150, 700, 1.0) * 1.2),
              (0.02, passa_baixa(seno(varrer(80, 140, 0.45), 0.45), 400) * env(0.45, 0.2, 0.2) * 0.5))


def provocar():
    """Rosnado do Spike ao atrair os ataques."""
    d = 0.6
    t = t_de(d)
    f = 95 + 12 * np.sin(2 * np.pi * 7 * t) + rng.uniform(-6, 6, len(t))
    voz = passa_banda(serra(f, d), 250, 1400) * env(d, 0.04, 0.3)
    aspero = passa_banda(ruido(d), 300, 1200) * env(d, 0.04, 0.25) * 0.4
    return voz + aspero


def pocao():
    """Bolhas subindo e um brilho de cura."""
    d = 0.85
    partes = []
    for i in range(7):
        bd = 0.07
        f0 = 300 + rng.uniform(0, 250)
        partes.append((i * 0.06 + rng.uniform(0, 0.02),
                       seno(varrer(f0, f0 * 2.4, bd), bd) * env(bd, 0.002, 0.025)))
    brilho = sum(seno(f, 0.45) * env(0.45, 0.01, 0.15) for f in (1046, 1318, 1568, 2093)) / 4
    return em(d, *partes, (0.4, brilho * 0.8))


def veneno():
    d = 0.6
    t = t_de(d)
    borbulha = seno(varrer(260, 120, d) * (1 + 0.15 * np.sin(2 * np.pi * 18 * t)), d) * env(d, 0.01, 0.25)
    chiado = passa_banda(ruido(d), 2000, 6000) * env(d, 0.02, 0.2) * 0.35
    return borbulha + chiado


def combo_pronto():
    """Aviso de combo disponível: dois toques de sino."""
    a = metal([1568, 3136], 0.35, 0.12)
    b = metal([2093, 4186], 0.5, 0.18)
    return em(0.6, (0, a), (0.1, b))


def combo():
    """Combo: acorde de poder crescendo + explosão que atinge todos."""
    d = 1.4
    sobe = 0.55
    acorde = sum(passa_baixa(serra(varrer(f, f * 2, sobe, 2), sobe), varrer(500, 5000, sobe)) for f in (110, 165, 220))
    acorde *= env(sobe, sobe * 0.9, 0.2)
    estouro = impacto_forte() * 1.3
    ruido_expl = passa_baixa(ruido(0.8), varrer(5000, 200, 0.8)) * env(0.8, 0.001, 0.22)
    brilho = sum(seno(f, 0.8) * env(0.8, 0.01, 0.3) for f in (880, 1320, 1760)) / 3
    return em(d, (0, acorde * 0.35), (sobe, estouro), (sobe, ruido_expl * 0.8), (sobe + 0.05, brilho * 0.4))


def inicio_combate():
    """Espadas desembainhadas + tambor: a batalha começa."""
    d = 1.0
    desembainhar = passa_banda(ruido(0.35), varrer(1500, 5000, 0.35), varrer(4000, 9000, 0.35)) * env(0.35, 0.05, 0.15)
    tambor = seno(varrer(90, 45, 0.5), 0.5) * env(0.5, 0.001, 0.15)
    tambor += passa_baixa(ruido(0.5), 800) * env(0.5, 0.001, 0.04) * 0.5
    anel = metal([660, 1690, 2870], 0.7, 0.25) * 0.4
    return em(d, (0, desembainhar * 0.7), (0.3, tambor), (0.3, anel))


# ------------------------------------------------------------------ fim de combate (vinhetas curtas)

def _nota(freq, dur, vol=1.0):
    s = (quadrada(freq, dur, 0.25) * 0.5 + triangulo(freq, dur)) * env(dur, 0.005, dur * 0.6, 0.3)
    return passa_baixa(s, 4000) * vol


def vitoria():
    notas = [(523, 0.0, 0.12), (659, 0.12, 0.12), (784, 0.24, 0.12), (1046, 0.36, 0.7)]
    partes = [(ini, _nota(f, d)) for f, ini, d in notas]
    partes.append((0.36, _nota(784, 0.7, 0.5)))
    partes.append((0.36, _nota(659, 0.7, 0.4)))
    return em(1.15, *partes)


def derrota():
    notas = [(392, 0.0, 0.3), (370, 0.3, 0.3), (349, 0.6, 0.3), (262, 0.9, 0.9)]
    partes = [(ini, _nota(f, d)) for f, ini, d in notas]
    partes.append((0.9, _nota(311, 0.9, 0.5)))
    return passa_baixa(em(1.9, *partes), 1800)


# ------------------------------------------------------------------ Fases 1.2 a 1.5

def moeda():
    """Moeda recolhida: dois toques metálicos agudos."""
    return em(0.35, (0, metal([1975, 3950], 0.2, 0.06)), (0.07, metal([2637, 5274], 0.28, 0.08)))


def bau_abrir():
    """Baú abrindo: rangido da dobradiça + brilho do tesouro."""
    d = 0.9
    t = t_de(0.45)
    rangido = passa_banda(serra(180 + 60 * np.sin(2 * np.pi * 3 * t) + rng.uniform(-20, 20, len(t)), 0.45), 300, 1800)
    rangido *= env(0.45, 0.05, 0.3)
    batida = passa_baixa(ruido(0.12), 500) * env(0.12, 0.002, 0.03)
    brilho = sum(seno(f, 0.45) * env(0.45, 0.01, 0.15) for f in (1318, 1568, 2093)) / 3
    return em(d, (0, rangido * 0.6), (0.4, batida), (0.45, brilho * 0.6))


def compra():
    """Loja: tilintar de moedas trocando de mão."""
    partes = [(i * 0.06, metal([1760 + i * 220, 3520 + i * 330], 0.22, 0.05)) for i in range(4)]
    return em(0.5, *partes)


def pergaminho():
    """Pergaminho aberto: papel farfalhando e um acorde mágico."""
    d = 1.0
    papel = passa_banda(ruido(0.35), 1500, 6000) * env(0.35, 0.02, 0.1)
    acorde = sum(seno(f, 0.7) * env(0.7, 0.05, 0.3) for f in (523, 659, 784, 1046)) / 4
    return em(d, (0, papel * 0.5), (0.25, acorde))


def magia_fogo():
    """Chamas: sopro grave de ruído que cresce e estala."""
    d = 0.7
    chama = passa_baixa(ruido(d), varrer(300, 2500, d, 0.5)) * env(d, 0.08, 0.3)
    estalos = (rng.uniform(0, 1, int(d * TAXA)) > 0.998) * rng.uniform(-1, 1, int(d * TAXA))
    return chama * 1.2 + passa_baixa(estalos, 5000) * 4


def magia_cristal():
    """Estilhaço de cristal: carga aguda e vidro quebrando."""
    carga = seno(varrer(600, 2400, 0.3), 0.3) * env(0.3, 0.2, 0.1) * 0.4
    vidro = metal([2349, 3322, 4699, 5588], 0.5, 0.12)
    return em(0.85, (0, carga), (0.28, vidro))


def magia_cura():
    """Luz restauradora: acorde maior subindo, suave."""
    partes = [(i * 0.08, seno(f, 0.6) * env(0.6, 0.05, 0.25)) for i, f in enumerate((523, 659, 784, 1046, 1318))]
    return em(1.0, *partes)


def magia_arcana():
    """Tempestade arcana: zumbido violeta pulsando + descargas."""
    d = 0.9
    t = t_de(d)
    zumbido = passa_baixa(serra(110 + 30 * np.sin(2 * np.pi * 9 * t), d), 1400) * env(d, 0.1, 0.4)
    descargas = passa_banda(ruido(d), 1500, 5000) * (np.sin(2 * np.pi * 12 * t) > 0.7) * env(d, 0.05, 0.4)
    return zumbido * 0.7 + descargas * 0.6


def onda_infernal():
    """Thyr: a garra crava no chão e a onda de fogo atravessa a sala."""
    d = 1.2
    cravar = passa_baixa(ruido(0.2), 400) * env(0.2, 0.002, 0.06) * 1.5
    onda = passa_baixa(ruido(1.0), varrer(200, 3000, 1.0, 0.6)) * env(1.0, 0.2, 0.45) * 1.3
    grave = seno(varrer(70, 45, 1.0), 1.0) * env(1.0, 0.05, 0.4) * 0.8
    return em(d, (0, cravar), (0.12, onda), (0.12, grave))


def alavanca():
    """Alavanca da cela + grades subindo."""
    clique = metal([700, 1400], 0.15, 0.03)
    grade = passa_banda(ruido(0.6), 200, 1500) * env(0.6, 0.05, 0.3) * 0.7
    return em(0.9, (0, clique), (0.15, grade))


def descanso():
    """Ponto de descanso: brasas e um acorde calmo."""
    d = 1.4
    brasas = passa_baixa(ruido(d), 900) * env(d, 0.3, 0.6) * 0.5
    acorde = sum(seno(f, 1.2) * env(1.2, 0.2, 0.5) for f in (392, 494, 587)) / 3
    return em(d, (0, brasas), (0.1, acorde))


# ------------------------------------------------------------------ revisão final (Fase 1.1 e combate)

def item_pegar():
    """Item importante recolhido (picareta): arpejo curto subindo + brilho metálico."""
    partes = [(i * 0.07, _nota(f, 0.16, 0.8)) for i, f in enumerate((587, 740, 880, 1175))]
    partes.append((0.28, metal([2349, 3520], 0.5, 0.12) * 0.35))
    return em(0.85, *partes)


def minerar():
    """Picareta no cristal: estalo de metal, toque cristalino e pedrinhas caindo."""
    d = 0.6
    batida = passa_baixa(ruido(0.05), 6000) * env(0.05, 0.0005, 0.01) * 1.2
    clink = metal([1870, 2930, 4410], 0.35, 0.05) * 0.8
    cristal = metal([3136, 4186, 5274], 0.5, 0.14) * 0.35
    pedrinhas = sum(em(0.4, (0.08 + k * 0.05, passa_banda(ruido(0.03), 1500, 6000) * env(0.03, 0.001, 0.008)))
                    for k in range(5)) * 0.5
    return em(d, (0, batida), (0, clink), (0.02, cristal), (0.05, pedrinhas))


def cristal_quebra():
    """Easter egg: o cristal dourado se solta — estilhaço grande e brilho."""
    d = 1.4
    estilhaco = metal([1568, 2349, 3136, 3951, 4699, 5588], 0.9, 0.2)
    ruptura = passa_banda(ruido(0.4), 2000, 8000) * env(0.4, 0.002, 0.1) * 0.8
    brilho = sum(seno(f, 1.0) * env(1.0, 0.1, 0.4) for f in (1046, 1318, 1568, 2093)) / 4
    return em(d, (0, ruptura), (0, estilhaco * 0.6), (0.3, brilho * 0.7))


def flecha_zunido():
    """Flecha cortando o ar em direção ao Spike (aproxima e passa)."""
    d = 0.42
    centro = np.concatenate([varrer(900, 2600, 0.3, 2.0), varrer(2600, 1400, 0.12)])[: int(d * TAXA)]
    x = passa_banda(ruido(d), centro * 0.8, centro * 1.2)
    e = np.linspace(0, 1, int(d * TAXA)) ** 2.5
    e[-int(0.06 * TAXA):] *= np.linspace(1, 0, int(0.06 * TAXA))
    return x * e


def flecha_impacto():
    """A flecha crava no cristal: baque seco + vibração da haste."""
    d = 0.55
    baque = passa_baixa(ruido(0.06), 1800) * env(0.06, 0.0005, 0.015) * 1.4
    t = t_de(0.45)
    vibra = seno(210 + 15 * np.sin(2 * np.pi * 34 * t), 0.45) * env(0.45, 0.002, 0.12) * 0.5
    cristal = metal([2794, 4186], 0.4, 0.1) * 0.25
    return em(d, (0, baque), (0.005, vibra), (0, cristal))


def spike_alerta():
    """Reação do Spike à flecha: sibilo de réptil e um grunhido de susto."""
    d = 0.75
    sibilo = passa_banda(ruido(0.4), 3000, 7500) * env(0.4, 0.02, 0.12)
    t = t_de(0.32)
    voz_f = varrer(140, 260, 0.32, 0.6) * (1 + 0.04 * np.sin(2 * np.pi * 28 * t))
    grunhido = passa_baixa(serra(voz_f, 0.32), 1100) * env(0.32, 0.01, 0.1)
    return em(d, (0, sibilo * 0.7), (0.18, grunhido * 0.9))


def besta_disparo():
    """Arqueiro: estalo do gatilho e corda da besta vibrando."""
    d = 0.4
    gatilho = metal([1200, 2600], 0.06, 0.01) * 0.7
    corda = passa_baixa(serra(varrer(180, 120, 0.3), 0.3), 2200) * env(0.3, 0.001, 0.06)
    return em(d, (0, gatilho), (0.01, corda), (0.03, _sopro(0.2, 1500, 3000) * 0.6))


def golpe_pesado():
    """Golpe Pesado do lacaio: impulso lento e lâmina caindo com força."""
    d = 0.4
    return em(d, (0, _sopro(0.4, 500, 1800, 0.9) * 1.1), (0.1, metal([1800, 2700], 0.2, 0.05) * 0.12))


def colapso_carregar():
    """Thyr concentra o Colapso Magmático: ronco subindo e brasas estalando."""
    d = 1.3
    ronco = passa_baixa(serra(varrer(45, 110, d, 1.4), d), varrer(200, 1400, d)) * env(d, 0.9, 0.4)
    estalos = (rng.uniform(0, 1, int(d * TAXA)) > 0.996) * rng.uniform(-1, 1, int(d * TAXA))
    calor = passa_baixa(ruido(d), varrer(300, 2600, d)) * env(d, 1.0, 0.3) * 0.6
    return ronco * 0.9 + passa_baixa(estalos, 5000) * 5 * np.linspace(0.2, 1, int(d * TAXA)) + calor


def colapso_explosao():
    """Colapso Magmático: explosão de magma que atinge toda a tropa inimiga."""
    d = 1.6
    estouro = impacto_forte() * 1.3
    rugido = passa_baixa(ruido(1.5), varrer(3000, 250, 1.5)) * env(1.5, 0.01, 0.5) * 1.2
    grave = seno(varrer(60, 30, 1.5), 1.5) * env(1.5, 0.01, 0.6)
    return em(d, (0, estouro), (0.02, rugido), (0, grave))


def salvar_jogo():
    """Jogo salvo: dois toques suaves de cristal."""
    return em(0.7, (0, metal([1318, 2637], 0.4, 0.12) * 0.6), (0.12, metal([1760, 3520], 0.5, 0.15) * 0.6))


def inicio_jogo():
    """Tela inicial > Novo jogo/Continuar: gongo grave e um sopro que leva à masmorra."""
    d = 2.0
    gongo = metal([98, 196, 261, 392, 523], 1.8, 0.7)
    sopro = passa_banda(ruido(1.6), 150, varrer(2200, 250, 1.6)) * env(1.6, 0.4, 0.5)
    return em(d, (0, gongo), (0.1, sopro * 0.5))


# ------------------------------------------------------------------

# ------------------------------------------------------------------ sons que faltavam (interface e eventos)

def menu_abrir():
    """Menu/pausa abrindo: couro e papel deslizando + toque grave."""
    d = 0.22
    pano = passa_banda(ruido(d), varrer(600, 2600, d), varrer(1500, 6000, d)) * env(d, 0.06, 0.06)
    toque = seno(330, 0.15) * env(0.15, 0.002, 0.05) * 0.4
    return em(0.26, (0, pano * 0.8), (0.07, toque))


def menu_fechar():
    d = 0.2
    pano = passa_banda(ruido(d), varrer(2600, 600, d), varrer(6000, 1500, d)) * env(d, 0.02, 0.06)
    toque = seno(247, 0.12) * env(0.12, 0.002, 0.04) * 0.35
    return em(0.24, (0, pano * 0.8), (0.06, toque))


def excluir():
    """Save excluído: papel rasgando e esfarelando."""
    d = 0.5
    rasgo = passa_banda(ruido(0.3), 900, 5000) * env(0.3, 0.01, 0.08) * (0.6 + 0.4 * np.sign(np.sin(2 * np.pi * 37 * t_de(0.3))))
    farelo = passa_baixa(ruido(0.35), 1400) * env(0.35, 0.02, 0.1) * 0.5
    baixo = seno(varrer(300, 120, 0.3), 0.3) * env(0.3, 0.005, 0.1) * 0.4
    return em(d, (0, rasgo), (0.12, farelo), (0.05, baixo))


def objetivo():
    """Objetivo novo: dois toques de cristal subindo."""
    a = metal([1318, 2637, 3951], 0.45, 0.14)
    b = metal([1760, 3520, 5274], 0.7, 0.2)
    return em(0.9, (0, a * 0.7), (0.12, b))


def titulo_fase():
    """Faixa com o nome da fase: gongo grave e um brilho de cristal."""
    d = 2.2
    gongo = metal([98, 196.7, 263, 395, 523], d, 0.7)
    batida = passa_baixa(ruido(0.1), 600) * env(0.1, 0.001, 0.02)
    brilho = metal([2093, 3136], 1.2, 0.3) * 0.25
    return em(d, (0, gongo), (0, batida * 0.6), (0.25, brilho))


def transicao_sala():
    """Passando para outra sala: sopro de passagem e um baque abafado."""
    d = 0.7
    sopro = passa_banda(ruido(0.6), 150, varrer(1600, 300, 0.6)) * env(0.6, 0.15, 0.18)
    baque = seno(varrer(90, 50, 0.3), 0.3) * env(0.3, 0.003, 0.08) * 0.6
    return em(d, (0, sopro), (0.3, baque))


def saida_bloqueada():
    """Tentou sair por uma passagem fechada: baque surdo de pedra."""
    pedra = passa_baixa(ruido(0.2), 350) * env(0.2, 0.002, 0.05) * 1.5
    grave = seno(varrer(70, 45, 0.25), 0.25) * env(0.25, 0.002, 0.07)
    return em(0.3, (0, pedra), (0, grave))


def equipar():
    """Equipamento trocado: tilintar metálico + couro ajustando."""
    couro = passa_banda(ruido(0.15), 400, 2500) * env(0.15, 0.01, 0.04) * 0.6
    tinido = metal([1240, 1975, 3100], 0.4, 0.08)
    return em(0.5, (0, couro), (0.05, tinido * 0.8))


def chave():
    """Chave recolhida: argolas tilintando."""
    partes = [(i * 0.05, metal([2800 + i * 300, 4200 + i * 250], 0.3, 0.05)) for i in range(3)]
    return em(0.5, *partes)


def cela_abrir():
    """Jaula/cela abrindo: chave girando, trinco e grade rangendo."""
    giro = em(0.2, *[(i * 0.05, metal([900, 1800], 0.06, 0.015)) for i in range(3)])
    trinco = em(0.2, (0, metal([500, 1150], 0.2, 0.04)), (0, passa_baixa(ruido(0.08), 1200) * env(0.08, 0.001, 0.02)))
    t = t_de(0.7)
    rangido = passa_banda(serra(140 + 50 * np.sin(2 * np.pi * 1.7 * t) + rng.uniform(-15, 15, len(t)), 0.7), 250, 1600)
    rangido *= env(0.7, 0.1, 0.4)
    return em(1.2, (0, giro), (0.2, trinco), (0.4, rangido * 0.6))


def selo_quebra():
    """Selo mágico da cela rompendo: zumbido que sobe, estalo de vidro e onda descendo."""
    d = 1.5
    carga = seno(varrer(200, 900, 0.5, 2), 0.5) * env(0.5, 0.45, 0.1) * 0.5
    vidro = metal([1568, 2489, 3729, 4978], 0.8, 0.18)
    onda = passa_banda(ruido(0.9), 120, varrer(3000, 200, 0.9)) * env(0.9, 0.01, 0.3)
    return em(d, (0, carga), (0.48, vidro), (0.48, onda * 0.8))


def furia():
    """Mercenário Líder enfurecido: rugido grave e áspero."""
    d = 1.0
    t = t_de(d)
    f0 = 95 + 25 * np.sin(2 * np.pi * 0.8 * t) + 6 * rng.standard_normal(len(t)).cumsum() / 400
    voz = serra(f0, d) * (0.7 + 0.3 * passa_baixa(ruido(d), 30) * 4)
    voz = passa_banda(voz, 200, 1400) * 1.3 + passa_baixa(voz, 500)
    return voz * env(d, 0.08, 0.35)


def _kobold(var):
    """Tagarelice de kobold: três sílabas agudas e rápidas."""
    partes = []
    for k in range(3):
        f0 = [620, 760, 540][(k + var) % 3] * (1 + 0.08 * var)
        dur = 0.07 + 0.02 * ((k + var) % 2)
        sil = quadrada(varrer(f0, f0 * (1.25 if k % 2 else 0.85), dur), dur, 0.3)
        sil = passa_banda(sil, 500, 3200) * env(dur, 0.005, 0.03)
        partes.append((k * 0.085, sil))
    return em(0.3, *partes)


def kobold_1(): return _kobold(0)
def kobold_2(): return _kobold(1)
def kobold_3(): return _kobold(2)


def voz():
    """"Voz" dos diálogos: sílaba curtinha (o jogo muda o tom para cada personagem)."""
    d = 0.055
    base = triangulo(varrer(300, 270, d), d) * 0.7 + quadrada(varrer(300, 270, d), d, 0.35) * 0.3
    return passa_banda(base, 180, 2400) * env(d, 0.004, 0.018)


def _loop_suave(x, cruzar):
    """Emenda o fim no começo com crossfade (loop sem clique)."""
    n = int(cruzar * TAXA)
    rampa = np.linspace(0, 1, n)
    x = x.copy()
    x[:n] = x[:n] * rampa + x[-n:] * (1 - rampa)
    return x[:-n]


def ambiente_caverna():
    """Fundo das cavernas (em loop): vento grave, gotas e ecos distantes."""
    d = 13.0
    t = t_de(d)
    vento = passa_baixa(ruido(d), 260 + 140 * np.sin(2 * np.pi * t / 6.5)) * (0.7 + 0.3 * np.sin(2 * np.pi * t / 4.33))
    partes = [(0, vento * 1.6)]
    for k, ini in enumerate([0.8, 2.9, 4.1, 6.6, 8.3, 9.9, 11.4]):
        f = [1350, 1720, 1180, 1980, 1500, 1260, 1840][k]
        gota = seno(varrer(f * 1.4, f, 0.08), 0.08) * env(0.08, 0.001, 0.015)
        partes.append((ini, gota * 0.35))
        partes.append((ini + 0.21, gota * 0.12))      # eco
    x = em(d, *partes)
    return _loop_suave(x, 1.0)


def ambiente_tochas():
    """Fundo de salas com tochas e braseiros (em loop): crepitar e chiado de fogo."""
    d = 10.0
    t = t_de(d)
    chiado = passa_banda(ruido(d), 300, 1800) * (0.5 + 0.2 * np.sin(2 * np.pi * t / 3.3))
    estalos = (rng.uniform(0, 1, len(t)) > 0.9993) * rng.uniform(0.3, 1, len(t))
    estalos = passa_banda(estalos, 800, 6000) * 9
    vento = passa_baixa(ruido(d), 220) * 1.2
    return _loop_suave(chiado * 0.35 + estalos + vento, 1.0)


SONS = [
    menu_mover, menu_confirmar, menu_voltar, menu_erro, dialogo_avancar,
    passo_1, passo_2, passo_3, passo_4, escada,
    ataque_cimitarra, ataque_tronco, ataque_espada, impacto, impacto_forte,
    defender, bloqueio, derrotado,
    investida_esmeralda, investida_relampago, golpe_maca, provocar,
    pocao, veneno, combo_pronto, combo, inicio_combate, vitoria, derrota,
    moeda, bau_abrir, compra, pergaminho, magia_fogo, magia_cristal, magia_cura,
    magia_arcana, onda_infernal, alavanca, descanso,
    item_pegar, minerar, cristal_quebra, flecha_zunido, flecha_impacto, spike_alerta,
    besta_disparo, golpe_pesado, colapso_carregar, colapso_explosao, salvar_jogo, inicio_jogo,
    menu_abrir, menu_fechar, excluir, objetivo, titulo_fase, transicao_sala, saida_bloqueada, equipar,
    chave, cela_abrir, selo_quebra, furia, kobold_1, kobold_2, kobold_3, voz, ambiente_caverna, ambiente_tochas,
]

VOLUMES = {"passo_1": 0.6, "passo_2": 0.6, "passo_3": 0.6, "passo_4": 0.6,
           "menu_mover": 0.5, "moeda": 0.55, "compra": 0.6, "dialogo_avancar": 0.5, "vitoria": 0.7, "derrota": 0.7,
           "salvar_jogo": 0.45, "minerar": 0.7, "flecha_zunido": 0.75,
           "menu_abrir": 0.5, "menu_fechar": 0.45, "objetivo": 0.5, "voz": 0.4, "kobold_1": 0.55, "kobold_2": 0.55,
           "kobold_3": 0.55, "transicao_sala": 0.6, "saida_bloqueada": 0.6, "ambiente_caverna": 0.5,
           "ambiente_tochas": 0.45, "chave": 0.6, "equipar": 0.65}


if __name__ == "__main__":
    filtro = sys.argv[1:]
    print(f"Gerando em {PASTA}")
    for f in SONS:
        if filtro and not any(f.__name__.startswith(p) for p in filtro):
            continue
        salvar(f.__name__, f(), VOLUMES.get(f.__name__, 0.85))
