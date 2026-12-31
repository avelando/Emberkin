# Arquitetura do Emberkin

Lares, alimentos, serviços e materiais têm regras próprias em [households.md](households.md). Ilha, escala, obras, transporte, estradas, aparência e bem-estar estão em [island-life.md](island-life.md).

## Camadas

| Camada | Diretório | Responsabilidade | Pode depender de |
|---|---|---|---|
| Definições | `src/definitions`, `data/` | Conteúdo e balanceamento em `Resource` (`.tres`) | nada |
| Simulação | `src/simulation` | Regras da vila, sem nós de cena | Definições |
| Persistência | `src/persistence` | Codec, arquivos, migrações, tempo offline | Simulação |
| Aplicação | `src/application` | Autoload `GameSession`, que liga tempo real, simulação e salvamento | Persistência |
| Apresentação | `src/presentation` | Mapa, câmera, personagens, interface | Aplicação |

A apresentação lê o estado e envia comandos. Ela nunca altera o estado diretamente. Um defeito de animação ou navegação não afeta a economia.

## Tempo e determinismo

- O tempo da simulação é um inteiro em milissegundos.
- `VillageSimulation.advance(delta_ms)` calcula o próximo evento, avança todos os acumuladores até ele, resolve o evento e repete. O progresso offline usa a mesma função.
- Eventos: fim de ciclo de produção, fim de etapa de construção, maturação de árvore, consumo periódico, chegada de habitante, aviso e troca de estação.
- Trabalho é inteiro: `taxa = trabalhadores x permille efetivo` por ms; `necessário = segundos x 1000 x 1000`. Tempo restante = `ceil((necessário - feito) / taxa)`. O excedente do ciclo é descartado.
- O permille efetivo combina nível, estação e conforto com divisão inteira, em ordem fixa.
- Eventos no mesmo milissegundo são resolvidos em ordem fixa: estação, consumo, árvores, construção, produção, evolução das casas, chegada. Dentro de cada grupo, por ID.
- Consequência testável: `advance(a + b)` produz o mesmo estado que `advance(a)` seguido de `advance(b)`.

## Fachada `VillageSimulation`

`extends RefCounted`. Sinal `event_raised(event: SimulationEvent)`. Propriedades `catalog: GameCatalog` e `state: VillageState`.

```
static func create_new(catalog: GameCatalog, random_seed: int) -> VillageSimulation
static func restore(catalog: GameCatalog, state: VillageState) -> VillageSimulation
func advance(delta_ms: int) -> void

func set_profession_count(profession_id: StringName, count: int) -> CommandResult
func place_building(definition_id: StringName, cell: Vector2i) -> CommandResult
func upgrade_building(building_id: int) -> CommandResult
func cancel_construction(building_id: int) -> CommandResult
func demolish_building(building_id: int) -> CommandResult
func set_building_enabled(building_id: int, enabled: bool) -> CommandResult
func select_recipe(building_id: int, recipe_id: StringName) -> CommandResult
func set_protected_stock(resource_id: StringName, amount: int) -> CommandResult
func collect_spot(spot_id: int) -> CommandResult
func equip_style(villager_id: int, slot: StringName, value: int) -> CommandResult

func check_placement(definition_id: StringName, cell: Vector2i) -> CommandResult
func check_upgrade(building_id: int) -> CommandResult
func get_amount(resource_id: StringName) -> int
func get_available(resource_id: StringName) -> int
func get_capacity(resource_id: StringName) -> int
func get_population_summary() -> Dictionary
func get_construction_progress(building_id: int) -> float
func get_production_progress(building_id: int) -> float
func get_workers(building_id: int) -> Array[VillagerState]
func get_worker_slots(building_id: int) -> int
func get_season() -> SeasonDefinition
func get_next_season() -> SeasonDefinition
func get_season_remaining_ms() -> int
func get_comfort_permille() -> int
func get_needs() -> Array[Dictionary]
func get_food_report() -> Dictionary
func get_feeding_report(building_id: int) -> Dictionary
func get_household_report(building_id: int) -> Dictionary
func get_service_report(service_id: StringName) -> Dictionary
func get_gathering_spots() -> Array[Dictionary]
func get_storage_report(building_id: int) -> Dictionary
func get_village_overview() -> Dictionary
func get_build_preview(definition_id: StringName) -> Dictionary
func get_cargo_in_transit() -> Array[Dictionary]
func get_reach_preview(definition_id: StringName, cell: Vector2i) -> Dictionary
func get_style_options(villager_id: int) -> Dictionary
func get_requests() -> Array[Dictionary]
func get_water_cells() -> Array[Vector2i]
func get_mountain_cells() -> Array[Vector2i]
func find_invariant_violations() -> PackedStringArray
```

Cada recurso declara em `storage_id` a construção que o guarda. O saldo é único; os limites de todos os armazéns e depósitos se somam, e o último de cada não pode ser demolido.

`get_storage_report` devolve `storage_id`, `level` e `resources` (`id -> {amount, reserved, capacity, own_capacity, incoming}`); vazio se a construção não guarda nada. `get_village_overview` devolve `population`, `housing_capacity`, `professions`, `households_by_level`, `comfort`, `people_fed`, `stock_minutes`, `foods` e `needs`. `get_build_preview` devolve `people_fed_full_staff`; vazio se a construção não produz comida.

As consultas abaixo já existem e devolvem vazio até a mecânica chegar:

- `get_style_options`: `{villager_id, slots}`, com `slots` de `slot -> {equipped, owned}`
- `get_requests`: `{id, villager_id, kind, target_id, created_ms, reward, happiness, is_fulfilled}`

`equip_style` devolve `NOT_ALLOWED` até os estilos existirem. Felicidade e saúde só entram na fachada junto com o bem-estar.

## Ilha

`data/map.tres` é gerado por `python tools/map/generate_island.py`, com semente fixa; não se edita à mão. A ilha tem 64x64 células: `sea_cells`, `water_cells` (rio e lagoa), `mountain_cells`, `beach_cells` e `tree_cells` com `tree_kinds` (`oak`, `pine`, `birch`, `maple`, `willow`, `palm`). Mar, água e montanha bloqueiam construção e passagem; a praia não. O mar conta como água para `required_terrain`. Cada árvore do estado guarda `tree_kind`.

Os níveis de construção têm `art_path`, `door_point`, `work_points` e `rest_points` (`{point, height, feet}`), em coordenadas da área ocupada. `python tools/map/copy_interiors.py` os copia de `assets/buildings/interiors.json` para `data/buildings` e recusa área diferente da arte.

A migração 2 para 3 soma `legacy_offset` às posições antigas, move para o lugar válido mais próximo o que deixou de caber, troca as árvores pelas da ilha mantendo as reservas e mantém o conteúdo dos pontos de coleta.

## Transporte e estradas

Ao terminar um ciclo, cada produto vira uma carga (`CargoState`) e só entra no estoque em `arrival_ms`, um inteiro arredondado para `haul_rounding_milliseconds`. O espaço fica reservado desde o começo do ciclo. O destino é a construção de armazenamento mais próxima pelo caminho; sem nenhuma, a fogueira, e em último caso a distância em linha. `RouteSystem` refaz custos e alcances só quando construções ou estradas mudam. Uma entrega que não muda nada é aplicada sem recalcular o passo; a vila é reavaliada quando ela traz um insumo esperado, agasalhos, material para uma casa pronta ou muda a chegada de habitantes.

Estradas ficam em `data/roads` e no estado como `RoadState`. `place_road` é tudo ou nada; o custo é cobrado por lote de `cells_per_cost` e a sobra fica em `road_credit`. `remove_road` não devolve material. Não se constrói sobre estrada.

Serviços atendem, por ordem de ID e com a capacidade somada, os lares ao alcance (`service_reach_cells`) de alguma construção com pessoal.

- `get_cargo_in_transit`: `{id, from_building_id, to_building_id, resource_id, amount, departure_ms, arrival_ms}`
- `get_reach_preview`: `{cells, household_ids, people}`
- `get_roads`: `{cell, road_id}`
- `get_road_types`: `{id, name_key, speed_permille, cost, cells_per_cost, paid_cells, required_building_levels, is_unlocked}`
- `check_road(cell, road_id)`, `place_road(cells, road_id)` (`details.placed`), `remove_road(cells)` (`details.removed`)
- Evento `CARGO_DELIVERED`: `{cargo_id, building_id, resource_id, amount}`. `RESOURCE_PRODUCED` continua saindo quando o ciclo termina, com `cargo_ids`. A simulação não escolhe quem carrega: a apresentação usa um trabalhador de `from_building_id` e, ao abrir uma partida, lê `get_cargo_in_transit`.

A versão 4 das partidas acrescenta cargas e estradas; a migração 3 para 4 começa com as duas vazias.

`get_population_summary` devolve: `total`, `unassigned`, `active`, `idle`, `total_slots`, `occupied_slots`, `housing_capacity`, `housed`, `camping`, `without_winter_clothes` e `professions` (`id -> {assigned, active, idle, slots}`). `idle` conta apenas quem tem profissão e está sem posto.

`get_needs` devolve itens `{id, severity, details}`, com `severity` de 0 (informativo) a 2 (crítico).

Falhas por recursos trazem `details.missing` (`id -> quantidade`). Requisitos trazem `details.required` (`building_id -> nível`).

## Regras

**Recursos.** `ResourceLedger` é o único que altera `amounts` e `reserved`. Disponível = saldo - reservado. O consumo informa a finalidade: sobrevivência usa todo o disponível; produção e construção respeitam `protected_stock`. Entradas acima da capacidade são descartadas.

**Trabalho.** Profissão e posto são independentes. Quem tem a mesma profissão se divide por igual entre as construções em funcionamento que a usam, dentro das vagas de cada uma, movendo o mínimo de pessoas; empates vão para quem já tem mais gente e depois para o menor ID. Construções que a estação impede de produzir só recebem quem não cabe nas outras. Armazém lotado e falta de insumo não movem ninguém. Pausa do jogador sempre vale. Trocar de posto não altera o progresso do ciclo nem os insumos já consumidos. Construtores seguem a ordem das obras. Reduzir uma profissão libera primeiro os ociosos. A fogueira tem postos sem profissão: habitantes sem profissão fazem coleta básica.

**Construção.** A confirmação valida mapa, sobreposição, terreno vizinho exigido, água, montanha, pontos de coleta, acampamento, árvores, limite e recursos, e reserva o custo. Obras são ordenadas por `sequence`; as primeiras N ficam ativas (N = base + bônus da oficina de construção). Construtores ocupam `builder_slots` das obras ativas. Sem construtores, a obra espera. O custo é consumido em `construction_stages` parcelas, no início de cada etapa. Cancelar devolve todo o reservado e uma fração do consumido. Cancelar uma melhoria mantém o nível atual. Durante a melhoria, a edificação continua funcionando.

**Produção.** Insumos são consumidos no início do ciclo. Com `selected_recipe_id` vazio, o modo automático escolhe, a cada ciclo, a receita viável cuja saída tem a menor razão saldo/capacidade, dividida por `automatic_priority` do recurso (comida tem prioridade maior). O ciclo não começa se todas as saídas estiverem lotadas. Sem trabalhadores, o progresso para, mas não se perde. `fell_timber` reserva uma árvore madura, que volta a crescer após o corte.

**População.** Casas são preenchidas por ID; quem não tem casa usa o acampamento até `camp_capacity`. Uma chegada exige vaga em casa ou acampamento, comida mínima por habitante e conforto mínimo. O contador zera quando alguma condição falha.

**Necessidades.** A cada intervalo, consome alimentos e, conforme a estação, lenha. Falta aumenta fome ou frio de modo proporcional; atendimento reduz. No inverno, habitantes sem roupa elevam o frio na proporção deles. Fome e frio reduzem a produtividade até um piso. Ninguém morre. Roupas prontas são vestidas automaticamente e parte delas se desgasta no fim do inverno.

**Demolição.** Exige que não haja obra em andamento, devolve parte do custo acumulado e libera trabalhadores e moradores, sem tirar a profissão de ninguém. É recusada se os moradores não couberem em outro lugar.

## IDs

- Alimentos: `grain`, `fish`, `fruit`
- Materiais: `wood`, `plank`, `stone`, `iron`
- Demais recursos: `firewood`, `fiber`, `cloth`, `winter_clothes`
- Profissões: `farmer`, `lumberjack`, `builder`, `tailor`, `fisher`, `healer`, `entertainer`, `carpenter`, `miner`; vazio = sem profissão
- Edificações: `campfire`, `warehouse`, `stockyard`, `house`, `farm`, `orchard`, `fishing_house`, `lumber_hut`, `sawmill`, `mine`, `builder_workshop`, `textile_workshop`, `healer_hut`, `bandstand`
- Receitas: `gather_supplies`, `grow_grain`, `grow_flax`, `grow_fruit`, `catch_fish`, `fell_timber`, `split_firewood`, `saw_planks`, `quarry_stone`, `mine_iron`, `weave_cloth`, `sew_winter_clothes`
- Serviços: `fun`, `health`
- Pontos de coleta: `branches`, `loose_stone`, `ore_vein`
- Estações: `spring`, `summer`, `autumn`, `winter`
- Áreas ocupadas: fogueira, casa, casa de pesca e casa de ervas 3x3; armazém, depósito, cabana, serraria, mina, oficinas e coreto 4x4; plantação e pomar 6x6

## Mapa

Células inteiras, com `x` para sudeste e `y` para sudoeste. Bloco de 128x64. Tela = `((x - y) * 64, (x + y) * 32)`, que corresponde ao canto norte da célula. Personagens usam o centro (`GridProjection.cell_centre`).

## Habitantes no mapa

`VillagerDirector` só apresenta: lê a simulação e nunca a altera. `VillagerBrain` escolhe a tarefa, `VillagerPlaces` reserva células e postos, `VillageNavigation` calcula caminhos do lado de fora.

`VillagerVisits` leva o habitante para dentro de uma construção. Os pontos vêm de `BuildingLevelDefinition` (`work_points`, `rest_points`, `door_point`), copiados de `assets/buildings/interiors.json` por `tools/map/copy_interiors.py`. A entrada é o vão da cerca, quando há cerca; a porta, quando o ponto fica atrás das paredes; ou a borda da frente mais próxima. Cada posto e cada cama aceita uma pessoa. Sem posto livre ou sem célula livre na frente, o habitante trabalha ao lado, como antes. O trecho interno é guiado e ignora a grade; ao sair, o habitante volta pela mesma entrada.

Cargas vão para a construção indicada em `storage_id` do recurso. Recém-chegados entram por uma célula de praia livre.

## Persistência

`VillageStateCodec` converte `VillageState` em dicionário compatível com JSON e valida ao ler. O arquivo contém `schema_version`, `saved_at_unix`, `last_trusted_unix`, `header_checksum`, `checksum` e `village`, este como texto JSON para que o checksum cubra o conteúdo exato. `last_trusted_unix` guarda o maior horário já visto: só o tempo além dele gera progresso offline, o que impede recompensas repetidas ao mexer no relógio. A gravação usa arquivo temporário, validação e renomeação, com duas cópias rotativas. Migrações são funções de versão N para N+1. A leitura é estrita: um campo novo no estado exige nova versão de esquema e migração depois do primeiro lançamento. Arquivos inválidos recebem o sufixo `.corrupt` e nunca são apagados; nesse caso a aplicação deve avisar o jogador antes de iniciar uma nova vila.

## Regras de código

- Inglês em todo o código. Sem comentários nem docstrings.
- Tipagem estática. Valores de balanceamento ficam em `data/`.
- Textos visíveis usam chaves de `localization/strings.csv` (`en`, `pt_BR`).
- Testes em `tests/unit` e `tests/integration`, estendendo `TestCase`.
