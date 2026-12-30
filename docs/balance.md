# Balanceamento da economia

## Como medir

```
python tools/balance/simulate.py --godot <binário> [--years 4] [--seeds 1 2 3] [--strategies sensible planner] [--out <pasta fora do repositório>]
```

O simulador usa apenas os comandos da fachada `VillageSimulation`. Roda no máximo 2 processos Godot e grava `runs.csv`, `series.csv` (amostra a cada 10 min), `seasons.csv` (margem de comida e lenha por estação), `milestones.csv`, `summary.txt` e um JSON por execução. A rodada padrão (9 estratégias, 3 sementes, 4 anos) leva cerca de 80 s.

A economia não tem aleatoriedade. A semente muda nomes, aparência e o atraso de reação do jogador simulado (0 ou 1 minuto a mais por decisão).

| Estratégia | Comportamento |
|---|---|
| `passive` | Nenhum comando |
| `careless` | A cada 5 min, só plantação e agricultores; ignora o inverno |
| `sensible` | A cada 2 min, responde a `get_needs()`; receitas sempre no automático |
| `planner` | Dimensiona profissões pela demanda, estoca antes do inverno, escolhe receitas |
| `offline` | Sessões de 6 min separadas por 8 h; horizonte 6 vezes maior |
| `exploiter` | Como `sensible`, mais ciclos de cancelar, demolir, trocar receita e desligar |
| `only_food`, `only_timber`, `only_firewood` | Todos numa única profissão |

Para a recuperação, o simulador guarda o pior estado de cada execução e o entrega à estratégia `sensible`. Recuperado significa 10 minutos seguidos sem fome, frio até 100 permille e uma comida estocada por habitante.

## Metas

| Meta | Limite verificado em `tests/integration/test_balance.gd` |
|---|---|
| Ninguém fica preso | Pior estado recuperável em até 1 ano de jogo (120 min) |
| Jogo passivo estagna sem desmoronar | População 15, conforto nunca abaixo de 600 |
| Primeiro inverno do descuidado é duro e reversível | Frio 500 ou mais, conforto mínimo entre 600 e 850 |
| Preparar o outono compensa | Conforto médio do inverno 100 pontos acima do descuidado |
| Começo rápido | Plantação e cabana em 5 min, casa em 10 min, sem intervalo de 8 min sem novidade na primeira hora |
| Níveis | Todos os níveis 2 no primeiro ano, nenhum nível 3 antes do segundo |
| Roupas | Com uma oficina têxtil, metade vestida no 1º inverno e todos no 2º |
| Sem exploração | Ciclos de comandos não aumentam o patrimônio |
| Espaço | O mapa comporta as construções para 120 habitantes |

## Valores alterados

| Valor | Antes | Depois | Motivo |
|---|---|---|---|
| `gather_supplies` comida | 3 | 6 | Sem ordens, a fogueira não alimentava os 15 iniciais: fome permanente em 24 min |
| `gather_supplies` lenha | 1 | 2 | Cobre a primavera; o inverno continua frio e a vila volta ao normal depois |
| `food_per_ten_villagers` | 5 | 4 | A fogueira passa a sustentar exatamente a vila inicial fora do inverno |
| `grow_grain` comida | 15 | 20 | Com a fogueira mais forte, o agricultor precisa render claramente mais que a coleta |
| `arrival_interval_seconds` | 180 | 240 | Com comida folgada, o limite de 120 chegaria cedo demais |
| Casa nível 2, tecido | 4 | 0 | No automático o tecido vira roupa antes de acumular; o nível 2 só saía no 2º ano |
| Oficina têxtil nível 2, tecido | 5 | 0 | Mesmo motivo |
| Fogueira nível 3, tecido | 5 | 25 | Espalha o nível 3 pelos anos 2 e 3 e dá uso à oficina depois de todos vestidos |
| Armazém nível 3, tecido | 10 | 30 | Idem |
| Plantação nível 3, tecido | 6 | 30 | Idem |
| Cabana nível 3, tecido | 6 | 30 | Idem |
| Casa nível 3, tecido | 10 | 40 | Idem |
| Oficina de obras nível 3, tecido | 8 | 30 | Idem |
| Oficina têxtil nível 3, tecido | 12 | 30 | Idem |

Mantidos: estações de 1800 s, limite offline de 28800 s, população máxima 120, custos em madeira, capacidades, acampamento 15.

## Estações e limite offline

Os dois foram mantidos.

- Com estações de 30 min, o primeiro inverno chega aos 90 min, depois de o jogador ter plantação, cabana, casas e oficina têxtil. Estações mais longas adiariam a principal fonte de tensão para além da primeira sessão.
- 8 h equivalem a exatamente 4 anos de jogo. Nas medições, a vila deixada sozinha não desmorona: os estoques param no limite. A estratégia `offline`, com poucos agricultores, tem falta de comida em alguns invernos, e seu pior estado se recupera em 23 min. Encurtar o limite puniria quem dorme; alongar não traria ganho, porque os armazéns já estariam cheios.
- Efeito colateral: quem volta sempre após 8 h cravadas reencontra quase a mesma época do ano.

## Resultados

Três sementes, 4 anos (`offline`: 24 anos). Intervalos mostram a variação entre sementes. "Antes" usa os dados anteriores com o mesmo simulador.

| Estratégia | População antes | População depois | Conforto médio antes | Conforto médio depois | Recuperação antes (min) | Recuperação depois (min) |
|---|---|---|---|---|---|---|
| passive | 15 | 15 | 516 | 931 | 44-48 | 20 |
| careless | 15 | 15 | 849 | 933 | 38 | 29 |
| sensible | 101-118 | 99-103 | 987-989 | 994-998 | 22-47 | 21-34 |
| planner | 120 | 119-120 | 994-999 | 999-1000 | 22-43 | 10 |
| offline | 41-49 | 41-43 | 969-976 | 981-989 | 21-22 | 23 |
| exploiter | 25-49 | 25-37 | 918-941 | 997-1000 | 24-25 | 10-14 |
| only_food | 15 | 15 | 814 | 818 | 20-53 | 47 |
| only_timber | 15 | 15 | 495 | 514 | 81 | 75-76 |
| only_firewood | 15 | 15 | 585 | 532-538 | não recupera em 2 anos | 77-79 |

Momento em que cada marco é atingido (mediana, minutos de jogo):

| Marco | sensible antes | sensible depois | planner antes | planner depois |
|---|---|---|---|---|
| Plantação / cabana / casa | 1 / 2 / 3 | 1 / 2 / 3 | 1 / 2 / 3 | 1 / 2 / 3 |
| Plantação 2 | 9 | 9 | 25 | 22 |
| Cabana 2 | 21 | 24 | 30 | 30 |
| Casa 2 | 229 | 29 | 45 | 23 |
| Armazém 2 | 38 | 46 | 66 | 60 |
| Oficina têxtil 2 | 227 | 48 | 127 | 66 |
| Oficina de obras 2 | 52 | 55 | 70 | 68 |
| Fogueira 2 | 32 | 26 | 36 | 34 |
| Fogueira 3 | 272 | 129 | 136 | 107 |
| Armazém 3 | 406 | 157 | 212 | 138 |
| Plantação 3 | 290 | 181 | 134 | 154 |
| Cabana 3 | 321 | 200 | 141 | 170 |
| Oficina têxtil 3 | 432 | 229 | 230 | 240 |
| Oficina de obras 3 | 374 | 263 | 207 | 251 |
| Casa 3 | 350 | 329 | 155 | 303 |

Em 8 anos, `planner` chega a 120 habitantes entre os minutos 460 e 510 (4º e 5º anos) e `sensible` entre 560 e 630 (5º e 6º anos).

Margens com os valores atuais (8 anos, três sementes):

| Estação | sensible: comida mínima média / fome máxima | sensible: lenha mínima média | planner: comida mínima média / fome máxima | planner: lenha mínima média |
|---|---|---|---|---|
| Primavera | 15 / 628 | 82 | 91 / 0 | 478 |
| Verão | 474 / 0 | 425 | 370 / 0 | 486 |
| Outono | 325 / 0 | 405 | 439 / 0 | 502 |
| Inverno | 0 / 588 | 37 | 110 / 0 | 501 |

Outros números de `runs.csv` (4 anos):

- Primeiro inverno de `careless`: frio 1000, conforto mínimo 700, sem fome.
- `passive`: conforto mínimo 660; frio em todo inverno e recuperação na primavera.
- Roupas: `sensible` e `planner` entram no primeiro inverno com todos vestidos, com uma única oficina.
- Maior intervalo sem novidade na primeira hora (`sensible`, `planner`): 4 min.
- Ganho por ciclos de comandos: 0 em todas as execuções.

## Limites conhecidos

- Ociosidade alta: 50% a 60% dos habitantes sem posto numa vila grande. A produção por trabalhador cobre a demanda com folga e não há outro destino para o excedente.
- Para quem acompanha e planeja, o inverno quase não pesa. A pressão aparece para o descuidado e, em vilas grandes, para quem só reage.
- `sensible` passa fome no fim do inverno a partir de uns 100 habitantes. É recuperável, mas o único aviso que o jogo dá é a necessidade de comida.
- Lenha e fibra costumam ficar no teto do armazém para o planejador.
- O jogador `offline` simulado dá poucas ordens por sessão. Um jogador real que construa várias coisas por visita avança bem mais rápido.
- A recuperação depende de o jogador voltar as receitas ao automático se tiver travado uma que consome o que falta (`split_firewood` sem madeira).
- As estratégias são heurísticas. Elas dão limites plausíveis, não o jogo ótimo.
