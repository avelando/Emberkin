# Balanceamento da economia

## Como medir

```
python tools/balance/simulate.py --godot <binário> [--years 4] [--seeds 1 2 3] [--strategies sensible planner] [--out <pasta fora do repositório>]
```

O simulador usa apenas os comandos da fachada `VillageSimulation`. Roda no máximo 2 processos Godot e grava `runs.csv`, `series.csv` (amostra a cada 10 min), `seasons.csv`, `milestones.csv`, `summary.txt` e um JSON por execução. A rodada padrão (11 estratégias, 3 sementes, 4 anos; `offline` joga 24 anos) leva de 3 a 6 minutos nesta máquina, com as execuções divididas em dois processos paralelos.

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
| Todos os níveis 2 no primeiro ano e nenhum nível 3 antes do minuto 105, nas três sementes | `test_balance.gd` |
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

## Transporte, estradas e alcance

| Valor | Ajuste |
|---|---|
| Caminhada | 1000 ms por célula de grama; terra 800, pedra 625, asfalto 500; atravessar uma construção 3000 |
| Chegadas | Arredondadas para múltiplos de 5 s |
| Alcance de coreto e casa de ervas (níveis 1, 2, 3) | 32 / 40 / 48 células de grama |

O transporte só atrasa a entrada no estoque: quem produz não espera a carga chegar. Por isso as estradas pesam pouco na economia e servem sobretudo para ampliar o alcance dos serviços.

Árvores, água e montanha bloqueiam o caminho; construções não, para que um lar cercado pelos vizinhos continue atendido. Com alcance de 16 / 22 / 28 e construções impassáveis, a vila simulada quase não chegava à casa nível 3, porque a diversão atendia menos de um quarto das pessoas.

O arredondamento de 5 s junta chegadas e mantém o avanço de 8 horas dentro do limite.

## Resultados

Três sementes, 4 anos, com transporte.

| Estratégia | População | Conforto médio / mínimo | Ociosos | Recuperação (min) |
|---|---|---|---|---|
| passive | 15 | 933 / 700 | 73% | 29 |
| careless | 15 | 933 / 700 | 47% | 29 |
| sensible | 120 | 998 / 976 | 38% | 10 |
| planner | 120 | 999 / 995 | 25% | 10 |
| offline (24 anos) | 67 | 956 / 501 | 43% | 21 a 28 |
| exploiter | 15 | 945 / 700 | 36% | 23 |
| only_food | 15 | 820 / 700 | 2% | 45 |
| only_timber | 15 | 524 / 400 | 2% | 59 |
| only_firewood | 15 | 524 / 400 | 2% | 29 a 31 |
| only_fish | 15 | 823 / 700 | 2% | 43 |
| spendthrift | 26 | 588 / 400 | 83% | 27 a 31 |

Ociosidade: antes da cadeia de materiais uma vila grande ficava com 50% a 60% sem posto. Agora fica em 38% (`sensible`) e 25% (`planner`) na média de 4 anos.

Marcos (mediana, minutos de jogo):

| Marco | sensible | planner |
|---|---|---|
| Plantação / cabana / primeira casa | 1 / 2 / 3 | 1 / 2 / 5 |
| Serraria / mina | 19 / 21 | 10 / 14 |
| Casa 2 | 39 | 28 |
| Casa 3 | 206 | 186 |
| Armazém 2 / depósito 2 | 33 / 87 | 69 / 128 |
| Plantação 2 / cabana 2 | 87 / 90 | 131 / 134 |
| Oficina de obras 2 / pomar 2 / casa de ervas 2 | 99 / 101 / 102 | 139 / 130 / 146 |
| Armazém 3 / plantação 3 / cabana 3 | 180 / 128 / 142 | 184 / 168 / 188 |
| Serraria 3 / mina 3 | 116 / 124 | 155 / 159 |

`planner` faz alguns níveis 2 só no segundo ano porque gasta o material nas casas primeiro. A meta do primeiro ano é verificada com `sensible`.

Margens (`sensible` e `planner`, média das estações):

| Estação | sensible: comida mínima / lenha mínima / frio máximo | planner: comida mínima / lenha mínima / frio máximo |
|---|---|---|
| Primavera | 492 / 83 / 0 | 755 / 322 / 0 |
| Verão | 686 / 376 / 0 | 700 / 285 / 0 |
| Outono | 816 / 389 / 0 | 781 / 298 / 0 |
| Inverno | 637 / 10 / 54 | 921 / 298 / 4 |

Nenhuma das duas passou fome. O inverno é atravessado com peixe e estoque.

## Distribuição de trabalhadores

Quem tem a mesma profissão se divide por igual entre as construções que a usam, e uma construção parada pela estação empresta seu pessoal. Com isso o pomar recebe agricultores sem o jogador pausar plantações, e as estratégias simuladas deixaram de fazer isso. Armazém lotado e falta de insumo não movem ninguém: as duas condições mudam a cada refeição ou ciclo, e as pessoas ficariam indo e voltando.

## Limites conhecidos

- Com atenção, o inverno quase não pesa. A pressão aparece para quem não planeja.
- O jogador `offline` simulado dá poucas ordens por sessão: a primeira casa nível 2 só vem perto do minuto 990.
- `exploiter` fica preso em 15 habitantes pelo próprio ciclo de demolir e reconstruir.
- `spendthrift` não se recupera sozinha: continua sem produzir madeira até o jogador agir.
- Com a divisão por igual, construções de níveis diferentes recebem o mesmo número de pessoas, mesmo que uma renda mais por trabalhador.
- As estratégias são heurísticas. Elas dão limites plausíveis, não o jogo ótimo.
