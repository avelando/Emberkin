# Ilha, construções vivas e bem-estar

Complementa [households.md](households.md) e prevalece sobre ele quando houver diferença. Os números são pontos de partida e ficam em dados.

## Armazenamento

| Local | Guarda |
|---|---|
| Armazém (`warehouse`) | Alimentos, fibra, tecido, pele e roupas |
| Depósito (`stockyard`) | Madeira, lenha, tábua, pedra e ferro |

- Cada recurso declara seu local em `storage_id`. Podem existir vários armazéns e depósitos; os limites se somam.
- A tela principal mostra a soma dos alimentos. O painel do armazém mostra cada alimento separadamente, e o do depósito, cada material.

## Ilha

- O mapa vira uma ilha de 64x64 células, cercada por mar, com praias, rio, montanha, bosques e clareiras. O afastamento máximo da câmera mostra a ilha inteira.
- Os arredores do acampamento têm espaço livre para o primeiro ano sem precisar derrubar árvores.
- Tipos de árvore (`tree_kind`): `oak`, `pine`, `birch`, `maple`, `willow` perto da água e `palm` na praia. Todos dão madeira; a diferença é visual e de distribuição.

## Escala

Os habitantes precisam caber dentro das construções: a porta é mais alta que um habitante com chapéu, e o interior comporta todas as vagas.

| Tamanho | Construções |
|---|---|
| 3x3 | Fogueira, casa, casa de pesca, casa de ervas, ótica, salão de beleza, ateliê |
| 4x4 | Armazém, depósito, cabana do lenhador, serraria, mina, oficina de obras, oficina têxtil, coreto |
| 6x6 | Plantação, pomar, pasto |

- Cada construção tem duas camadas: `back` (chão, paredes de trás e móveis) e `front` (fachada e telhado). A frente fica translúcida quando a construção é selecionada ou a câmera se aproxima, e os habitantes aparecem trabalhando dentro.
- Oficinas têm frente aberta sempre que combinar. Plantação, pomar e pasto são áreas abertas, com trabalho visível entre os canteiros, árvores e animais.
- Cada nível define em dados `work_points`, `door_point` e `rest_points`, em coordenadas da área ocupada.

## Etapas da obra

O progresso da obra escolhe a etapa visível: `lot` (terreno limpo e estacas), `foundation` (alicerce), `frame` (estrutura), `walls` (paredes sem telhado) e a construção pronta. Terreno, alicerce e estrutura são compartilhados por tamanho; paredes são próprias de cada construção. Melhorias mostram andaimes sobre a construção atual.

## Transporte e estradas

- Ao terminar um ciclo, o produto vira uma carga e só entra no estoque quando chega ao local de armazenamento mais próximo que o aceita. Um trabalhador é visto levando a carga.
- O tempo de transporte vem do custo do caminho mais curto, em inteiros, recalculado apenas quando construções, estradas ou árvores mudam. Vale também com o jogo fechado.
- O espaço no estoque é reservado quando o ciclo começa, para nenhuma carga ficar sem destino.
- O jogador constrói estradas arrastando o dedo. A obra é imediata e pode ser removida.

| Estrada | Velocidade | Custo por célula | Requisito |
|---|---|---|---|
| Grama | 100% | | |
| Terra (`dirt`) | 125% | gratuita | |
| Pedra (`stone`) | 160% | 1 pedra | Oficina de obras 1 |
| Asfalto (`asphalt`) | 200% | 2 pedras e 1 ferro a cada 4 células | Oficina de obras 3 |

- Serviços têm alcance medido em custo de caminho. Estradas melhores ampliam o alcance. A cobertura por ordem de ID vale só entre lares alcançáveis.
- O painel e o modo de construção mostram o alcance no mapa.

## Pasto

- `pasture`, profissão `herder`, receitas `raise_poultry` (carne) no nível 1, `raise_sheep` (carne e fibra) no 2 e `raise_cattle` (carne e pele) no 3. Produz o ano inteiro, menos no inverno.
- Recursos novos: `meat` (alimento) e `hide`. A pele permite `sew_hide_coats`, com agasalhos que duram mais invernos.
- Os animais aparecem vivos e tranquilos. Não há cena de abate.

## Aparência conquistada

- Todo habitante novo começa com o básico: três roupas simples, cabelo em cor natural e nenhum acessório.
- Chapéu de profissão aparece quando o local de trabalho chega ao nível 2.

| Construção | Profissão | Serviço | Libera |
|---|---|---|---|
| Ótica (`optician`) | Oculista (`optometrist`) | `vision`, parte da saúde | Óculos |
| Salão (`beauty_salon`) | Cabeleireiro (`hairdresser`) | `grooming`, parte da felicidade | Cores e penteados, presilhas e laços |
| Ateliê (`boutique`) | Estilista (`stylist`) | `fashion`, parte da felicidade | Roupas, chapéus, lenços e colares |

- Quem fica atendido por tempo suficiente ganha um item sorteado com o gerador da partida, guardado para sempre em `owned_styles`. Níveis maiores liberam itens mais raros.
- O jogador pode escolher, na ficha do habitante, qual item conquistado ele usa.

## Bem-estar e evolução

- Felicidade (`happiness`, 0 a 1000) reúne variedade de alimentos, diversão, beleza e felicidade de estilo. Saúde reúne cuidado e visão. Conforto continua com fome, frio e moradia. Nenhum deles causa doença ou morte.
- Felicidade alta acelera o trabalho em até 15%; baixa nunca reduz abaixo do normal.
- A casa ganha o nível 4: 10 moradores, com carne, salão e ótica, felicidade alta, tábua, pedra e ferro.
- Decorações (`flower_bed`, `bench`, `lamp`, `fountain`) dão beleza aos lares próximos.
- Pedidos: até três habitantes por vez pedem algo simples, como um banco perto de casa ou peixe na refeição. Atender dá felicidade e materiais. Ignorar não tem punição.

## Interface

- Ícone primeiro, texto só quando necessário. Todo ícone responde ao toque com nome e explicação curta. Nada depende apenas de cor.
- Tela principal: comida somada, madeira, tábua, pedra, habitantes, felicidade e estação. Botões com ícone: construir, estradas, habitantes, vila e ajustes.
- A fogueira abre o resumo da vila: população, profissões, casas, felicidade, saúde, necessidades e alimentos.
- Menu de construção em cartões com a imagem real, os ícones do custo com o que há e o que falta, tamanho e função. Categorias com ícone: moradia, alimento, materiais, armazenamento, serviços, beleza e estradas.

## Partidas salvas

O formato anterior a este documento é a versão 2. Esta mudança cria a versão 3, com migração a partir das versões 1 e 2: posições antigas são levadas para a ilha com um deslocamento fixo, construções que não couberem mudam para o lugar válido mais próximo e a aparência dos habitantes é mantida como conquistada.
