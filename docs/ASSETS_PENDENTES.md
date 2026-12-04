# Recursos artísticos pendentes — Masmorra 1 (Fases 1.2 a 1.5)

Tudo abaixo já tem **substituto provisório** no jogo. Quando o arquivo final for salvo no
caminho indicado, o jogo passa a usá-lo sozinho; enquanto ele não existir, o provisório
aparece e **nada quebra** (o carregamento sempre confere `ResourceLoader.exists`).

Formato padrão: **PNG com transparência real** (fundo alfa, sem cor-chave), pixel art no
estilo dos cenários e personagens já aprovados.

## 1. Cenários (prioridade alta)

Tamanho sugerido: **1200 × 896** (igual a `sala_provisoria.png`) ou **1024 × 765** (igual a
`sala_final.png`). O jogo ajusta a altura para 720 px e centraliza. Perspectiva superior 3/4.

| Arquivo final | Sala | Provisório atual | Precisa ter |
|---|---|---|---|
| `arte/cenarios/masmorra_1/corredor_estreito.png` | Fase 1.2 — corredor estreito | `corredor.png` tingido de azul | corredor estreito, entrada à esquerda/cima, saída à direita |
| `arte/cenarios/masmorra_1/sala_tesouros.png` | Fase 1.2 — sala de tesouros | `sala_final.png` tingida de dourado | pilhas de ouro, espaço livre para 3 baús, saída lateral direita |
| `arte/cenarios/masmorra_1/sala_comerciantes.png` | Fase 1.2 — kobolds comerciantes | `camara_cristais.png` tingida | barraca ou tenda, área para o vendedor e o animal de carga |
| `arte/cenarios/masmorra_1/corredor_biblioteca.png` | Fase 1.3 — corredor da biblioteca | `corredor.png` tingido de violeta | livros caídos, tochas apagadas |
| `arte/cenarios/masmorra_1/biblioteca.png` | Fase 1.3 — biblioteca saqueada | sala genérica + estantes desenhadas por código | estantes derrubadas, mesas, saída para as prisões |
| `arte/cenarios/masmorra_1/corredor_prisoes.png` | Fase 1.4 — corredor das prisões | `corredor.png` tingido de vermelho | celas vazias, correntes |
| `arte/cenarios/masmorra_1/cela_thyr.png` | Fase 1.4 — cela de Thyr | sala genérica + grade, alavanca e braseiro por código | recuo da cela no meio da parede do fundo, alavanca, braseiro |

Ao trocar o cenário, ajuste o polígono `AREA` (chão caminhável), as posições de
interação e a saída no script da sala (`scripts/exploracao/<sala>.gd`); as coordenadas são as da imagem.

## 2. Personagens e inimigos

| Arquivo final | Uso | Provisório atual | Formato / animações |
|---|---|---|---|
| `arte/inimigos/mercenario_mago_sprites.png` + `.json` | Magos mercenários (Fase 1.3) | folha do lacaio tingida de violeta | folha padrão de combate gerada por `ferramentas/importar_sprites.py`: `parado`, `ataque`, `magia`, `defesa`, `dano`, `derrota`, `vitoria` (mínimo); `andar_frente`/`retrato` se o mago aparecer na exploração |
| `arte/inimigos/mercenario_mago.png` | Retrato/ícone do mago | — (usa o do lacaio) | quadro único, ~256 px |
| `arte/sprites_originais/mercenario_mago_combate1.png` (e `_combate2`) | Fonte da folha acima | — | grade 3 × 4, como as demais folhas originais |
| `arte/personagens/npcs/animal_de_carga_sprites.png` + `.json` | Animal de carga dos kobolds | imagem parada `animal_de_carga.png` | `parado` (respirando, 2–4 quadros); opcional `interacao` |
| `arte/personagens/npcs/vendedor_sprites.png` + `.json` | Vendedor kobold | troca entre `vendedor.png` e `vendedor_oferta.png` | `parado`, `oferta`, `retrato` |
| Linha `magia` na folha de Spike e de Gordot | Ao lançar magias aprendidas | usa a linha `habilidade`/`item` | 3–4 quadros |

## 3. Objetos e interface (gerados por código, aceitos como provisórios)

Gerados por `ferramentas/gerar_itens_masmorra1.py`. Podem ser substituídos por arte da
equipe **mantendo nome e tamanho**.

| Arquivo | Uso | Tamanho |
|---|---|---|
| `arte/objetos/moeda.png` + `moeda_sprites.png/.json` | Moedas no chão (linhas `chao` e `coleta`) | 32 × 32 por quadro |
| `arte/objetos/pergaminho_cristal.png`, `pergaminho_cura.png`, `pergaminho_arcano.png` (+ `_sprites`) | Pergaminhos de magia | 32 × 32 |
| `arte/objetos/bau_fechado.png`, `bau_aberto.png` | Baús (recortados de `assets_cenario_2`) | ~64 × 56 |
| `arte/objetos/<item>.png` (+ `_sprites`) | Equipamentos no chão: espada_enferrujada, machado_guerra, cajado_cristal, couraca_couro, escudo_ferro, amuleto_cristal, anel_veloz, talisma_arcano, cristal_oculto, eter | 32 × 32 |
| `arte/ui/icones/<item>.png` | Ícones do menu da equipe e da loja | 24 × 24 |
| Decorações desenhadas em código (`scripts/exploracao/decoracao.gd`): estante, livros, correntes, grade, alavanca, braseiro | Biblioteca, prisões e cela | podem virar PNG em `arte/objetos/` |

## 4. Sons

Gerados por `ferramentas/gerar_sfx.py` (síntese simples), em `audio/sfx/`:
`moeda`, `bau_abrir`, `compra`, `pergaminho`, `magia_fogo`, `magia_cristal`, `magia_cura`,
`magia_arcana`, `onda_infernal`, `alavanca`, `descanso`, `item_pegar`, `minerar`,
`cristal_quebra`, `flecha_zunido`, `flecha_impacto`, `spike_alerta`, `besta_disparo`,
`golpe_pesado`, `colapso_carregar`, `colapso_explosao`, `salvar_jogo`, `inicio_jogo`, `voz`,
`menu_abrir`, `menu_fechar`, `equipar`, `excluir`, `objetivo`, `titulo_fase`, `transicao_sala`,
`saida_bloqueada`, `chave`, `cela_abrir`, `selo_quebra`, `furia`, `kobold_1..3` e os fundos em loop
`ambiente_caverna` e `ambiente_tochas` (WAV mono; os fundos têm Loop marcado na importação).
Podem ser trocados por gravações finais com o mesmo nome.

Músicas sintetizadas por `ferramentas/gerar_musica.py` (provisórias, podem ser trocadas por
`.ogg` com o mesmo nome): `tela_inicial`, `masmorra`, `misterio` (biblioteca e
prisões) e `chefe` (confronto final), além de `kobolds`, `tensao`, `descanso` e
`conclusao`. Todas são mono a 22 kHz e ficam comprimidas (QOA) no jogo exportado.

Ícones gerados por código: `arte/ui/icones/picareta.png` e `cristal_dourado.png`
(`python ferramentas/gerar_itens_masmorra1.py icones`).
