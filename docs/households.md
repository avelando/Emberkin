# Lares, alimentos, serviços e materiais

Mecânica de evolução automática das casas. Complementa `docs/architecture.md` e prevalece sobre ele quando houver diferença.

## Visão geral

Cada casa é um lar. Quando todas as necessidades de seus moradores são atendidas por tempo suficiente, a casa evolui sozinha, sem ordem do jogador nem construtores, consumindo materiais do depósito. Casas maiores abrem vagas, vagas atraem habitantes, e lares evoluídos pedem alimentos mais variados e novos serviços.

| Nível | Moradores | Necessidades para chegar ao nível | Materiais |
|---|---|---|---|
| 1 | 4 | Construção pelo jogador | Madeira |
| 2 | 6 | Cereal e peixe; diversão; conforto mínimo | Tábua e pedra |
| 3 | 8 | Cereal, peixe e fruta; diversão; saúde; conforto alto e todos com agasalho | Tábua, pedra e ferro |

Tudo é definido em dados. Um nível novo é apenas mais uma entrada.

## Regras de evolução

- Só casas lotadas evoluem.
- O progresso avança enquanto todas as necessidades estão atendidas e pausa quando alguma falta. Ele não regride.
- Com o progresso completo e as necessidades atendidas, a casa retira do depósito todos os materiais do nível de uma vez e evolui. Se faltar algum, nada é retirado e ela espera com o progresso completo.
- A retirada respeita reservas de obras e o estoque protegido definido pelo jogador, que assim pode guardar materiais para as próprias construções.
- Quando várias casas esperam, a ordem é menor nível de destino e depois ID.
- Uma casa nunca perde nível nem expulsa moradores. A falta de atendimento apenas interrompe a evolução e segue as regras gerais de fome, frio e conforto.
- A melhoria manual deixa de existir para casas. As demais edificações continuam com melhoria manual.

## População

- A partida começa com 15 habitantes no acampamento, que ocupam as casas conforme elas ficam prontas.
- Só chegam novos habitantes quando há vaga em uma casa, depois de todos os acampados terem moradia. O acampamento não atrai ninguém.
- Aparência, nome e traços são sorteados com o gerador da partida e ficam gravados.

## Alimentos

- Recursos com `category = food`: `grain`, `fish`, `fruit`. O antigo `food` vira `grain`.
- Cada habitante come 1 unidade por refeição (um intervalo de consumo). Assim, produção por intervalo equivale a pessoas alimentadas.
- A refeição divide a demanda de cada lar entre os tipos disponíveis. O que faltar de um tipo é coberto pelos outros. Lares são servidos por ID e o acampamento por último.
- Cada lar registra o que recebeu na última refeição. A necessidade de um alimento está atendida quando ele esteve presente nela.

| Edificação | Profissão | Alimento | Primavera | Verão | Outono | Inverno |
|---|---|---|---|---|---|---|
| Plantação | Fazendeiro | Cereal | bom | ótimo | bom | muito baixo |
| Pomar | Fazendeiro | Fruta | baixo | bom | ótimo | nenhum |
| Casa de pesca | Pescador | Peixe | ótimo | bom | bom | reduzido, mas ativo |

A casa de pesca exige pelo menos uma célula vizinha de água. O mapa passa a ter um rio.

## Serviços

Edificações de serviço atendem um número de habitantes proporcional aos trabalhadores ativos. A cobertura é distribuída por lares inteiros, em ordem de ID.

| Edificação | Profissão | Serviço |
|---|---|---|
| Casa de ervas (`healer_hut`) | Curandeiro (`healer`) | `health` |
| Coreto (`bandstand`) | Animador (`entertainer`) | `fun` |

Saúde é apenas cobertura de cuidado. Não existem doenças nem mortes.

## Materiais

| Recurso | Origem | Profissão | Uso principal |
|---|---|---|---|
| Madeira (`wood`) | Cabana do lenhador (`lumber_hut`) | Lenhador | Construções de nível 1, lenha e tábuas |
| Tábua (`plank`) | Serraria (`sawmill`), a partir de madeira | Carpinteiro (`carpenter`) | Níveis 2 e 3 |
| Pedra (`stone`) | Mina (`mine`) | Minerador (`miner`) | Níveis 2 e 3 |
| Ferro (`iron`) | Mina a partir do nível 2 | Minerador | Nível 3 |

- As demais edificações seguem a mesma progressão: madeira no nível 1, tábua e pedra no 2, e ferro no 3.
- A mina exige pelo menos uma célula vizinha de montanha. O mapa passa a ter uma montanha, sem construção nem passagem. A mina funciona o ano inteiro.
- Nenhum material pode ser necessário para obter a si mesmo pela primeira vez: serraria e mina de nível 1 custam só madeira, e a mina de nível 2 não custa ferro.

### Depósito

- O depósito de materiais (`stockyard`) guarda madeira, tábua, pedra e ferro. O armazém fica com alimentos, lenha, fibra, tecido e agasalhos.
- Cada material tem limite próprio, somado a uma pequena capacidade base, e melhorar o depósito aumenta os limites.
- A partida começa com um depósito de nível 1 pronto. Com o limite atingido, a produção daquele material para e nada é descartado.
- Todo custo precisa caber na capacidade alcançável antes dele.

### Estoque inicial e coleta no mapa

- A partida começa com materiais suficientes para plantação, cabana do lenhador e duas casas, mais um pouco de tábua e pedra. O ferro começa em zero.
- O mapa tem pontos de coleta: galhos caídos (`branches`, madeira), pedras soltas (`loose_stone`, pedra) e veios expostos (`ore_vein`, ferro, junto à montanha).
- O jogador toca no ponto e recebe na hora o que houver. Nenhum habitante é ocupado.
- Cada ponto se recompõe com o tempo de jogo até um máximo, inclusive com o jogo fechado. O que não cabe no depósito continua no ponto.
- A coleta ajuda no começo e evita bloqueios, mas rende bem menos que as edificações.
- Não é possível construir sobre um ponto de coleta.

## IDs novos

- Edificações: `orchard` 3x3, `fishing_house` 2x2, `healer_hut` 2x2, `bandstand` 3x3, `sawmill` 3x3, `mine` 3x3, `stockyard` 3x3
- Recursos: `grain`, `fish`, `fruit`, `plank`, `stone`, `iron`
- Pontos de coleta: `branches`, `loose_stone`, `ore_vein`
- Profissões: `fisher`, `healer`, `entertainer`, `carpenter`, `miner`
- Receitas: `grow_fruit`, `catch_fish`, `saw_planks`, `quarry_stone`, `mine_iron`
- Códigos de recusa: `NEEDS_WATER`, `NEEDS_MOUNTAIN`, `SPOT_EMPTY`, além do código existente para estoque cheio, ou `STORAGE_FULL` se não houver
- Características sorteadas (`appearance`): `body`, `skin`, `hair`, `hair_color`, `eyes`, `eye_color`, `mouth`, `accessory`, `clothes`. Em `accessory`, 0 significa nenhum.

## Consultas da fachada

```
func get_food_report() -> Dictionary
func get_feeding_report(building_id: int) -> Dictionary
func get_household_report(building_id: int) -> Dictionary
func get_service_report(service_id: StringName) -> Dictionary
func get_gathering_spots() -> Array[Dictionary]
func collect_spot(spot_id: int) -> CommandResult
```

- `get_food_report`: `people`, `people_fed`, `stock_minutes` e `foods` (`id -> {stock, produced_per_meal, eaten_per_meal, people_fed}`).
- `get_feeding_report`: `food_id`, `people_fed_now`, `people_fed_full_staff`, `people_fed_by_season` (`season_id -> pessoas`), `village_share_permille`. Vazio para quem não produz alimento.
- `get_household_report`: `residents`, `capacity`, `next_capacity`, `is_maximum`, `progress` (0 a 1), `needs` (lista de `{id, kind, is_met, current, required}`), com `kind` em `food`, `service`, `comfort`, `clothing`, `occupancy`. Inclui também `materials` (`resource_id -> {required, available}`) e `is_waiting_for_materials`.
- `get_service_report`: `capacity_now`, `capacity_full_staff`, `people_served`, `people_total`.
- `get_gathering_spots`: lista de `{id, kind, cell, resource_id, amount, maximum, minutes_to_full}`.
- `collect_spot`: comando determinístico; informa a quantidade recebida.
