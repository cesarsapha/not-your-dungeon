# Not Your Dungeon

![Not Your Dungeon](arte/ui/logo.png)

RPG tático por turnos em 2D, desenvolvido em **Godot**, no qual o jogador controla monstros que lutam contra as inquisições humanas e buscam recuperar a liberdade de escolher seu próprio destino.

Projeto acadêmico em desenvolvimento. A versão atual é uma **demonstração completa da primeira masmorra, o Abismo de Cristais** (Fases 1.1 a 1.5), do início até a tela de conclusão. As Fases 1.2 a 1.5 estão documentadas em [`docs/MASMORRA_1.md`](docs/MASMORRA_1.md). O GDD descreve também as funcionalidades planejadas para o jogo completo.

## Como executar

1. Abra a Godot 4 (o README original indica a versão 4.7.2).
2. Importe o arquivo `project.godot` na raiz do repositório.
3. Pressione **F5** para iniciar o jogo.

## Controles

| Tecla | Ação |
|---|---|
| WASD / setas direcionais | Movimentação durante a exploração |
| Setas direcionais | Navegação nos menus de combate |
| Z | Interagir, confirmar e avançar diálogos |
| X | Voltar ou cancelar |
| C ou Tab | Menu da equipe (equipamentos, magias e bolsa) durante a exploração |
| Esc | Pausa: continuar, equipe e itens, salvar, carregar, opções, voltar à tela inicial ou sair do jogo |
| F11 ou Alt+Enter | Alterna entre janela e tela cheia (em qualquer tela) |

### Opções

Na tela inicial (**Opções**) e na pausa (**Esc > Opções**):
- **Tela cheia:** Janela / Tela cheia (o mesmo que F11).
- **Música** e **Efeitos sonoros:** volume de 0 (mudo) a 10, com esquerda/direita ou clicando nos segmentos da barra. Ao mudar os efeitos, toca um som de amostra.
- As opções valem para todas as partidas e ficam em `user://configuracoes.cfg` (separadas dos saves). Código: autoload `Configuracoes` ([`scripts/comum/configuracoes.gd`](scripts/comum/configuracoes.gd)) e a tela [`scripts/menu/tela_opcoes.gd`](scripts/menu/tela_opcoes.gd).

## Protótipo atual

O jogo abre na **tela inicial**, com o logo sobre a sala do trono escurecida, tochas piscando e fagulhas de cristal.
- **Continuar** (só aparece se houver um save) abre o save mais recente, mostrando o espaço, a sala, a equipe e as moedas.
- **Carregar jogo** abre os espaços de save para escolher qual carregar (ou excluir).
- **Novo jogo** (ou **Jogar**, sem save) começa do zero na sala do trono.
- **Opções** abre tela cheia e volumes.
- **Sair** fecha o jogo.
- A tela inicial tem música própria (`tela_inicial`) e som ao começar o jogo (`inicio_jogo`).
- Para escolher: setas, W/S ou o mouse. Para confirmar: Z, Enter ou clique.
- Código em [`scripts/menu/tela_inicial.gd`](scripts/menu/tela_inicial.gd).

A Fase 1.1 apresenta quatro ambientes conectados, seguindo o GDD, com exploração em perspectiva superior 3/4, cenários em pixel art, diálogos com retratos e combates em telas próprias.

| Tela | Cenário | Acontecimento |
|---|---|---|
| 1 | Sala do trono | Zork ordena que Spike colete cristais. |
| 2 | Corredor | Spike encontra a picareta ([Z] para pegar, com som); ela vai para a **bolsa** (menu C > Bolsa, item do tipo "chave"). A saída só libera depois de pegá-la. |
| 3 | Câmara dos cristais | Spike minera o cristal (som e lascas a cada golpe); na terceira picaretada uma flecha zune, crava no cristal e Spike reage. **Easter Egg:** quem continuar minerando ganha o **Cristal Dourado** (acessório: ATQ +3, DEF +3, VEL +1, MAG +3) na 8ª picaretada. |
| 4 | Sala de resgate | Spike enfrenta **dois mercenários básicos** (primeiro combate), coleta a chave após a vitória e liberta Gordot. Após o diálogo, Gordot entra para a equipe e acompanha Spike. |
| Fim | — | Saindo da sala de resgate com o Gordot, aparece a tela **Fase 1.1 concluída**; Z segue para a Fase 1.2. Perder o combate permite tentar de novo. |

### Fases 1.2 a 1.5

| Fase | Salas | Acontecimento |
|---|---|---|
| 1.2 Riquezas e armamentos | Corredor estreito, sala de tesouros, kobolds comerciantes | Moedas, baús, equipamentos e loja |
| 1.3 Biblioteca | Corredor da biblioteca, biblioteca saqueada | Combate contra 3 magos mercenários; pergaminhos ensinam magias (MP) |
| 1.4 Prisões | Corredor das prisões, cela de Thyr | Alavanca, recrutamento de Thyr (Onda Infernal), braseiro de descanso |
| 1.5 Câmara principal | Sala final | Spike, Gordot e Thyr contra o Líder, um lacaio e um arqueiro; encerramento com Zork e tela de fim da demonstração |

### Salvamento, status e interface

- **Save com espaços** ([`scripts/comum/salvamento.gd`](scripts/comum/salvamento.gd), autoload `Salvamento`; tela em [`scripts/menu/tela_saves.gd`](scripts/menu/tela_saves.gd)):
  - **Automático:** o jogo salva sozinho ao entrar em cada sala de exploração.
  - **Espaços 1, 2 e 3 (manuais):** em **Esc > Salvar jogo**, escolha o espaço; um espaço ocupado pede confirmação antes de ser substituído.
  - **Carregar:** na tela inicial (**Continuar** = save mais recente, ou **Carregar jogo** para escolher) e em **Esc > Carregar jogo**.
  - **Excluir:** escolha o espaço e **Excluir save** (pede confirmação; não dá para desfazer). Vale para o automático também.
  - Cada espaço mostra a equipe (retratos), a sala, a data e as moedas. Arquivos: `user://save_auto.json`, `save_1.json`, `save_2.json`, `save_3.json` (o `save.json` de versões anteriores vira o automático).
  - Guarda moedas, itens, equipe, equipamentos, magias, HP/SP/MP e o que já foi feito em cada sala. Ao carregar, a equipe volta para a entrada da sala gravada. Não salva durante combates. Ao concluir a demonstração, só o salvamento automático é apagado; os espaços manuais ficam.
- **Status entre combates:** o HP **não** volta sozinho depois de uma batalha (use poções no menu C > Bolsa ou descanse no braseiro da cela de Thyr). SP e MP recuperam metade do que foi gasto. Quem cair num combate vencido levanta com 25% do HP. Ao perder e tentar de novo, todos começam com pelo menos metade do HP.
- **Menu da equipe (C ou Tab) desde a sala do trono**, e **moedas no canto da tela desde o início**.
- **Magias por personagem:** cada pergaminho ensina a magia a **um** monstro, escolhido ao pegar o pergaminho (ou guardado na bolsa para ler depois, em C > Bolsa). Thyr já chega sabendo Chama Fátua.
- **Interface:** o objetivo atual aparece num quadro no canto superior esquerdo (também nas salas da Fase 1.1), as teclas de atalho aparecem em "chips" no canto inferior direito (somem em diálogos), e as saídas são indicadas por **setas** discretas no chão, que acendem quando a equipe se aproxima. O menu de combate segue o visual dos outros menus (fichas da equipe com retrato e barras de HP/SP/MP, botões e quadro de descrição).
- **Textos e diálogos:** todas as salas usam a mesma caixa de diálogo ([`scripts/comum/caixa_dialogo.gd`](scripts/comum/caixa_dialogo.gd)), com retrato emoldurado, placa com o nome na cor de cada personagem e o texto aparecendo letra por letra (Z completa a fala; Z de novo passa para a próxima). Avisos de interação, mensagens rápidas e mensagens do combate têm fundo e moldura, com a tecla em destaque ([`scripts/comum/aviso_texto.gd`](scripts/comum/aviso_texto.gd)). Entradas de fase e a tela de conclusão usam faixas de título com filetes de ouro (`EstiloUI.faixa_titulo`).

As salas novas usam **cenários provisórios** até a arte definitiva existir; a lista do que falta está em [`docs/ASSETS_PENDENTES.md`](docs/ASSETS_PENDENTES.md).

### Cenários

| Sala do trono | Corredor |
|---|---|
| ![Sala do trono](arte/cenarios/masmorra_1/sala_do_trono.png) | ![Corredor](arte/cenarios/masmorra_1/corredor.png) |

| Câmara dos cristais | Sala de resgate |
|---|---|
| ![Câmara dos cristais](arte/cenarios/masmorra_1/camara_cristais.png) | ![Sala de resgate](arte/cenarios/masmorra_1/sala_resgate.png) |

| Sala final |
|---|
| ![Sala final](arte/cenarios/masmorra_1/sala_final.png) |

## Personagens

| Personagem | Aparência | Especialidade / função | Habilidade |
|---|---|---|---|
| Spike | Réptil verde com cimitarra e cachecol roxo | Agilidade; age primeiro | Investida Esmeralda |
| Gordot | Ogro roxo com tronco de madeira | Defesa; bônus de vida | Impacto Colossal |
| Thyr | Armadura vazia com garra e espada flamejantes | Magia; recrutado na Fase 1.4 | Onda Infernal (dano mágico em área, queimadura) |
| Zork | Cavaleiro de armadura escura, lança e aura ciano | Imperador da masmorra, NPC | Lâminas Espectrais do Imperador (planejada para combate) |

| Spike | Gordot | Thyr | Zork |
|---|---|---|---|
| ![Spike](arte/personagens/monstros/spike.png) | ![Gordot](arte/personagens/monstros/gordot.png) | ![Thyr](arte/personagens/monstros/thyr.png) | ![Zork](arte/personagens/monstros/zork.png) |

### Inimigos

| Mercenário lacaio | Mercenário arqueiro | Mercenário líder |
|---|---|---|
| ![Lacaio](arte/inimigos/mercenario.png) | ![Arqueiro](arte/inimigos/mercenario_arqueiro.png) | ![Líder](arte/inimigos/mercenario_chefe.png) |
| Combatente corpo a corpo com espada | Combatente à distância com besta | Chefe com maça pesada e sprite próprio |

## Sistema de combate

Combate por turnos, sem grade de movimentação. A ordem das ações considera a velocidade das unidades. As ações disponíveis incluem ataque básico, defesa, habilidade especial, magia (gasta MP), item e fuga (quando permitida pelas regras do encontro).

- **Investida Esmeralda:** custa 8 SP, possui multiplicador de ataque de 1,5 e inicia a combinação com Gordot.
- **Impacto Colossal:** custa 10 SP, possui multiplicador de ataque de 1,7 e provoca os inimigos por dois turnos, com redução de 30% no dano recebido.
- **Investida Dupla:** combo ativado quando Spike utiliza Investida Esmeralda e Gordot utiliza Impacto Colossal na mesma rodada, nessa ordem. Causa dano adicional em todos os inimigos ((ataque de Spike + ataque de Gordot) × 0,65).
- **Colapso Magmático (Thyr, só no confronto final):** liberado depois de uma Investida Dupla; uso único. Thyr carrega num turno e libera no seguinte: cerca de 70 de dano mágico no Líder e 45 nos demais.
- **Fúria do Líder:** abaixo da metade da vida, o Líder enfurece uma vez (ataque +25% e Golpe de Maça mais frequente).
- **Defesa:** reduz o dano recebido em 50%.
- **Onda Infernal (Thyr):** custa 12 SP, dano mágico em todos os inimigos, 40% de chance de queimadura.
- **Poção:** recupera 40 HP. **Éter:** recupera 20 MP.

### Atributos do protótipo

| Unidade | HP máximo | SP | Ataque | Defesa | Velocidade |
|---|---:|---:|---:|---:|---:|
| Spike | 120 | 40 | 20 | 6 | 14 |
| Gordot | 192 | 30 | 16 | 10 | 4 |
| Thyr | 105 | 30 | 14 | 6 | 7 |
| Mago mercenário | 100 | 0 | 10 | 3 | 9 |
| Lacaio | 45 (95 na Fase 1.5) | 0 | 18 (22 na Fase 1.5) | 4 | 8 |
| Arqueiro | 35 (75 na Fase 1.5) | 0 | 21 (24 na Fase 1.5) | 2 | 10 |
| Líder | 345 (só aparece na Fase 1.5) | 0 | 33 (41 em fúria) | 9 | 6 |

Os valores são provisórios e devem ser conferidos em `scripts/combate/banco_dados.gd`, fonte de referência para o balanceamento. O HP de Gordot inclui o bônus de 20% sobre sua vida base de 160.

**Balanceamento (29/11):** só o **dano de ataque** dos humanos foi aumentado (lacaio 12 → 18, arqueiro 14 → 21, líder 17 → 30); a vida de todos ficou igual. Medido com o teste automático, 10 jogos por combate, com o bot usando habilidades e combo:

| Combate | Rodadas | Vida final média |
|---|---|---|
| Resgate (Spike contra dois lacaios) | 4 | Spike 50% |
| Chefe, reservado para a Fase 1.5 (Spike e Gordot) | 4 | Spike 61%, Gordot 62% (pior caso 33%) |

**Balanceamento da versão final (04/12):** o confronto final estava fácil (vencido em 4 rodadas com a equipe quase intacta). Mudanças: Colapso Magmático de ~100/65 para ~70/45 de dano; Investida Dupla de 0,8 para 0,65; Líder com 380 de vida (depois do teste manual, 345), ataque 33 e fúria; lacaio e arqueiro do final mais resistentes e um pouco mais fortes; recompensa da biblioteca 40 → 45. Um kobold comerciante na cela de Thyr vende antes do chefe, para as moedas da biblioteca e das prisões terem uso. Medição com o bot (habilidades, magias e combos):

| Combate | Rodadas | Vida final |
|---|---|---|
| Resgate (Spike sozinho) | 4 | Spike ~40-45% |
| Biblioteca (Spike e Gordot, sem equipamentos) | 4 | Spike ~40-45%, Gordot ~70% |
| Final (Spike, Gordot e Thyr, sem equipamentos) | 8-9 | um monstro costuma cair; vitória apertada |
| Final no fluxo completo (com equipamentos e magias) | 7 | Spike 68%, Gordot 32%, Thyr 41% |

Usando **só o ataque básico**, o resgate ainda é vencido, mas no limite (cerca de 12% de vida), e a luta contra o chefe é perdida. Para repetir a medição: `Godot_v4.7.2-stable_win64_console.exe --headless --path . res://cenas/combate.tscn -- --autoteste`. Acrescente `--so-ataque` para simular quem só ataca. A linha `RESULTADO` mostra rodadas e vida final.

## Arte e animações

Os recursos atuais utilizam pixel art. As folhas de personagens contêm animações de combate e exploração, incluindo poses de guarda, ataques, habilidades, defesa, dano, vitória, derrota e movimentação. A presença de uma animação na folha não significa necessariamente que sua mecânica já foi implementada.

As folhas originais usam grades de 3 colunas por 4 linhas e ficam em `arte/sprites_originais/`. Personagens que não participam da exploração podem possuir somente folhas de combate.

Para processar as folhas:

```bash
python -m pip install numpy pillow
python ferramentas/importar_sprites.py
```

O importador remove o fundo, separa os quadros, gera folhas PNG com transparência e metadados JSON de animação, além de prévias. A remoção do fundo depende da cor e da organização das folhas originais.

Os nomes seguem o padrão `<personagem>_combate1.png`, `<personagem>_combate2.png` e `<personagem>_exploracao.png`, sem acentos ou espaços.

## Organização do código

| Caminho | Responsabilidade |
|---|---|
| `cenas/` | Cenas da Godot |
| `scripts/combate/banco_dados.gd` | Atributos, habilidades e combos |
| `scripts/combate/combate.gd` | Turnos, interface, regras e encontros |
| `scripts/combate/combatente.gd` | Unidades em batalha, vida, dano e animações |
| `scripts/exploracao/jogador.gd` | Movimentação, animações e limites caminháveis |
| `scripts/exploracao/sala_do_trono.gd` | Diálogo inicial com Zork |
| `scripts/exploracao/corredor.gd` | Exploração e transição |
| `scripts/exploracao/camara_cristais.gd` | Mineração e emboscada |
| `scripts/exploracao/sala_resgate.gd` | Primeiro encontro, chave, diálogo e recrutamento |
| `scripts/exploracao/sala_final.gd` | Fase 1.5: apresentação do chefe e encerramento com Zork |
| `scripts/exploracao/fase_concluida.gd` | Telas de fim da Fase 1.1 e da demonstração |
| `scripts/exploracao/sala_base.gd` | Base das salas novas: chão, seguidores, interações, moedas, baús, saídas, diálogos |
| `scripts/exploracao/<sala>.gd` | Uma por sala das Fases 1.2 a 1.4 (ver `docs/MASMORRA_1.md`) |
| `scripts/comum/progresso.gd` | Autoload `Progresso`: moedas, itens, equipe, equipamentos, magias e MP entre cenas |
| `scripts/comum/catalogo_itens.gd` | Itens, preços e bônus de equipamento |
| `scripts/comum/cenarios.gd` | Cenário definitivo ou provisório de cada sala |
| `scripts/comum/caixa_dialogo.gd` | Caixa de diálogo com retratos |
| `scripts/combate/magia.gd`, `encontros.gd`, `efeitos_combate.gd` | Magias, dados dos encontros e partículas de combate |
| `scripts/menu/menu_equipe.gd`, `loja.gd` | Menu da equipe e loja dos kobolds |
| `testes/` | Teste automático do fluxo completo e capturas de tela |
| `scripts/comum/sons.gd` | Autoload `Sons`: efeitos sonoros (`Sons.tocar("impacto")`), música (`Sons.tocar_musica("combate")`) e som de fundo das salas (`Sons.tocar_ambiente("ambiente_caverna")`) |
| `scripts/comum/configuracoes.gd` | Autoload `Configuracoes`: tela cheia (F11) e volumes de música e efeitos |
| `scripts/exploracao/transicao_combate.gd` | Efeito visual reutilizável de entrada em batalha |
| `scripts/comum/folha_sprites.gd` | Carregamento das animações |
| `ferramentas/importar_sprites.py` | Processamento dos sprites |
| `arte/` | Recursos visuais |
| `audio/` | Recursos sonoros |
| `docs/` | GDD e documentação |

## Desenvolvimento futuro

- Arte definitiva dos cenários das Fases 1.2 a 1.4 e dos magos mercenários.
- Substituição do marcador provisório da chave pelo sprite definitivo.
- Aprimoramento das animações de ataque e dos projéteis durante o combate.
- Stagger, moral, acertos críticos com interação de tempo e progressão de nível.
- Salvar e carregar o jogo; masmorras 2 a 5.

O GDD contém a visão ampliada do jogo; nem todos os sistemas descritos nele estão disponíveis no protótipo.

## Documentação

- [GDD completo](docs/GDD_Not_your_Dungeon.docx)
- [Resumo do GDD](docs/GDD.md)
- [Masmorra 1: Fases 1.2 a 1.5](docs/MASMORRA_1.md)
- [Recursos artísticos pendentes](docs/ASSETS_PENDENTES.md)

## Equipe

- Cesar Sapha
- Vitor Souza
- Tales Fernandes
- Pietro Pelozato Maeda

## Efeitos sonoros

Os sons ficam em [`audio/sfx/`](audio/sfx/) e passam pelo bus **SFX** (`default_bus_layout.tres`). Foram sintetizados por [`ferramentas/gerar_sfx.py`](ferramentas/gerar_sfx.py) (sem arquivos de terceiros, então não há questão de licença). Para trocar um som, coloque o novo `.wav` com o **mesmo nome** e abra a Godot. Para gerar de novo: `python ferramentas/gerar_sfx.py` (ou só alguns: `python ferramentas/gerar_sfx.py passo combo`).

Um nome com variações numeradas (`passo_1.wav`, `passo_2.wav`...) é chamado sem o número (`Sons.tocar("passo")`), e uma das variações é sorteada a cada vez.

| Som | Quando toca |
|---|---|
| `passo_1..4` | Andando na exploração |
| `dialogo_avancar` | Cada fala do diálogo |
| `escada` | Saindo da sala do trono pela escada |
| `menu_mover`, `menu_confirmar`, `menu_voltar`, `menu_erro` | Menus do combate (erro: sem SP, sem poção, não pode fugir) |
| `inicio_combate` | Começo da batalha |
| `ataque_cimitarra`, `ataque_tronco`, `ataque_espada` | Ataque básico do Spike, do Gordot e do lacaio |
| `besta_disparo` | Ataque e Disparo Perfurante do arqueiro |
| `golpe_pesado` | Golpe Pesado do lacaio |
| `colapso_carregar`, `colapso_explosao` | Colapso Magmático: Thyr carregando / explosão |
| `item_pegar` | Pegar a picareta e itens importantes |
| `minerar`, `cristal_quebra` | Cada picaretada / o Cristal Dourado do Easter Egg |
| `flecha_zunido`, `flecha_impacto`, `spike_alerta` | A flecha da emboscada se aproximando, cravando no cristal e a reação de Spike |
| `salvar_jogo`, `inicio_jogo` | Salvar pelo menu de pausa / começar ou continuar na tela inicial |
| `impacto`, `impacto_forte` | Golpe acertando (forte: habilidades) |
| `defender`, `bloqueio` | Escolher Defender / levar golpe defendendo |
| `investida_esmeralda`, `investida_relampago`, `golpe_maca` | Investida Esmeralda (Spike), Impacto Colossal (Gordot) e Golpe de Maça (Líder) |
| `provocar` | Gordot atraindo os ataques (Impacto Colossal) |
| `pocao` | Usar Poção |
| `veneno` | Dano de veneno no começo do turno |
| `combo_pronto`, `combo` | Aviso de combo disponível / Investida Dupla |
| `derrotado` | Personagem derrotado |
| `vitoria`, `derrota` | Vinheta curta no fim da batalha |
| `voz` | "Voz" dos diálogos: uma sílaba a cada 3 letras digitadas, com um tom por personagem (`TOM_VOZ` em `caixa_dialogo.gd`: Spike agudo, Gordot e Thyr graves, kobolds bem agudos) |
| `menu_abrir`, `menu_fechar` | Abrir e fechar a pausa e o menu da equipe |
| `equipar` | Trocar um equipamento no menu da equipe |
| `excluir` | Excluir um save |
| `objetivo` | O objetivo do HUD mudou |
| `titulo_fase` | Faixa com o nome da fase ao entrar |
| `transicao_sala` | Passar de uma sala para outra |
| `saida_bloqueada` | Tentar sair por uma passagem ainda fechada (também a bufada do animal de carga, em tom grave) |
| `chave`, `cela_abrir` | Pegar a chave e abrir as correntes de Gordot (sala de resgate) |
| `selo_quebra` | Romper o selo mágico da cela de Thyr |
| `furia` | O Líder enfurece (metade do HP) |
| `kobold_1..3` | Falar com os kobolds (sala dos comerciantes e o vendedor da cela) |
| `ambiente_caverna`, `ambiente_tochas` | Som de fundo em loop (vento e gotas nas cavernas; fogo nas salas com tochas e braseiros). A sala de cada um está em `Cenarios.AMBIENTES`; some no combate, na tela inicial e na conclusão |

O som de cada personagem e habilidade é configurado em `banco_dados.gd` (`som_ataque` da unidade; `som` e `som_impacto` da habilidade).

## Trilha sonora

As músicas ficam em [`audio/musica/`](audio/musica/) e passam pelo bus **Musica**, um pouco mais baixas que os efeitos. São compostas e sintetizadas por [`ferramentas/gerar_musica.py`](ferramentas/gerar_musica.py) (as notas estão escritas no próprio script). Para gerar de novo: `python ferramentas/gerar_musica.py`.

| Faixa | Onde toca | Clima |
|---|---|---|
| `sala_do_trono` | Sala do trono e a chegada do Zork no fim | Ré menor, 84 BPM: fanfarra de trompas, órgão, cravo, flauta e cordas (46 s) |
| `combate` | Batalhas comuns | Lá menor, 150 BPM: baixo pulsado, melodia chiptune, bateria, cordas em síncope e trompas (38 s) |
| `chefe` | Confronto final contra o Líder | Ré menor, 168 BPM: cordas em tremolo, trompas e coro no último bloco (34 s) |
| `tela_inicial` | Tela inicial | Ré menor, 70 BPM: coro, sinos de cristal, harpa e flauta (55 s) |
| `masmorra` | Corredores, câmara dos cristais, sala de resgate (depois da luta) e tesouros | Lá dórico, 64 BPM: eco de caverna, harpa, cordas e trompa distante (90 s, três seções) |
| `misterio` | Biblioteca, prisões e cela de Thyr (antes de ele entrar na equipe) | Mi frígio, 76 BPM: cravo e órgão com pizzicato furtivo e cordas em tremolo (50 s) |
| `kobolds` | Sala dos comerciantes e a loja (volta à música da sala ao fechar) | Fá maior, 116 BPM: fagote "um-pá", pizzicato e flauta saltitante (33 s) |
| `tensao` | Sala de resgate antes da luta, emboscada na câmara e câmara principal | Lá menor, 96 BPM: ostinato de pizzicato, cordas em tremolo e batimento grave (30 s) |
| `descanso` | Cela de Thyr depois que ele entra na equipe | Fá maior, 72 BPM: harpa, cordas e flauta (53 s) |
| `conclusao` | Telas de fase concluída (1.1 e fim da demonstração) | Dó maior, 100 BPM: fanfarra de trompas, harpa, cordas e tímpanos (29 s) |

- A troca de faixa é suave (fade) e a música não reinicia ao trocar de cena se for a mesma: `Sons.tocar_musica("combate")`, `Sons.parar_musica()`.
- As faixas já vêm em loop: o WAV leva o ponto de loop e a Godot o lê na importação.
- Para usar a música definitiva, coloque `audio/musica/<nome>.ogg` (ou `.wav`) com o mesmo nome. Um `.ogg` tem prioridade sobre o `.wav` e o loop é ligado pelo próprio jogo.
