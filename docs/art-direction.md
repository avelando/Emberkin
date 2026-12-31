# Direção de arte

## Estilo

Super Chibi 2D, acolhedor, com formas arredondadas e poucos detalhes. A cabeça ocupa cerca de metade da altura do personagem. Contornos são coloridos (tom mais escuro da própria peça), nunca pretos. Cada peça usa cor base, uma sombra e, no máximo, um brilho. Luz vem do alto, à esquerda.

### Personagens

- Cabeça muito grande, larga e macia, com cerca de 60% da altura total. Rosto achatado, de queixo largo e bochechas suaves.
- Olhos grandes, baixos e afastados, totalmente preenchidos pela cor da íris, sem parte branca, mais escuros sob a pálpebra e mais claros embaixo, com brilho simples.
- Boca minúscula e delicada, próxima da linha dos olhos. Nariz ausente ou quase invisível.
- Cabelo com silhueta própria: franja definida, mechas que emolduram o rosto e volume que ultrapassa os ombros nos penteados longos. Poucas linhas internas.
- Corpo pequeno e simples, em forma de sino, com pernas curtas e pés arredondados.
- Contorno fino, escuro e quente, com espessura uniforme na escala final. Cores chapadas com uma sombra discreta.
- Referências externas servem só para proporção e linguagem de formas. Nenhum personagem, roupa ou acessório existente é reproduzido.

### Edificações e terreno

- Volume evidente: paredes em dois tons de luz, telhados grossos com espessura visível, beirais com sombra, oclusão junto ao chão e sombra projetada para sudeste.
- Materiais com textura pintada: veios e pregos na madeira, telhas individuais com variação, pedras irregulares, palha, tecido e reboco gasto.
- Terreno com relevo leve: tufos, manchas, flores, margens de rio com barranco e água em camadas.
- A textura nunca compete com a silhueta. Em tamanho de celular, a edificação precisa ser reconhecida em um segundo.

## Perspectiva

Pseudo-isométrica 2:1. Bloco de 128x64. Verticais permanecem verticais. Paredes visíveis: sudoeste (iluminada) e sudeste (sombreada).

## Paleta

| Uso | Cores |
|---|---|
| Brasa | `#F2703D` `#FFB347` `#FFE3A3` |
| Madeira | `#C98B5B` `#A56A43` `#7A4A33` |
| Creme e pedra | `#FFF3DC` `#E9D5B5` `#B9AFA8` `#8D8490` |
| Folhagem | `#8CC56B` `#5FA05A` `#3F7A55` |
| Telhado | `#D9654F` `#B14A45` |
| Tecido | `#6FA8C9` `#4B7BA3` `#E8A0A8` |
| Neve e noite | `#F4F8FF` `#C9DAF0` `#3D3A5C` |
| Contorno neutro | `#5B3B3A` |

Terreno: primavera `#A8D58A`, verão `#93C76A`, outono `#D9B36A`, inverno `#E8F0FA`.

## Produção

Todos os assets são SVG próprios em `assets/`. Peças de personagem compartilham um sistema de coordenadas: origem no chão, entre os pés, com y para cima negativo. Pele e cabelo são desenhados em tons claros e tingidos por `modulate`.

Vistas desenhadas: frente e costas em três quartos, voltadas para a direita. As voltadas para a esquerda usam espelhamento.

Edificações: a origem é o canto sul do losango da base. Cada nível acrescenta elementos ao anterior sem mudar a silhueta principal.

## Volume e materiais

Os materiais são desenhados pelo gerador em coordenadas de face (parede, telhado ou piso), em `tools/art/materials.py`, com variação pseudoaleatória de semente fixa. As edificações com o novo volume ficam em `tools/art/homestead.py`; o terreno, o rio e a montanha, em `tools/art/terrain.py`.

- Parede sudoeste clara e parede sudeste visivelmente mais escura.
- Telhado em fiadas de peças individuais, com borda espessa, beiral e sombra projetada na parede.
- Base de pedra saliente, oclusão junto ao chão e sombra para sudeste em três camadas suaves.
- Sem losango de contorno duro sob a edificação: o chão é uma mancha orgânica.
- Grama, flores e pedrinhas do terreiro nunca são desenhadas sobre a edificação.

## Árvores

Três formas de copa (redonda, alta e pinheiro) com cachos de folhas em luz e sombra, tronco com casca e neve própria. A copa é cinza e recebe o tom da estação. As árvores usam escala 1,5 para poupar memória.

## Inverno

Cada edificação pode ter `level_<n>_winter.svg` ao lado de `level_<n>.svg`. O mapa carrega a versão de inverno só enquanto há neve e só das edificações colocadas.

## Rio

O mapa desenha o rio a partir de um conjunto de células de água: `MapDefinition.water_cells` por padrão, ou `VillageMap.set_water_cells(cells)`. Água que toca a borda do mapa continua para fora dele.

`RiverShape` contorna as células pelos pontos médios e suaviza a margem, de modo que um curso em diagonal vira uma curva. `RiverLayer` desenha a água, o barranco nas margens do fundo, a espuma e a franja de grama, que recebe o tom da estação. As ondulações se movem apenas por posição e opacidade, sem redesenho.

## Cais

Edificações em `VillageMap.waterfront_buildings` ganham um cais até a água do lado com mais células de água vizinhas. São dois desenhos (frente e fundo), espelhados para os outros dois lados.

## Montanha

A montanha usa a mesma forma de interface: `VillageMap.set_mountain_cells(cells)`, preenchida por `MapDefinition.mountain_cells` quando o campo existir. Essas células bloqueiam construção e passagem.

`MountainShape` monta um único campo de altura por maciço, com um ou dois picos, espigões radiais, um lado de luz e um de sombra. Cada célula é um `MountainTile` na camada ordenada das entidades. Pedras soltas e tufos ficam numa camada de chão, abaixo das edificações. A montanha só é redesenhada quando muda ou quando a neve entra ou sai.

Edificações em `VillageMap.mountain_joined_buildings` (a mina) ao lado do maciço ganham um esporão de rocha na parte de trás do terreno delas. O esporão é só visual.

## Entorno

Fora do mapa o chão continua por `VillageMap.surround_cells` células, com árvores ao fundo e arbustos à frente, mais densos quanto mais longe.

## Camadas e interiores

Cada nível tem `level_<n>_back.svg` (piso, paredes de trás, móveis) e `level_<n>_front.svg` (fachada e telhado), na mesma tela e âncora (1,25x). A frente fica quase transparente quando o prédio é selecionado ou a câmera passa de `reveal_zoom`. Portas têm 98 px de altura e paredes 116 px, pensadas para moradores em escala 0,7.

`assets/buildings/interiors.json` é gerado junto com a arte: `front_rect`, `door_point`, `work_points` e `rest_points` em coordenadas da área ocupada (x e y a partir da célula do prédio). Cada ponto de descanso indica o travesseiro, a altura (`height`) e o lado dos pés (`feet`).

Campos opcionais lidos quando existem: `art_path` no nível (caminho sem sufixo, por exemplo `res://assets/buildings/house/level_1`). Sem ele, valem as camadas de `assets/buildings/<id>/level_<n>`, se existirem, e depois o caminho da textura atual. Um prédio sem camadas, ou com área diferente da arte, continua desenhado pela textura única.

A fazenda troca a camada de trás conforme a estação (`_spring`, `_summer`, outono sem sufixo, `_winter`).

## Níveis

Cada nível muda a silhueta, não só o material, e nada usa a mesma torre. Desenhos em `tools/art/holdings.py`.

- Casa (4, 6, 8 e 10 lugares): varanda no 2, dois andares no 3, frontão cruzado com sacada no 4. Nos níveis 3 e 4 os beliches ficam encostados nas duas paredes de trás.
- Armazém: galpão fechado de portas duplas; sótão com guincho no 2; telhado anexo no 3.
- Depósito: telheiro de uma água e um pórtico com bloco suspenso, mais alto a cada nível.
- Lenhador: cabana estreita de frontão voltado para a frente; grua de toras no 2; telheiro com toras no 3.
- Serraria: telhado dente de serra com chaminés e serra lateral protegida.
- Construtor: galpão aberto; água-furtada e grua no 2; frontão com relógio e andaime no 3.
- Casa de pesca: mirante com lanterna, varais maiores e barco no 3.
- Fogueira: tripé, toldo de lona no 2, pavilhão no 3.

- Casa de ervas: cabana redonda de palha; anexo no 2; segundo telhado no 3.
- Coreto: pavilhão de oito lados, cada nível com mais telhado, grade e enfeites.
- Oficina têxtil: telhado mansardo de duas águas quebradas e varais altos de tecido tingido.
- Plantação: celeiro de palha, celeiro maior no 2 e moinho no 3.

- Ótica: fachada escalonada com óculos gigantes; observatório no 3.
- Salão: telhado em abóbada listrado com tesoura gigante.
- Ateliê: mansarda com um chapéu enorme no topo.
- Pasto: galinheiro, depois estábulos de quatro águas. Os animais são sprites separados (`assets/world/animals`), listados em `animals` no `interiors.json` e desenhados por `pasture_animal.gd`, com uma respiração leve.

Postos de trabalho ficam à frente dos telhados, e a fachada não cobre a porta.

## Cartões

`cards.py` junta fundo e frente de cada nível em `level_<n>_card.svg`, com 192 px de largura, sem variação de estação, para a interface. Entram no orçamento de memória com todos carregados. Arte antiga que o jogo não carrega mais (neve avulsa das casas e variantes de copa) fica fora da conta, e um teste garante que a cena não a referencia.

## Visão distante

Toda arte de `assets/buildings` e `assets/world` é importada com mipmaps. O contador do motor não muda com isso, pois já somava o terço. Depois de criar um SVG novo, importe, rode o gerador outra vez (`imports.py` liga os mipmaps) e importe de novo; o teste de orçamento acusa o que faltar.

Sob os ladrilhos há um polígono da cor do chão da estação (`Underlay`), e cada ladrilho de grama preenche os cantos com 2% da cor base. Sem isso, os mipmaps escurecem a borda e aparece uma grade ao afastar.

Abaixo do zoom `merge_layers_zoom` (0,35) cada camada de edificação é desenhada como uma peça só, sem as faixas de ordenação. Nessa distância o morador tem poucos pixels e a diferença não aparece.

As árvores, mudas, o toco e o arbusto vivem num atlas único (`assets/world/tree_atlas.svg`), gerado por `tree_atlas.py` a partir dos SVGs de origem. A cena e os tipos de árvore apontam para os recortes em `assets/world/atlas/`, o que permite ao motor agrupar os desenhos. Os SVGs de origem continuam sendo a fonte e não são carregados pela vila.

## Estradas

Três pisos: terra (`path.svg`), pedra (`road_stone.svg`) e asfalto (`road_asphalt.svg`), cada um com versão nevada. O formato sai da vizinhança das células, como no rio: retas, curvas, cruzamentos e blocos se ligam sozinhos, e tipos diferentes dividem o mesmo contorno, trocando de piso na divisa. A borda da terra é a franja de grama, tingida pela estação; pedra e asfalto têm meio-fio próprio. O asfalto é cinza arroxeado claro com meio-fio creme, sem faixas pintadas, para continuar acolhedor.

`VillageMap.set_roads` recebe um dicionário de célula para `&"dirt"`, `&"stone"` ou `&"asphalt"`. Os estilos ficam em `road_styles` na cena da vila. A simulação decide onde há estrada e se a célula aceita construção.

## Decorações

`flower_bed`, `bench` e `lamp` ocupam uma célula; `fountain` ocupa 2x2. Têm as mesmas camadas, inverno e cartão das edificações, com um só nível.

## Cercas e chão

Cercas da frente são dados (`fences` em `interiors.json`) montados com o painel `stage/fence`, à frente dos moradores e sem esmaecer. Os prédios não desenham grama própria: o chão segue a cor da estação.

## Etapas da obra

Lote, fundação e estrutura são montados em jogo por `StagePlan` com peças de `assets/world/stage`. A etapa de paredes é própria de cada prédio (`level_<n>_walls.svg`). Melhorias mostram o prédio atual com o andaime.

## Tipos de árvore

Seis estilos em `src/presentation/map/trees`: carvalho, pinheiro, bétula, bordo, salgueiro e palmeira, cada um com tronco, copa, neve, muda e cores por estação. O campo opcional é `tree_kind` no estado da árvore. Sem ele, a árvore recebe um tipo da mistura `mixed_tree_kinds` (palmeira junto à praia). Pinheiros e palmeiras ficam verdes no outono.

## Litoral

Mar e praia vêm dos campos opcionais `sea_cells` e `beach_cells` do mapa, ou de `set_coast_cells`. O mar bloqueia construção; a praia não. O rio entra uma célula no mar para formar a foz.

## Memória de textura

Orçamento para `assets/buildings` e `assets/world` carregados ao mesmo tempo: 96 MB, contados como o contador de memória de vídeo do motor, que acrescenta um terço aos pixels mesmo sem mipmaps. `tests/unit/test_texture_budget.gd` cobra o orçamento.

- Camadas, paredes e peças de obra são recortadas pelo conteúdo. `assets/crops.json` guarda o deslocamento e o tamanho da tela inteira, e o jogo remonta a tela com `AtlasTexture`.
- Todas as camadas são desenhadas a 1,25x.
- Lote, fundação, estrutura e andaime são montados com peças de uma célula em `assets/world/stage`, iguais para todos os tamanhos.
- Só o nível em uso é carregado, desde que os dados não referenciem a textura do nível.

Orçamento por nível (frente e fundo): 3x3 3,0 MB, 4x4 3,0 MB, 6x6 4,2 MB.
