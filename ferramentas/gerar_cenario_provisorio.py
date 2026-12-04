"""Gera o cenário PROVISÓRIO genérico usado pelas salas que ainda não têm arte definitiva
(biblioteca e cela do Thyr). É montado com os tiles da folha de assets da equipe
(arte/sprites_originais/assets_cenario_1.png): piso de pedra, parede de tijolos, arcos e tochas.

Mesmo tamanho dos cenários definitivos (1200 x 896), para a Godot usar a mesma conversão
de coordenadas. As salas desenham por cima os detalhes próprios (estantes, celas...).

Saída: arte/cenarios/masmorra_1/provisorios/sala_provisoria.png

Uso (na raiz do repositório):
    python ferramentas/gerar_cenario_provisorio.py
"""
from pathlib import Path

import numpy as np
from PIL import Image, ImageFilter

from gerar_itens import tirar_fundo

RAIZ = Path(__file__).resolve().parent.parent
ASSETS = RAIZ / "arte" / "sprites_originais" / "assets_cenario_1.png"
SAIDA = RAIZ / "arte" / "cenarios" / "masmorra_1" / "provisorios"

L, A = 1200, 896
PAREDE_TOPO, PAREDE_BASE = 40, 300      # faixa da parede ao fundo
PISO = (40, 300, 1160, 860)             # área do chão (x0, y0, x1, y1)

CAIXA_PISO = (300, 30, 505, 160)
CAIXA_TIJOLO = (570, 33, 658, 125)
CAIXA_ARCO = (30, 660, 190, 835)
CAIXA_TOCHA = (1020, 665, 1085, 765)
FUNDO = (28, 32, 43)


def ladrilhar(img, tile, caixa, rng, variar=True):
    x0, y0, x1, y1 = caixa
    tw, th = tile.size
    for y in range(y0, y1, th):
        for x in range(x0, x1, tw):
            t = tile
            if variar and rng.random() < 0.5:
                t = t.transpose(Image.FLIP_LEFT_RIGHT)
            img.paste(t.crop((0, 0, min(tw, x1 - x), min(th, y1 - y))), (x, y))


def gerar():
    rng = np.random.default_rng(3)
    folha = Image.open(ASSETS).convert("RGB")
    img = Image.new("RGB", (L, A), (14, 15, 20))

    ladrilhar(img, folha.crop(CAIXA_TIJOLO), (PISO[0], PAREDE_TOPO, PISO[2], PAREDE_BASE), rng, False)
    ladrilhar(img, folha.crop(CAIXA_PISO), PISO, rng)

    # Sombra na junção parede/chão e luz suave no centro
    a = np.array(img).astype(float)
    yy, xx = np.mgrid[0:A, 0:L]
    centro = np.exp(-(((xx - L / 2) / (L * 0.55)) ** 2 + ((yy - A * 0.6) / (A * 0.55)) ** 2))
    a *= (0.35 + 0.65 * centro)[:, :, None]
    faixa = np.clip(1 - np.abs(yy - PAREDE_BASE) / 30, 0, 1) * 0.5
    a *= (1 - faixa)[:, :, None]
    img = Image.fromarray(np.clip(a, 0, 255).astype(np.uint8))

    # Arcos de entrada (esquerda) e saída (direita), tochas na parede
    arco = folha.crop(CAIXA_ARCO)
    for x in (110, 930):
        img.paste(arco, (x, PAREDE_BASE - arco.height + 5))
    tocha = tirar_fundo(np.array(folha.crop(CAIXA_TOCHA)), FUNDO)
    tocha = tocha.resize((tocha.width * 3 // 2, tocha.height * 3 // 2), Image.NEAREST)
    base = img.convert("RGBA")
    for x in (420, 740):
        base.alpha_composite(tocha, (x, 150))
    # Moldura escura nas bordas
    borda = Image.new("L", (L, A), 0)
    borda.paste(255, (PISO[0], PAREDE_TOPO, PISO[2], PISO[3]))
    borda = borda.filter(ImageFilter.GaussianBlur(18))
    final = Image.composite(base, Image.new("RGBA", (L, A), (10, 10, 14, 255)), borda)

    SAIDA.mkdir(parents=True, exist_ok=True)
    final.convert("RGB").save(SAIDA / "sala_provisoria.png")
    print("gerado:", SAIDA / "sala_provisoria.png")


if __name__ == "__main__":
    gerar()
