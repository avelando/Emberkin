# Lares, alimentos e serviços

Mecânica de evolução automática das casas. Complementa `docs/architecture.md` e prevalece sobre ele quando houver diferença.

## Visão geral

Cada casa é um lar. Quando todas as necessidades de seus moradores são atendidas por tempo suficiente, a casa evolui sozinha, sem ordem do jogador, custo ou construtores. Casas maiores abrem vagas, vagas atraem habitantes, e lares evoluídos pedem alimentos mais variados e novos serviços.

| Nível | Moradores | Necessidades para chegar ao nível |
|---|---|---|
| 1 | 4 | Construção pelo jogador |
| 2 | 6 | Cereal e peixe; diversão; conforto mínimo |
| 3 | 8 | Cereal, peixe e fruta; diversão; saúde; conforto alto e todos com agasalho |

Tudo é definido em dados. Um nível novo é apenas mais uma entrada.

## Regras de evolução

- Só casas lotadas evoluem.
- O progresso avança enquanto todas as necessidades estão atendidas e pausa quando alguma falta. Ele não regride.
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

## IDs novos

- Edificações: `orchard` 3x3, `fishing_house` 2x2, `healer_hut` 2x2, `bandstand` 3x3
- Profissões: `fisher`, `healer`, `entertainer`
- Receitas: `grow_fruit`, `catch_fish`
- Código de recusa: `NEEDS_WATER`
- Características sorteadas (`appearance`): `body`, `skin`, `hair`, `hair_color`, `eyes`, `eye_color`, `mouth`, `accessory`, `clothes`. Em `accessory`, 0 significa nenhum.

## Consultas da fachada

```
func get_food_report() -> Dictionary
func get_feeding_report(building_id: int) -> Dictionary
func get_household_report(building_id: int) -> Dictionary
func get_service_report(service_id: StringName) -> Dictionary
```

- `get_food_report`: `people`, `people_fed`, `stock_minutes` e `foods` (`id -> {stock, produced_per_meal, eaten_per_meal, people_fed}`).
- `get_feeding_report`: `food_id`, `people_fed_now`, `people_fed_full_staff`, `people_fed_by_season` (`season_id -> pessoas`), `village_share_permille`. Vazio para quem não produz alimento.
- `get_household_report`: `residents`, `capacity`, `next_capacity`, `is_maximum`, `progress` (0 a 1), `needs` (lista de `{id, kind, is_met, current, required}`), com `kind` em `food`, `service`, `comfort`, `clothing`, `occupancy`.
- `get_service_report`: `capacity_now`, `capacity_full_staff`, `people_served`, `people_total`.
