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

## Rio

O mapa desenha o rio a partir de um conjunto de células de água: `MapDefinition.water_cells` por padrão, ou `VillageMap.set_water_cells(cells)`. A borda do mapa conta como água.

`RiverShape` escolhe as peças pela máscara de vizinhos: margens retas, cantos externos arredondados e cantos internos. As margens norte e oeste mostram o barranco; as margens sul e leste mostram só a borda de grama. A terra mantém a própria cor e a grama recebe o tom da estação. As ondulações se movem apenas por posição e opacidade, sem redesenho.

## Montanha

A montanha usa a mesma forma de interface: `VillageMap.set_mountain_cells(cells)`, preenchida por `MapDefinition.mountain_cells` quando o campo existir. Essas células bloqueiam construção e passagem.

`MountainShape` monta um campo de altura com meia célula de resolução: a borda encosta no chão e a altura cresce para dentro. Cada célula é um `MountainTile` na camada ordenada das entidades, com facetas de luz, textura de rocha, rochedos pintados, pedras soltas na base e neve no inverno. Regiões com menos de duas células de largura ficam baixas.
