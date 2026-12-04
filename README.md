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
| Esc | Pausa: continuar, equipe e itens, voltar à tela inicial ou sair do jogo |

## Protótipo atual

O jogo abre na **tela inicial**, com o logo sobre a sala do trono escurecida, tochas piscando e fagulhas de cristal.
- **Jogar** começa um jogo novo, sem o progresso anterior da sessão, na sala do trono.
- **Sair** fecha o jogo.
- Para escolher: setas, W/S ou o mouse. Para confirmar: Z, Enter ou clique.
- Código em [`scripts/menu/tela_inicial.gd`](scripts/menu/tela_inicial.gd).

A Fase 1.1 apresenta quatro ambientes conectados, seguindo o GDD, com exploração em perspectiva superior 3/4, cenários em pixel art, diálogos com retratos e combates em telas próprias.

| Tela | Cenário | Acontecimento |
|---|---|---|
| 1 | Sala do trono | Zork ordena que Spike colete cristais. |
| 2 | Corredor | Spike encontra a picareta ([Z] para pegar); a saída só libera depois de pegá-la. |
| 3 | Câmara dos cristais | Spike minera o cristal dourado; na terceira interação, uma flecha atinge o cristal e revela a invasão. |
| 4 | Sala de resgate | Spike enfrenta **dois mercenários básicos** (primeiro combate), coleta a chave após a vitória e liberta Gordot. Após o diálogo, Gordot entra para a equipe e acompanha Spike. |
| Fim | — | Saindo da sala de resgate com o Gordot, aparece a tela **Fase 1.1 concluída**; Z segue para a Fase 1.2. Perder o combate permite tentar de novo. |

### Fases 1.2 a 1.5

| Fase | Salas | Acontecimento |
|---|---|---|
| 1.2 Riquezas e armamentos | Corredor estreito, sala de tesouros, kobolds comerciantes | Moedas, baús, equipamentos e loja |
| 1.3 Biblioteca | Corredor da biblioteca, biblioteca saqueada | Combate contra 3 magos mercenários; pergaminhos ensinam magias (MP) |
| 1.4 Prisões | Corredor das prisões, cela de Thyr | Alavanca, recrutamento de Thyr (Onda Infernal), braseiro de descanso |
| 1.5 Câmara principal | Sala final | Spike, Gordot e Thyr contra o Líder, um lacaio e um arqueiro; encerramento com Zork e tela de fim da demonstração |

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
- **Investida Dupla:** combo ativado quando Spike utiliza Investida Esmeralda e Gordot utiliza Impacto Colossal na mesma rodada, nessa ordem. Causa dano adicional aos inimigos.
- **Defesa:** reduz o dano recebido em 50%.
- **Onda Infernal (Thyr):** custa 12 SP, dano mágico em todos os inimigos, 40% de chance de queimadura.
- **Inferno Esmeralda:** combo de Investida Esmeralda (Spike) seguida da Onda Infernal (Thyr) na mesma rodada.
- **Poção:** recupera 40 HP. **Éter:** recupera 20 MP.

### Atributos do protótipo

| Unidade | HP máximo | SP | Ataque | Defesa | Velocidade |
|---|---:|---:|---:|---:|---:|
| Spike | 120 | 40 | 20 | 6 | 14 |
| Gordot | 192 | 30 | 16 | 10 | 4 |
| Thyr | 105 | 30 | 14 | 6 | 7 |
| Mago mercenário | 100 | 0 | 10 | 3 | 9 |
| Lacaio | 45 | 0 | 18 | 4 | 8 |
| Arqueiro | 35 | 0 | 21 | 2 | 10 |
| Líder | 190 (300 na Fase 1.5) | 0 | 30 | 8 | 6 |

Os valores são provisórios e devem ser conferidos em `scripts/combate/banco_dados.gd`, fonte de referência para o balanceamento. O HP de Gordot inclui o bônus de 20% sobre sua vida base de 160.

**Balanceamento (29/11):** só o **dano de ataque** dos humanos foi aumentado (lacaio 12 → 18, arqueiro 14 → 21, líder 17 → 30); a vida de todos ficou igual. Medido com o teste automático, 10 jogos por combate, com o bot usando habilidades e combo:

| Combate | Rodadas | Vida final média |
|---|---|---|
| Resgate (Spike contra dois lacaios) | 4 | Spike 50% |
| Chefe, reservado para a Fase 1.5 (Spike e Gordot) | 4 | Spike 61%, Gordot 62% (pior caso 33%) |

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
| `scripts/comum/sons.gd` | Autoload `Sons`: efeitos sonoros (`Sons.tocar("impacto")`) e música (`Sons.tocar_musica("combate")`) |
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

Os sons ficam em [`audio/sfx/`](audio/sfx/) e passam pelo bus **SFX** (`default_bus_layout.tres`). Os atuais são **provisórios**: foram sintetizados por [`ferramentas/gerar_sfx.py`](ferramentas/gerar_sfx.py) (sem arquivos de terceiros, então não há questão de licença). Para trocar um som, coloque o novo `.wav` com o **mesmo nome** e abra a Godot. Para gerar de novo: `python ferramentas/gerar_sfx.py` (ou só alguns: `python ferramentas/gerar_sfx.py passo combo`).

Um nome com variações numeradas (`passo_1.wav`, `passo_2.wav`...) é chamado sem o número (`Sons.tocar("passo")`), e uma das variações é sorteada a cada vez.

| Som | Quando toca |
|---|---|
| `passo_1..4` | Andando na exploração |
| `dialogo_avancar` | Cada fala do diálogo |
| `escada` | Saindo da sala do trono pela escada |
| `menu_mover`, `menu_confirmar`, `menu_voltar`, `menu_erro` | Menus do combate (erro: sem SP, sem poção, não pode fugir) |
| `inicio_combate` | Começo da batalha |
| `ataque_cimitarra`, `ataque_tronco`, `ataque_espada` | Ataque básico do Spike, do Gordot e dos mercenários (o arqueiro usa o de espada por enquanto) |
| `impacto`, `impacto_forte` | Golpe acertando (forte: habilidades) |
| `defender`, `bloqueio` | Escolher Defender / levar golpe defendendo |
| `investida_esmeralda`, `investida_relampago`, `golpe_maca` | Investida Esmeralda (Spike), Impacto Colossal (Gordot) e Golpe de Maça (Líder) |
| `provocar` | Gordot atraindo os ataques (Impacto Colossal) |
| `pocao` | Usar Poção |
| `veneno` | Dano de veneno no começo do turno |
| `combo_pronto`, `combo` | Aviso de combo disponível / Investida Dupla |
| `derrotado` | Personagem derrotado |
| `vitoria`, `derrota` | Vinheta curta no fim da batalha |

O som de cada personagem e habilidade é configurado em `banco_dados.gd` (`som_ataque` da unidade; `som` e `som_impacto` da habilidade).

## Trilha sonora

As músicas ficam em [`audio/musica/`](audio/musica/) e passam pelo bus **Musica**, um pouco mais baixas que os efeitos. São **provisórias**: compostas e sintetizadas por [`ferramentas/gerar_musica.py`](ferramentas/gerar_musica.py) (as notas estão escritas no próprio script). Para gerar de novo: `python ferramentas/gerar_musica.py`.

| Faixa | Onde toca | Clima |
|---|---|---|
| `sala_do_trono` | Sala do trono | Ré menor, 84 BPM: órgão, cravo, flauta e tímpano (45 s em loop) |
| `combate` | Batalha (para no fim, antes da vinheta de vitória/derrota) | Lá menor, 150 BPM: baixo pulsado, melodia chiptune e bateria (38 s em loop) |

- A troca de faixa é suave (fade) e a música não reinicia ao trocar de cena se for a mesma: `Sons.tocar_musica("combate")`, `Sons.parar_musica()`.
- As faixas já vêm em loop: o WAV leva o ponto de loop e a Godot o lê na importação.
- Para usar a música definitiva, coloque `audio/musica/<nome>.ogg` (ou `.wav`) com o mesmo nome. Um `.ogg` tem prioridade sobre o `.wav` e o loop é ligado pelo próprio jogo.
