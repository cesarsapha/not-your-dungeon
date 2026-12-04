# Masmorra 1 — Abismo de Cristais: Fases 1.2 a 1.5

Documento técnico da demonstração completa da primeira masmorra. A Fase 1.1 está no
README; aqui ficam as fases novas, os sistemas que elas usam, como testar e o que falta.

## Fluxo

```
Tela inicial -> sala do trono -> corredor -> câmara dos cristais -> sala de resgate   (Fase 1.1)
  -> "Fase 1.1 concluída" (Z continua)
  -> corredor estreito -> sala de tesouros -> kobolds comerciantes                   (Fase 1.2)
  -> corredor da biblioteca -> biblioteca (3 magos mercenários) -> pergaminhos        (Fase 1.3)
  -> corredor das prisões -> cela de Thyr (alavanca, recrutar, braseiro)              (Fase 1.4)
  -> câmara principal: Líder + lacaio + arqueiro contra Spike, Gordot e Thyr          (Fase 1.5)
  -> encerramento com Zork -> "Abismo de Cristais defendido" -> tela inicial (jogo novo)
```

| Cena | Script | O que acontece |
|---|---|---|
| `cenas/corredor_estreito.tscn` | `scripts/exploracao/corredor_estreito.gd` | 9 moedas (coleta ao passar por cima) |
| `cenas/sala_tesouros.tscn` | `sala_tesouros.gd` | 3 baús (poção + 25 moedas, espada enferrujada + 10 moedas, amuleto de cristal), couraça de couro no chão, 6 moedas |
| `cenas/sala_comerciantes.tscn` | `sala_comerciantes.gd` | Vendedor kobold abre a loja; o animal de carga dá 5 moedas uma vez |
| `cenas/corredor_biblioteca.tscn` | `corredor_biblioteca.gd` | Livros espalhados, 2 moedas |
| `cenas/biblioteca.tscn` | `biblioteca.gd` | Emboscada dos 3 magos -> combate `biblioteca`; depois, 3 pergaminhos no chão (a saída exige os três). Easter egg: insistir 5 vezes na estante da direita dá o **Cristal Oculto** |
| `cenas/corredor_prisoes.tscn` | `corredor_prisoes.gd` | Correntes, 1 éter, 2 moedas |
| `cenas/cela_thyr.tscn` | `cela_thyr.gd` | Alavanca abre a grade; falar com Thyr o recruta; Thyr acende o braseiro (ponto de descanso: MP cheio, uma única vez) |
| `cenas/sala_final.tscn` | `sala_final.gd` | Apresentação do Líder -> combate `final`; depois, encerramento narrativo com Zork |
| `cenas/fase_concluida.tscn` | `fase_concluida.gd` | Tela "1.1" ou "masmorra_1" (fim da demo; Z volta à tela inicial e limpa o progresso) |

## Sistemas

### Progresso (`scripts/comum/progresso.gd`, autoload `Progresso`)
Guarda tudo o que passa de uma cena para outra: moedas, bolsa de itens, equipe recrutada,
equipamentos de cada monstro, grimório (magias aprendidas), magias equipadas (máx. 4),
MP atual e marcas de eventos (`baú aberto`, `cela_aberta`, `biblioteca_vencida`...).
`Progresso.reiniciar()` é chamado em **Jogar** (tela inicial) e ao fim da demonstração.
As marcas antigas da Fase 1.1 continuam nos metadados da SceneTree, como antes.

### Itens e equipamentos (`scripts/comum/catalogo_itens.gd`)
| Item | Tipo | Efeito | Preço |
|---|---|---|---:|
| Poção | consumível | +40 HP | 15 |
| Éter | consumível | +20 MP | 20 |
| Espada Enferrujada | arma | ATQ +3 | (baú) |
| Machado de Guerra | arma | ATQ +6 | 70 |
| Cajado de Cristal | arma | ATQ +1, Poder mágico +6, MP +10 | 65 |
| Couraça de Couro | armadura | DEF +3 | (chão) |
| Escudo de Ferro | armadura | DEF +5, HP +10 | 65 |
| Amuleto de Cristal | acessório | HP +15, Res. mágica +2 | (baú) |
| Anel Veloz | acessório | VEL +3, ATQ +1 | 45 |
| Talismã Arcano | acessório | Poder +4, MP +10, Res. +3 | 55 |
| Cristal Oculto | acessório | Poder +5, Res. +4, HP +10 | (segredo) |

Cada monstro tem 3 espaços (arma, armadura, acessório). Vender devolve metade do preço.
Os bônus entram em `Progresso.dados_personagem(nome)`, que o combate usa para montar a equipe.

### Menu da equipe (`scripts/menu/menu_equipe.gd`) — tecla **C** ou **Tab**
Abas **Equipe** (atributos com bônus), **Equipamentos** (Z equipa/troca, X desequipa),
**Magias** (Z liga/desliga magia do monstro) e **Bolsa**. Esquerda/direita trocam de aba.

Visual em `scripts/menu/estilo_ui.gd` (pedra escura, moldura de ouro, destaques de cristal),
compartilhado com a loja e a pausa: cartões dos monstros com retrato e barras de HP/MP, o
monstro escolhido animado num pedestal, espaços de equipamento com ícones, comparação de
atributos antes de equipar (verde = melhora, vermelho = piora) e ficha detalhada de magias e itens.

### Menu de pausa (`scripts/menu/menu_pausa.gd`, autoload `Pausa`) — tecla **Esc**
Pausa o jogo nas salas e no combate (no combate, só fora dos submenus, onde Esc é "voltar").
Opções: Continuar, Equipe e itens (exploração), Voltar à tela inicial e Sair do jogo — as duas
últimas pedem confirmação, começando no "Não". Voltar à tela inicial zera o progresso (jogo
novo). Mostra também os controles. Funciona com teclado e mouse.

### Loja (`scripts/menu/loja.gd`)
Comprar/vender com esquerda/direita, Z confirma, X sai. Estoque em `Loja.ESTOQUE`.

### Magias e MP (`scripts/combate/magia.gd`, `banco_dados.gd`)
Nova opção **Magia** no menu de combate. Dano mágico = base + poder mágico × multiplicador
− resistência mágica × 0,5. O MP sobra entre combates; ao vencer, recupera 50% do que falta;
o braseiro da cela recupera tudo (só pode ser usado uma vez).

| Magia | Origem | MP | Alvo | Efeito |
|---|---|---:|---|---|
| Chama Fátua | inata de Thyr | 6 | 1 inimigo | dano 8 + 0,8×poder; 30% de queimadura (2 turnos, 5/turno) |
| Estilhaço de Cristal | Pergaminho de Cristal | 7 | 1 inimigo | dano 14 + 1,0×poder |
| Luz Restauradora | Pergaminho de Cura | 9 | 1 aliado | cura 28 + 1,0×poder |
| Tempestade Arcana | Pergaminho Arcano | 14 | todos | dano 6 + 0,7×poder |
| Raio Arcano / Chuva de Faíscas | magos inimigos | 6 / 12 | — | usadas pela IA (60% das vezes) |

Pegar um pergaminho ensina a magia na hora; ela é equipada no primeiro monstro com espaço.

### Thyr (`BancoDados.thyr()`)
HP 105, SP 30, ATQ 14, DEF 6, VEL 7, MP 45, Poder mágico 22, Res. 10.
**Onda Infernal** (12 SP): ataque mágico em **todos** os inimigos, multiplicador 1,1, 40% de
queimadura (3 turnos, 6 de dano). Novo combo: **Inferno Esmeralda** (Investida Esmeralda de
Spike seguida da Onda Infernal de Thyr na mesma rodada). A Investida Dupla (Spike -> Gordot)
continua igual.

Atributos mágicos dos outros: Spike MP 15 / poder 8 / res. 5; Gordot MP 12 / poder 6 / res. 7.

### Encontros (`scripts/combate/encontros.gd`)
| Encontro | Inimigos | Recompensa |
|---|---|---:|
| `resgate` (Fase 1.1) | 2 lacaios | 15 moedas |
| `biblioteca` (Fase 1.3) | 3 magos (HP 100, ATQ 10, DEF 3, VEL 9, MP 40, poder 21) | 40 moedas |
| `final` (Fase 1.5) | Líder (HP 345, res. 9), lacaio (HP 95), arqueiro (HP 75) | 60 moedas |

Balanceamento da versão final, medido com o bot (especiais, magias e combos): biblioteca
em 4 rodadas (Spike ~40–45%, Gordot ~70%); final aberto direto, sem equipamentos, em 8–9
rodadas, com um monstro costumando cair; final no fluxo completo, com equipamentos, em 7
rodadas (Spike 68%, Gordot 32%, Thyr 41%). Antes o final acabava em 4 rodadas com a equipe
quase intacta. Ajustes: Colapso Magmático ~70 no Líder e ~45 nos demais (era ~100/65),
Investida Dupla 0,65 (era 0,8), Líder 345 HP (era 380, reduzido após o teste manual) / ATQ 33 com **fúria** abaixo de 50% (ATQ +25%),
lacaio 95 HP / ATQ 22 e arqueiro 75 HP / ATQ 24 no final.

Economia: ~125 moedas até a loja dos kobolds (resgate 15, corredor estreito 45, tesouros 65)
e mais ~65 depois (biblioteca 45, corredores 20), gastas no **kobold da cela de Thyr**, a
última loja antes do chefe (mesmo estoque). Cristal Oculto e Cristal Dourado não são vendidos.

## Navegação entre salas

Todas as salas têm setas no chão indicando as saídas (`scripts/exploracao/marcador_saida.gd`).
Dá para voltar à sala anterior pela mesma porta por onde se entrou: trono ↔ corredor ↔ câmara
dos cristais ↔ sala de resgate (depois da luta) e corredor estreito ↔ tesouros ↔ kobolds ↔
corredor da biblioteca ↔ biblioteca (depois da luta) ↔ prisões ↔ cela de Thyr. Não há volta
entre a sala de resgate e o corredor estreito (a tela "Fase 1.1 concluída" fica no meio) nem a
partir da câmara principal (cena do chefe).

`scripts/exploracao/navegacao.gd` guarda a sala de onde o grupo saiu; a sala nova põe o grupo
junto da porta correspondente. Nas salas da `SalaBase`: `adicionar_volta(area, cena, chegada)`
e o parâmetro `chegada` de `adicionar_saida`.

## Como testar

Executável de console da Godot 4.7.2 (ajuste o caminho):

```powershell
$godot = "$env:USERPROFILE\Downloads\Godot_v4.7.2-stable_win64.exe\Godot_v4.7.2-stable_win64_console.exe"
```

| Teste | Comando | Esperado |
|---|---|---|
| Fluxo completo 1.1 -> 1.5 -> menu | `& $godot --headless --path . res://testes/teste_fluxo.tscn -- --autoteste` | última linha `FLUXO COMPLETO: ...` |
| Combate da biblioteca | `& $godot --headless --path . res://cenas/combate.tscn -- --autoteste --encontro=biblioteca` | linha `RESULTADO` |
| Combate final | `... -- --autoteste --encontro=final` (acrescente `--so-ataque` para o pior caso) | linha `RESULTADO` |
| Menu de pausa | `& $godot --headless --path . res://testes/teste_pausa.tscn` | `PAUSA OK` |
| Saves com espaços (automático, salvar/sobrescrever/excluir pela tela, carregar) | `& $godot --headless --path . res://testes/teste_save.tscn` | `SAVE OK` (usa arquivos próprios, não mexe nos saves do jogador) |
| Mouse nos menus (pausa, saves, equipe, loja, tela inicial) | `& $godot --path . res://testes/teste_mouse.tscn -- --sem-save` (com janela) | `MOUSE OK` sem `SCRIPT ERROR` |
| Mineração e Easter Egg | `& $godot --headless --path . res://testes/teste_mineracao.tscn -- --sem-save` | `MINERACAO OK` |
| Opções (volumes, mudo, tela cheia, entradas nos menus) e arquivos de áudio novos | `& $godot --headless --path . res://testes/teste_opcoes.tscn -- --autoteste` | `OPCOES OK` (não grava as opções do jogador) |
| Sala do trono (Fase 1.1) | `& $godot --headless --path . res://cenas/sala_do_trono.tscn -- --autoteste` | `SALA DO TRONO: saiu pela escada` |
| Capturas de tela | `& $godot --path . res://testes/capturas.tscn -- --sem-save --saida=C:/pasta` (com janela) | 33 PNGs (salas, menus, loja, pausa, opções, Fase 1.1 e telas de save). `--so=02,26` escolhe capturas; `--colisao` desenha chão, obstáculos e saídas |

Para jogar a partir de uma sala específica, abra a cena dela na Godot e pressione **F6**
(sem progresso salvo, a sala começa só com o Spike; o combate aberto direto usa a
`equipe_padrao` do encontro).

Se a Godot acusar "Identifier not declared" para classes novas (`CatalogoItens`, `SalaBase`...),
rode uma vez `& $godot --headless --path . --import` para atualizar o cache de classes.

## Funcionalidades pendentes

- Stagger, moral e acertos críticos com tempo (GDD).
- Progressão de nível/experiência.
- Arte definitiva dos magos e animações extras (ver `docs/ASSETS_PENDENTES.md`).
- Músicas e efeitos definitivos (os atuais são sintetizados pelos scripts de `ferramentas/`).

## Limitações conhecidas e possíveis bugs

- **Os polígonos caminháveis seguem os cenários provisórios.** Ao trocar a arte, ajuste
  `AREA`, interações e saídas de cada sala.
- Baús, vendedor, animal de carga, colunas e os objetos maiores da sala de tesouros têm
  colisão na base; decorações pequenas não.
- Os seguidores (Gordot, Thyr) andam pelo rastro do jogador e também atravessam objetos.
- Os testes foram automáticos (headless e capturas de tela). **Ninguém jogou a demo de
  ponta a ponta com teclado**; menu e loja foram exercitados por código. Vale uma rodada
  manual para conferir sensação de controle, legibilidade e ritmo dos diálogos.
- Ao fechar o jogo no meio de um diálogo/animação, a Godot pode imprimir avisos de
  "resources still in use" — são corrotinas pendentes, sem efeito no jogo.
- O retrato dos magos nos diálogos é o do lacaio (até existir a folha `mercenario_mago`).
- Não é possível fugir dos combates da demo (todos são obrigatórios). Na derrota, Z reinicia
  o combate com os itens que havia antes dele e com pelo menos metade do HP de cada monstro.
- O save leva de volta à **entrada** da sala gravada (não ao ponto exato); o que foi feito
  na sala continua feito.
- A ligação entre a saída da sala de tesouros (oeste) e a entrada dos kobolds (leste) e
  entre o corredor estreito (saída leste) e a sala de tesouros (entrada pela escada sul)
  segue a arte disponível; a segunda não é perfeitamente contínua.
