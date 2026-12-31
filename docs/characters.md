# Aparência dos habitantes

Complementa `docs/art-direction.md` e `docs/households.md`.

## Onde ficam os dados

Todas as variantes e regras estão em `src/presentation/villagers/villager_appearance.tres`. Os desenhos saem de `tools/art/` (`characters.py`, `faces.py`, `hair.py` e os módulos `locks*.py`, `accessories.py`, `outfits.py`) por meio de `python tools/art/generate.py`. Os SVG nunca são editados à mão.

## Chaves de aparência

| Chave | Variantes | Observação |
|---|---|---|
| `body` | 3 | Escala do corpo |
| `skin` | 10 | Tons de pele |
| `hair` | 16 | Penteados |
| `hair_color` | 12 | Cores de cabelo |
| `eyes` | 9 | Formatos de olho |
| `eye_color` | 8 | Cores de íris |
| `mouth` | 10 | Bocas |
| `accessory` | 15 | 14 acessórios; 0 é nenhum |
| `clothes` | 7 | Roupas do dia a dia, usadas sem profissão |

A simulação deve sortear cada chave com a quantidade da tabela (`appearance_variants` em `data/balance.tres`).

Índices fora do intervalo dão a volta. Uma chave ausente, comum em partidas antigas, é derivada do ID do habitante, sempre com o mesmo resultado e apenas entre os itens básicos. A exceção é `accessory`, que ausente significa nenhum.

## Básico e conquistado

`src/presentation/villagers/villager_styles.tres` (`VillagerStyleCatalog`, também em `villager_appearance.tres` no campo `styles`) separa as variantes.

`basic` é um dicionário de chave de aparência para índices:

| Chave | Índices básicos |
|---|---|
| `clothes` | 0, 1, 5 (`everyday`, `sweater`, `stripes`) |
| `hair_color` | 0 a 6 (cores naturais) |
| `hair` | 0 a 5 e 9 a 15 |
| `accessory` | 0 (nenhum) |

Chaves fora do dicionário (`body`, `skin`, `eyes`, `eye_color`, `mouth`) são traços do habitante e sempre livres.

`earned` é uma lista de `VillagerStyleItem`: `id`, `key`, `index`, `service` e `rarity` (1 a 3).

| Serviço | Raridade 1 | Raridade 2 | Raridade 3 |
|---|---|---|---|
| `vision` | `accessory` 1 | `accessory` 10 | |
| `grooming` | `accessory` 2, 4, 14; `hair` 6, 8; `hair_color` 11 | `accessory` 3, 5, 12; `hair` 7; `hair_color` 7, 8 | `accessory` 7; `hair_color` 9, 10 |
| `fashion` | `clothes` 2, 3; `accessory` 6, 13 | `clothes` 4; `accessory` 9, 11 | `clothes` 6; `accessory` 8 |

Um acessório pode não aparecer com o penteado atual (`excluded_hair`). Quem sorteia o item deve considerar isso; brincos, por exemplo, só aparecem com penteados que deixam as orelhas à mostra.

## Chapéu de profissão

`VillagerVisual.set_profession_headwear` liga o chapéu. O diretor liga quando o local de trabalho tem nível igual ou maior que `headwear_level` (2) de `villager_settings`. Desligado, o inverno usa o gorro comum.

## Tamanho no mundo

`villager_scale`, em `villager_settings.gd`, multiplica o tamanho de todos. O padrão é 1.0; 0.7 é o valor planejado para as construções maiores.

## Regras de combinação

- Com chapéu, os acessórios do espaço `head` somem, os enfeites altos do penteado (coques e chumaços) ficam escondidos e o cabelo é cortado na borda do chapéu por `villager_hair.gdshader`, sem arte extra.
- Com roupa de inverno, o cachecol substitui os acessórios do espaço `neck`.
- Cada acessório lista em `excluded_hair` os penteados com os quais não aparece.

## Expressões

`neutral`, `happy`, `sad`, `tired`, `hungry`, `cold`, `surprised`, `sleeping`, `effort` e `closed`. O piscar usa os olhos fechados e só acontece quando a expressão mantém os olhos do próprio habitante.

## Profissões

| Profissão | `outfit_id` | `tool_id` | Animação |
|---|---|---|---|
| Fazendeiro | `farmer` | `hoe` | golpe |
| Lenhador | `lumberjack` | `axe` | golpe |
| Construtor | `builder` | `hammer` | golpe |
| Alfaiate | `tailor` | `needle` | costura |
| Pescador | `fisher` | `rod` | espera com a vara |
| Curandeiro | `healer` | `herbs` | preparo |
| Animador | `entertainer` | `lute` | tocar |
| Carpinteiro | `carpenter` | `saw` | serrar |
| Minerador | `miner` | `pickaxe` | golpe |
| Pastor | `herder` | `crook` | espera com o cajado |
| Oculista | `optometrist` | `lens` | preparo |
| Cabeleireiro | `hairdresser` | `comb` | preparo |
| Estilista | `stylist` | `hanger` | segurar o cabide |

No inverno o casaco tem o mesmo corte para todos, com cores por profissão em `winter_coats`, `winter_scarves` e `winter_hats`. A arte é cinza e `villager_winter.gdshader` colore apenas as áreas neutras, preservando contorno, barras e botões. Carpinteiro e minerador têm chapéus de inverno próprios (`winter_hat`); os demais usam o gorro.

## Animações

`VillagerVisual.play(nome)` aceita `idle` (com cinco variações), `walk`, `carry`, `work`, `sit`, `warm`, `chat`, `wave` e `sleep`. O cálculo fica em `villager_animator.gd`.

`work` escolhe o ciclo pela ferramenta (`set_tool`), com a tabela `work_styles`: `till`, `chop`, `hammer`, `mine`, `saw`, `stitch`, `fish`, `grind`, `play`, `herd`, `inspect`, `groom` e `present`. Todos existem de frente e de costas (`set_facing`).

`set_load(id)` coloca nas duas mãos `crate`, `sack`, `basket`, `log`, `fish`, `planks` ou `stone`; `set_load(&"")` solta.

## Pontos internos das construções

As coordenadas são em células a partir da célula da construção: `GridProjection.grid_to_screen(Vector2(building.cell) + ponto)`.

| Uso | Chamada | Posição do nó |
|---|---|---|
| Trabalho | `set_tool(ferramenta)`, `set_facing(...)`, `play(&"work")` | ponto de trabalho |
| Sentar | `play(&"sit")` | ponto; subtrair `height` se o assento for elevado |
| Deitar | `lie_down(feet, cor_da_coberta)` | ponto de descanso menos `Vector2(0, height)` |

Na cama a origem do nó é o travesseiro. `feet` (1, 0) aponta os pés para baixo e à direita; (0, 1), para baixo e à esquerda. Deitado, o desenho usa 0,7 da escala normal. Qualquer outra animação levanta o habitante.

## Zoom distante

Todas as peças têm mipmaps. Abaixo de `far_zoom` (0,3), o diretor passa a atualizar as poses a cada `far_pose_interval` (0,25 s).

## Leitura em todos os tons de pele

Bocas e pálpebras têm uma camada de realce (`_accent`), colorida por `lip_accent_of` e `lid_accent_of`. Ela é invisível nas peles claras e aparece aos poucos nas escuras, entre `accent_fade_from` e `accent_full_at`.

## Memória de texturas

`VillagerPartLibrary` recorta cada peça e guarda cabelo, sobrancelhas, íris e realces como luminância (LA8). As cores quentes do cabelo voltam no shader. Com 120 habitantes aleatórios são cerca de 16 MB no verão e 17,5 MB depois do inverno; o teste `test_texture_memory_of_a_full_random_village` mede e limita esse valor.

## Folhas de revisão

```
godot --path . res://tests/visual/villager_review.tscn -- --output=<pasta> [--only=faces,hair]
```

Folhas: `starters`, `turnaround`, `faces`, `hair`, `accessories`, `professions`, `expressions`, `crowd`, `eyes_checkpoint`, `hair_detail`, `readability`, `clothes`, `styles`, `max_zoom`, `walk`, `idle`, `loads`, `work_front`, `work_back`, `rest`, `scale` e `far`.
