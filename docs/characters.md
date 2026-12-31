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

Índices fora do intervalo dão a volta. Uma chave ausente, comum em partidas antigas, é derivada do ID do habitante, sempre com o mesmo resultado. A exceção é `accessory`, que ausente significa nenhum.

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

No inverno o casaco tem o mesmo corte para todos, com cores por profissão em `winter_coats`, `winter_scarves` e `winter_hats`. A arte é cinza e `villager_winter.gdshader` colore apenas as áreas neutras, preservando contorno, barras e botões. Carpinteiro e minerador têm chapéus de inverno próprios (`winter_hat`); os demais usam o gorro.

## Leitura em todos os tons de pele

Bocas e pálpebras têm uma camada de realce (`_accent`), colorida por `lip_accent_of` e `lid_accent_of`. Ela é invisível nas peles claras e aparece aos poucos nas escuras, entre `accent_fade_from` e `accent_full_at`.

## Memória de texturas

`VillagerPartLibrary` recorta cada peça e guarda cabelo, sobrancelhas, íris e realces como luminância (LA8). As cores quentes do cabelo voltam no shader. Com 120 habitantes aleatórios são cerca de 14 MB no verão e 15,4 MB depois do inverno; o teste `test_texture_memory_of_a_full_random_village` mede e limita esse valor.

## Folhas de revisão

```
godot --path . res://tests/visual/villager_review.tscn -- --output=<pasta> [--only=faces,hair]
```

Folhas: `starters`, `turnaround`, `faces`, `hair`, `accessories`, `professions`, `expressions`, `crowd`, `eyes_checkpoint`, `hair_detail`, `readability`, `clothes` e `max_zoom`.
