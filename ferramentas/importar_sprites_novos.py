import json
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw

RAIZ = Path(__file__).resolve().parent.parent
ORIGINAIS = RAIZ / "arte" / "sprites_originais"
INIMIGOS = RAIZ / "arte" / "inimigos"
EFEITOS = RAIZ / "arte" / "efeitos"
PREVIAS = RAIZ / "arte" / "personagens" / "folhas"
FUNDO = (30, 34, 46)


def abrir(nome):
    caminho = ORIGINAIS / nome
    if not caminho.is_file():
        raise FileNotFoundError(caminho)
    return Image.open(caminho).convert("RGBA")


def limpar(img):
    """Remove fundo escuro conectado às bordas, preservando o interior do sprite."""
    a = np.array(img.convert("RGBA"))
    if np.any(a[:, :, 3] < 250):
        return Image.fromarray(a)
    rgb = a[:, :, :3].astype(np.int16)
    # O fundo do Gemini varia um pouco em relação ao hexadecimal solicitado.
    h, w = rgb.shape[:2]
    n = min(10, h, w)
    cantos = np.concatenate([rgb[:n, :n].reshape(-1, 3),
                             rgb[:n, -n:].reshape(-1, 3),
                             rgb[-n:, :n].reshape(-1, 3),
                             rgb[-n:, -n:].reshape(-1, 3)])
    cor = np.median(cantos, axis=0).astype(np.int16)
    if np.abs(cor - FUNDO).sum() > 45:
        cor = np.array(FUNDO, dtype=np.int16)
    dist = np.abs(rgb - cor).sum(axis=2)
    perto = dist <= 30
    # Máscara binária com uma borda artificial: floodfill rápido pelo Pillow.
    # .copy(): em algumas versões do Pillow, a imagem criada direto do array não aceita o
    # floodfill (fica igual sem avisar) e nada era reconhecido como fundo externo.
    mascara = Image.fromarray(np.pad(np.where(perto, 255, 0).astype(np.uint8), 1, constant_values=255)).copy()
    ImageDraw.floodfill(mascara, (0, 0), 128)
    externo = np.asarray(mascara)[1:-1, 1:-1] == 128
    # Só o fundo ligado às bordas vira transparente. Antes os pixels internos com cor
    # parecida com o fundo também eram apagados, e o mago ficava com buracos na capa,
    # nas pernas e no rosto (são tons escuros do próprio desenho).
    a[:, :, 3] = np.where(externo, 0, 255)
    return Image.fromarray(a)


def grade(img, colunas, linhas):
    """Recorta células regulares sem reescalar ou alterar os pixels."""
    w, h = img.size
    return [limpar(img.crop((round(c*w/colunas), round(l*h/linhas),
                              round((c+1)*w/colunas), round((l+1)*h/linhas))))
            for l in range(linhas) for c in range(colunas)]


def regioes(img, caixas, largura_ref, altura_ref):
    """Recortes proporcionais para folhas de layout irregular."""
    w, h = img.size
    return [limpar(img.crop((round(x0*w/largura_ref), round(y0*h/altura_ref),
                              round(x1*w/largura_ref), round(y1*h/altura_ref))))
            for x0, y0, x1, y1 in caixas]


def recortar(img):
    caixa = img.getbbox()
    if caixa is None:
        raise ValueError("Quadro vazio após a remoção do fundo. Confira a folha original.")
    return img.crop(caixa)


def montar(nome, destino, animacoes, altura=None, alinhar_personagem=False):
    """Gera PNG + JSON no formato que FolhaSprites.criar já lê.

    Uma animação por linha. Todos os quadros têm o mesmo tamanho e a mesma
    origem inferior. Não redimensiona quadros individualmente.
    """
    destino.mkdir(parents=True, exist_ok=True)
    preparados = {}
    for anim, (quadros, fps, repete) in animacoes.items():
        preparados[anim] = ([recortar(q) for q in quadros], fps, repete)
    todos = [q for qs, _, _ in preparados.values() for q in qs]
    # Margem evita cortes quando o cajado, a aura ou o impacto se expandem.
    qw = max(q.width for q in todos) + 16
    qh = max(q.height for q in todos) + 16
    pe = (qw // 2, qh - 8)
    colunas = max(len(qs) for qs, _, _ in preparados.values())
    folha = Image.new("RGBA", (qw * colunas, qh * len(preparados)))
    meta = {"quadro": [qw, qh], "pe": list(pe),
            "altura_corpo": max(1, altura or max(q.height for q in todos)), "animacoes": {}}
    for l, (anim, (qs, fps, repete)) in enumerate(preparados.items()):
        for c, q in enumerate(qs):
            # Para personagens, tenta usar a sombra/base em vez da largura total
            # (o cajado ou o efeito mágico podem se estender para um lado).
            ancora_x = q.width // 2
            if alinhar_personagem and anim != "derrota":
                a = np.array(q)[:, :, 3] > 0
                faixa = a[max(0, q.height - max(6, q.height // 15)):]
                xs = np.where(faixa.any(axis=0))[0]
                if len(xs):
                    ancora_x = int((xs[0] + xs[-1]) / 2)
            # A margem horizontal deve acomodar âncoras deslocadas sem cortar.
            # A montagem usa centro como fallback quando a âncora sair da célula.
            x = pe[0] - ancora_x
            if x < 0 or x + q.width > qw:
                x = (qw - q.width) // 2
            folha.alpha_composite(q, (c * qw + x, l * qh + pe[1] - q.height))
        meta["animacoes"][anim] = {"linha": l, "quadros": len(qs), "fps": fps, "repete": repete}
    folha.save(destino / f"{nome}_sprites.png")
    (destino / f"{nome}_sprites.json").write_text(json.dumps(meta, indent=2, ensure_ascii=False), encoding="utf-8")
    # Pose estática e prévia de conferência, sem modificar recursos antigos.
    todos[0].save(destino / f"{nome}.png")
    PREVIAS.mkdir(parents=True, exist_ok=True)
    previa = Image.new("RGBA", folha.size, (30, 34, 46, 255))
    previa.alpha_composite(folha)
    previa.thumbnail((1200, 1400), Image.Resampling.NEAREST)
    previa.convert("RGB").save(PREVIAS / f"{nome}_folha.png")
    print(f"OK: {nome} ({qw}x{qh} por quadro; {len(preparados)} animações)")


def importar_mago():
    # Nova folha: 3 colunas x 4 linhas — guarda, conjuração, dano e derrota.
    q = grade(abrir("mercenario_mago_combate1.png"), 3, 4)
    conjuracao = q[3:6]
    montar("mercenario_mago", INIMIGOS, {
        "parado": (q[:3], 4, True),
        "ataque": (conjuracao, 6, False),
        "magia": (conjuracao, 6, False),
        "habilidade": (conjuracao, 6, False),
        "dano": (q[6:9], 8, False),
        "derrota": (q[9:12], 4, False),
        # A folha não contém vitória: usa a guarda como pose final.
        "vitoria": ([q[0]], 2, False),
    }, altura=recortar(q[0]).height, alinhar_personagem=True)


def importar_magia_mago():
    # Folha anterior (1200x896): 8 poses no topo, 3 projéteis na terceira
    # linha, partículas à direita e 2 impactos na última linha.
    q = regioes(abrir("efeitos_magia_mago.png"), [
        (0, 515, 330, 670), (330, 515, 610, 670), (610, 515, 920, 670),
        (0, 670, 310, 896), (310, 670, 620, 896), (920, 515, 1200, 670),
    ], 1200, 896)
    montar("magia_mago", EFEITOS, {
        "projetil": (q[:3], 10, True),
        "impacto": (q[3:], 8, False),
    })


def importar_investida():
    # A folha original tem 3 poses na metade superior e 4 efeitos abaixo.
    # Ignora a faixa branca e os personagens; usa só os efeitos verde/dourado.
    q = regioes(abrir("investida_dupla.png"), [
        (0, 160, 105, 345), (105, 160, 255, 345),
        (255, 160, 476, 345), (280, 345, 476, 421),
    ], 476, 421)
    montar("investida_dupla", EFEITOS, {"efeito": (q, 7, False)})


def importar_thyr():
    q = grade(abrir("thyr_colapso.png"), 3, 1)
    montar("thyr_colapso", EFEITOS, {
        "carregar": (q, 4, False),
        "carregado": ([q[2]], 2, True),
    }, altura=recortar(q[0]).height, alinhar_personagem=True)


def importar_colapso():
    q = grade(abrir("efeito_colapso_magmatico.png"), 3, 2)
    montar("colapso_magmatico", EFEITOS, {"efeito": (q, 6, False)})


if __name__ == "__main__":
    erros = []
    for tarefa in (importar_mago, importar_magia_mago, importar_investida,
                   importar_thyr, importar_colapso):
        try:
            tarefa()
        except (OSError, ValueError) as e:
            erros.append(f"{tarefa.__name__}: {e}")
    if erros:
        print("\nPendências (as demais folhas foram processadas):")
        for erro in erros:
            print("-", erro)
        raise SystemExit(1)
    print("\nImportação concluída. Abra a Godot para importar as novas texturas.")
