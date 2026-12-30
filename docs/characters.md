# Aparência dos habitantes

Complementa `docs/art-direction.md` e `docs/households.md`.

## Onde ficam os dados

Todas as variantes e regras estão em `src/presentation/villagers/villager_appearance.tres`. Os desenhos saem de `tools/art/` (`characters.py`, `faces.py`, `hair.py`, `accessories.py`, `outfits.py`) por meio de `python tools/art/generate.py`. Os SVG nunca são editados à mão.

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

- Com chapéu, os acessórios do espaço `head` somem, os enfeites altos do penteado (coques e chumaços) ficam escondidos e os penteados volumosos usam um recorte próprio (`_capped`).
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

No inverno todos vestem o mesmo casaco. Carpinteiro e minerador têm chapéus de inverno próprios (`winter_hat`); os demais usam o gorro.

## Folhas de revisão

```
godot --path . res://tests/visual/villager_review.tscn -- --output=<pasta> [--only=faces,hair]
```

Folhas: `starters`, `turnaround`, `faces`, `hair`, `accessories`, `professions`, `expressions` e `crowd`.
