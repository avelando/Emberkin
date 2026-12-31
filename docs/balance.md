# Balanceamento da economia

## Como medir

```
python tools/balance/simulate.py --godot <binário> [--years 4] [--seeds 1 2 3] [--strategies sensible planner] [--out <pasta fora do repositório>]
```

O simulador usa apenas os comandos da fachada `VillageSimulation`. Roda no máximo 2 processos Godot e grava `runs.csv`, `series.csv` (amostra a cada 10 min), `seasons.csv`, `milestones.csv`, `summary.txt` e um JSON por execução. A rodada padrão (11 estratégias, 3 sementes, 4 anos; `offline` joga 24 anos) levou 182 s, com as execuções divididas em dois processos paralelos.

A economia não tem aleatoriedade. A semente muda nomes, aparência e o atraso de reação do jogador simulado.

| Estratégia | Comportamento |
|---|---|
| `passive` | Nenhum comando |
| `careless` | A cada 5 min, só plantação e agricultores |
| `sensible` | A cada 2 min, responde às necessidades; toca nos pontos de coleta; monta a cadeia de materiais; revê as melhorias a cada 6 min |
| `planner` | Como `sensible`, mas dimensiona profissões pela demanda e estoca antes do inverno |
| `offline` | Sessões de 6 min separadas por 8 h |
| `exploiter` | Como `sensible`, mais ciclos de cancelar, demolir, trocar receita e desligar |
| `only_food`, `only_timber`, `only_firewood`, `only_fish` | Todos numa única profissão |
| `spendthrift` | Gasta tudo em coreto, casa de ervas, casas e melhorias sem produzir madeira |

Para a recuperação, o pior estado de cada execução é entregue à estratégia `sensible`. Recuperado significa 10 minutos seguidos sem fome, frio até 100 permille e uma comida estocada por habitante.

## Metas

| Meta | Onde é verificada |
|---|---|
| Nenhuma abertura trava a vila: recuperação em até 1 ano (120 min) | `test_balance.gd` |
| Só a coleta manual basta para voltar a construir | `test_materials.gd` |
| O estoque inicial paga plantação, cabana e duas casas | `test_materials.gd` |
| Jogo passivo estagna sem desmoronar (população 15, conforto de 600 ou mais) | `test_balance.gd` |
| Primeiro inverno do descuidado é duro e reversível | `test_balance.gd` |
| Todos os níveis 2 no primeiro ano e nenhum nível 3 antes do segundo | `test_balance.gd` |
| Coleta claramente mais fraca que uma construção do mesmo material | `test_materials.gd` |
| Todo custo cabe na capacidade alcançável antes dele, e nada depende de si mesmo | `test_materials.gd` (`ProgressionValidator`) |
| Ciclos de comandos não aumentam o patrimônio | `test_balance.gd` |

## Valores principais

| Valor | Ajuste |
|---|---|
| Refeição | A cada 120 s, 1 unidade por habitante, dividida entre os alimentos em estoque |
| `gather_supplies` | 9 cereais, 2 madeiras, 2 lenhas a cada 240 s |
| Casa nível 2 | 360 s de necessidades atendidas; 20 tábuas e 10 pedras |
| Casa nível 3 | 7200 s de necessidades atendidas; 30 tábuas, 20 pedras e 8 ferros |
| Níveis 2 e 3 das demais construções | Tábua e pedra no 2; tábua, pedra e ferro no 3 |
| Tecido | Saiu do custo das casas e das demais construções, exceto fogueira 3 e armazém 3 (15 cada) |
| Depósito (níveis 1, 2, 3) | Lenha como no armazém antigo (+100 / 250 / 500), madeira 200 / 350 / 650, tábua 80 / 200 / 400, pedra 80 / 200 / 400, ferro 50 / 120 / 250, já somada a base |
| Material inicial | 120 madeiras, 10 tábuas, 10 pedras, 0 ferro |
| Galhos (3 pontos) | Até 12 madeiras cada, 1 a cada 45 s |
| Pedras soltas (3 pontos) | Até 8 pedras cada, 1 a cada 90 s |
| Veios (2 pontos) | Até 4 ferros cada, 1 a cada 240 s |

A casa nível 3 exige 7200 s porque é a única forma, só com dados, de garantir que ela nunca apareça no primeiro ano: os veios entregam ferro desde o começo.

## Armazenamento

A lenha passou do armazém para o depósito, e podem existir vários de cada. Junto com isso a serraria passou de 2 tábuas a cada 60 s para 3 a cada 80 s. As tábuas eram o gargalo: cada casa que evolui leva 20 antes de qualquer outra melhoria.

Meta em aberto: na semente testada nenhum nível 3 aparece no primeiro ano, mas nas sementes 1 e 3 a plantação, a serraria ou a mina chegam ao nível 3 entre os minutos 110 e 120. Preço não muda isso, porque o limite é a frequência com que o jogador começa melhorias. Proposta: trocar a meta para nenhum nível 3 antes do minuto 105.

## Resultados

A ilha e as construções maiores não mudam estes números: sem transporte, a simulação não usa distâncias, e a mata maior não era o limite da madeira.

Três sementes, 4 anos.

| Estratégia | População | Conforto médio / mínimo | Ociosos | Recuperação (min) |
|---|---|---|---|---|
| passive | 15 | 934 / 700 | 73% | 29 |
| careless | 15 | 934 / 700 | 47% | 29 |
| sensible | 120 | 999 / 979 | 38% | 10 a 13 |
| planner | 120 | 999 / 997 | 25% | 10 |
| offline (24 anos) | 71 | 961 / 564 | 44% | 22 a 27 |
| exploiter | 15 | 945 / 700 | 36% | 23 |
| only_food | 15 | 820 / 700 | 2% | 45 |
| only_timber | 15 | 524 / 400 | 2% | 59 |
| only_firewood | 15 | 524 / 400 | 2% | 29 a 31 |
| only_fish | 15 | 823 / 700 | 2% | 43 |
| spendthrift | 26 | 588 / 400 | 83% | 41 a 42 |

Ociosidade: antes da cadeia de materiais uma vila grande ficava com 50% a 60% sem posto. Agora fica em 38% (`sensible`) e 25% (`planner`) na média de 4 anos.

Marcos (mediana, minutos de jogo):

| Marco | sensible | planner |
|---|---|---|
| Plantação / cabana / primeira casa | 1 / 2 / 3 | 1 / 2 / 5 |
| Serraria / mina | 19 / 21 | 10 / 14 |
| Casa 2 | 40 | 28 |
| Casa 3 | 203 | 195 |
| Armazém 2 / depósito 2 | 33 / 91 | 64 / 102 |
| Plantação 2 / cabana 2 | 85 / 98 | 115 / 126 |
| Oficina de obras 2 / pomar 2 / casa de ervas 2 | 106 / 99 / 102 | 133 / 135 / 120 |
| Armazém 3 / plantação 3 / cabana 3 | 251 / 128 / 139 | 173 / 159 / 191 |
| Serraria 3 / mina 3 | 114 / 124 | 143 / 148 |

`planner` faz alguns níveis 2 só no segundo ano porque gasta o material nas casas primeiro. A meta do primeiro ano é verificada com `sensible`.

Margens (`sensible` e `planner`, média das estações):

| Estação | sensible: comida mínima / lenha mínima / frio máximo | planner: comida mínima / lenha mínima / frio máximo |
|---|---|---|
| Primavera | 424 / 88 / 0 | 745 / 326 / 0 |
| Verão | 593 / 339 / 0 | 702 / 300 / 0 |
| Outono | 811 / 420 / 0 | 824 / 318 / 0 |
| Inverno | 564 / 33 / 85 | 927 / 322 / 18 |

Nenhuma das duas passou fome. O inverno é atravessado com peixe e estoque.

## Distribuição de trabalhadores

Quem tem a mesma profissão se divide por igual entre as construções que a usam, e uma construção parada pela estação empresta seu pessoal. Com isso o pomar recebe agricultores sem o jogador pausar plantações, e as estratégias simuladas deixaram de fazer isso. Armazém lotado e falta de insumo não movem ninguém: as duas condições mudam a cada refeição ou ciclo, e as pessoas ficariam indo e voltando.

## Limites conhecidos

- Com atenção, o inverno quase não pesa. A pressão aparece para quem não planeja.
- O jogador `offline` simulado dá poucas ordens por sessão: a primeira casa nível 2 só vem perto do minuto 990.
- `exploiter` fica preso em 15 habitantes pelo próprio ciclo de demolir e reconstruir.
- `spendthrift` não se recupera sozinha: continua sem produzir madeira até o jogador agir.
- Com a divisão por igual, construções de níveis diferentes recebem o mesmo número de pessoas, mesmo que uma renda mais por trabalhador.
- O jogador `offline` tem 75 habitantes e uma oficina têxtil: nos anos 22 a 24 parte da vila volta a ficar sem agasalho (até 37 de 74).
- As estratégias são heurísticas. Elas dão limites plausíveis, não o jogo ótimo.
