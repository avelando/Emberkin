# Direção de arte

## Estilo

Super Chibi 2D, acolhedor, com formas arredondadas e poucos detalhes. A cabeça ocupa cerca de metade da altura do personagem. Contornos são coloridos (tom mais escuro da própria peça), nunca pretos. Cada peça usa cor base, uma sombra e, no máximo, um brilho. Luz vem do alto, à esquerda.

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
