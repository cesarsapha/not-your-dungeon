"""Gera a arte simples das Fases 1.2 a 1.5: moedas, pergaminhos, baús e ícones dos itens.

Segue o mesmo padrão de ferramentas/gerar_itens.py (que gerou picaretas, chave e cristal):
  - pixel art na grade de 1 pixel da arte = 4 pixels da imagem (PX = 4);
  - contorno escuro (18, 12, 10) e luz vindo de cima/esquerda;
  - folhas "<item>_sprites.png/.json" com as animações "chao" e "coleta",
    lidas pelo ItemColetavel da Godot.

Baús: recortados da folha de assets da equipe (arte/sprites_originais/assets_cenario_2.png).
Moeda, pergaminhos e ícones: desenhados aqui a partir de grades de caracteres (fácil de editar).

Saídas:
    arte/objetos/moeda(.png / _sprites.png / _sprites.json)
    arte/objetos/pergaminho_<cor>(.png / _sprites...)
    arte/objetos/bau_fechado.png, arte/objetos/bau_aberto.png
    arte/objetos/<id_do_item>(.png / _sprites...)   equipamentos e consumíveis no chão
    arte/ui/icones/<id_do_item>.png    (ícones 64x64 do menu da equipe e da loja)
    arte/objetos/itens_masmorra1_previa.png

Uso (na raiz do repositório):
    python ferramentas/gerar_itens_masmorra1.py
"""
import json
from pathlib import Path

import numpy as np
from PIL import Image

from gerar_itens import ASSETS, FUNDO_ASSETS, PX, SAIDA, sprites, tirar_fundo

RAIZ = Path(__file__).resolve().parent.parent
ICONES = RAIZ / "arte" / "ui" / "icones"

CONTORNO = (18, 12, 10)
PALETA = {
    "k": CONTORNO,
    "g": (236, 180, 52), "G": (255, 236, 150), "o": (176, 110, 24), "O": (92, 52, 12),
    "s": (150, 172, 196), "S": (214, 228, 240), "d": (84, 100, 124), "D": (40, 50, 66),
    "w": (110, 70, 40), "W": (150, 100, 55), "l": (120, 80, 50), "L": (166, 116, 72),
    "p": (226, 206, 158), "P": (178, 148, 98),
    "r": (170, 34, 46), "R": (236, 90, 90),
    "c": (40, 160, 210), "C": (150, 240, 255),
    "v": (120, 52, 176), "V": (196, 140, 250),
    "e": (52, 140, 64), "E": (140, 220, 120),
    "f": (240, 130, 40), "F": (255, 220, 120),
    "m": (200, 60, 150),
}

# Baús na folha de assets (x0, y0, x1, y1)
CAIXA_BAU_FECHADO = (50, 700, 215, 845)
CAIXA_BAU_ABERTO = (235, 680, 405, 845)

# ------------------------------------------------------------------ desenhos em grade
MOEDA = """
...kkkkk...
..kGGGggk..
.kGGgggggk.
kGGgoooggok
kGgoGGgoggk
kGgoGggoggk
kGgogggoook
kggooooogok
.kgggggook.
..koooook..
...kkkkk...
"""

PERGAMINHO = """
.kkk.......kkk.
kWWwkkkkkkkWWwk
kwWwkppppppkwWk
kWwwkpPPpPpkWwk
kwWwkppppppkwWk
kWwwkpPpPPpkWwk
kwWwkppxxppkwWk
kWwwkppxxppkWwk
kwWwkkkkkkkkwWk
.kkk.......kkk.
"""

ICONES_GRADE = {
    "pocao": """
....kkk.....
....kWk.....
....kpk.....
...kkkkk....
..kRRrrrk...
.kRRrrrrrk..
.kRrrrrrrk..
.kRrrrrrrk..
.krrrrrrrk..
..krrrrrk...
...kkkkk....
""",
    "eter": """
....kkk.....
....kWk.....
....kpk.....
...kkkkk....
..kCCcccк...
.kCCcccccк..
.kCcccccck..
.kCcccccck..
.kcccccccк..
..kccccck...
...kkkkk....
""".replace("к", "k"),
    "espada_enferrujada": """
..........kk
.........kSk
........kSdk
.......kSdk.
......kSdk..
.....kSdk...
..k.kSdk....
..kkkdk.....
...kOk......
..kwkkk.....
.kwk..k.....
.kk.........
""",
    "machado_guerra": """
.....kkkk...
....kSSsdk..
...kSssddk..
...kSsdk.k..
....kkwk....
.....kwk....
.....kWk....
.....kwk....
.....kWk....
.....kwk....
.....kWk....
.....kkk....
""",
    "cajado_cristal": """
....kkk.....
...kCCck....
..kCCcck....
..kCccck....
...kcck.....
....kwk.....
....kWk.....
....kwk.....
....kWk.....
....kwk.....
....kWk.....
....kkk.....
""",
    "couraca_couro": """
..kkk..kkk..
.kLLlkklLLk.
.kLlllllllk.
.kLlLLLLllk.
..kllllllk..
..kLlllllk..
..kllkkllk..
..kLlllllk..
..kllllllk..
...kkkkkk...
""",
    "escudo_ferro": """
.kkkkkkkkk..
.kSSSSsssk..
.kSssdsssk..
.kSssdsssk..
.kSdddddsk..
.kSssdsssk..
..kssdssk...
..kssdssk...
...kssdk....
....kkk.....
""",
    "amuleto_cristal": """
..kk....kk..
..kok..kok..
...kok.kok..
....kokok...
.....kgk....
....kkkkk...
...kCCcck...
...kCccck...
...kcccck...
....kcck....
.....kk.....
""",
    "anel_veloz": """
....kkkk....
...kEEeek...
....kkkk....
...kgGgok...
..kgk..kok..
..kGk..kok..
..kgk..kok..
...kgoook...
....kkkk....
""",
    "talisma_arcano": """
.....kk.....
....kVVk....
...kVvvvk...
..kVvVvvvk..
.kVvvvvvvvk.
..kvvvvvvk..
...kvvvvk...
....kvvk....
.....kk.....
""",
    "cristal_oculto": """
.....kk.....
....kGGk....
...kGGgok...
..kGGggook..
..kGgggook..
..kGggoook..
...kgoook...
....kook....
.....kk.....
""",
}


def grade(texto, troca=None):
    """Converte a grade de caracteres em imagem RGBA (1 caractere = 1 pixel da arte)."""
    linhas = [l for l in texto.strip("\n").split("\n")]
    w = max(len(l) for l in linhas)
    a = np.zeros((len(linhas), w, 4), np.uint8)
    for y, l in enumerate(linhas):
        for x, ch in enumerate(l):
            if troca and ch in troca:
                ch = troca[ch]
            if ch in PALETA:
                a[y, x] = (*PALETA[ch], 255)
    return a


def ampliar(a, margem=0):
    """Contorno extra onde faltar e ampliação para a grade de PX pixels."""
    h, w, _ = a.shape
    o = np.zeros((h + 2 * margem, w + 2 * margem, 4), np.uint8)
    o[margem:margem + h, margem:margem + w] = a
    img = Image.fromarray(o, "RGBA").resize((o.shape[1] * PX, o.shape[0] * PX), Image.NEAREST)
    caixa = img.getbbox()
    return img.crop(caixa) if caixa else img


def salvar_item(nome, img, previa):
    img.save(SAIDA / f"{nome}.png")
    folha, meta = sprites(img)
    folha.save(SAIDA / f"{nome}_sprites.png")
    (SAIDA / f"{nome}_sprites.json").write_text(json.dumps(meta, indent=2), encoding="utf-8")
    previa.append(img)
    print(f"gerado: {nome}  {img.size}")


def recortar_bau(caixa):
    folha = Image.open(ASSETS).convert("RGB").crop(caixa)
    return tirar_fundo(np.array(folha), FUNDO_ASSETS)


def icone(nome, img):
    """Ícone quadrado de 64x64 com o desenho centralizado."""
    lado = 64
    fundo = Image.new("RGBA", (lado, lado), (0, 0, 0, 0))
    esc = min(lado / img.width, lado / img.height, 1.0)
    if esc < 1.0:
        img = img.resize((max(1, int(img.width * esc)), max(1, int(img.height * esc))), Image.NEAREST)
    fundo.alpha_composite(img, ((lado - img.width) // 2, (lado - img.height) // 2))
    fundo.save(ICONES / f"{nome}.png")
    return fundo


def gerar():
    SAIDA.mkdir(parents=True, exist_ok=True)
    ICONES.mkdir(parents=True, exist_ok=True)
    previa = []

    moeda = ampliar(grade(MOEDA))
    salvar_item("moeda", moeda, previa)
    icone("moeda", moeda)

    # Pergaminhos: o lacre muda de cor conforme a magia
    for cor, letra in (("cristal", "c"), ("cura", "e"), ("arcano", "v")):
        img = ampliar(grade(PERGAMINHO, {"x": letra}))
        salvar_item(f"pergaminho_{cor}", img, previa)
        icone(f"pergaminho_{cor}", img)

    for nome, caixa in (("bau_fechado", CAIXA_BAU_FECHADO), ("bau_aberto", CAIXA_BAU_ABERTO)):
        img = recortar_bau(caixa)
        img.save(SAIDA / f"{nome}.png")
        previa.append(img)
        print(f"gerado: {nome}  {img.size}")

    # Equipamentos e consumíveis: ícone do menu + folha "chao"/"coleta" para aparecer no chão
    for nome, texto in ICONES_GRADE.items():
        img = ampliar(grade(texto))
        icone(nome, img)
        salvar_item(nome, img, previa)

    # Prévia em uma linha, para conferir
    largura = sum(i.width + 16 for i in previa) + 16
    altura = max(i.height for i in previa) + 32
    p = Image.new("RGB", (largura, altura), (30, 34, 46))
    x = 16
    for i in previa:
        p.paste(i, (x, 16), i)
        x += i.width + 16
    p.save(SAIDA / "itens_masmorra1_previa.png")




def icones_de_objetos():
    """Ícones dos itens que já têm arte da equipe em arte/objetos/ (picareta, cristal dourado).

    Uso: python ferramentas/gerar_itens_masmorra1.py icones
    """
    ICONES.mkdir(parents=True, exist_ok=True)
    for nome, origem in [("picareta", "picareta_ferro"), ("cristal_dourado", "cristal_dourado")]:
        img = Image.open(RAIZ / "arte" / "objetos" / f"{origem}.png").convert("RGBA")
        caixa = img.getbbox()
        if caixa:
            img = img.crop(caixa)
        # Redução suave (a arte é maior que o ícone), depois o mesmo enquadramento 64x64
        lado = 60
        esc = min(lado / img.width, lado / img.height)
        img = img.resize((max(1, round(img.width * esc)), max(1, round(img.height * esc))), Image.LANCZOS)
        fundo = Image.new("RGBA", (64, 64), (0, 0, 0, 0))
        fundo.alpha_composite(img, ((64 - img.width) // 2, (64 - img.height) // 2))
        fundo.save(ICONES / f"{nome}.png")
        print(f"ícone: {nome}")


if __name__ == "__main__":
    import sys
    if "icones" in sys.argv[1:]:
        icones_de_objetos()
    else:
        gerar()
