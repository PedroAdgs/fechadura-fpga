# Registro de validação do protótipo FPGA

A referência deste registro é o commit [`3030393`](https://github.com/PedroAdgs/fechadura-fpga/commit/30303930a7afcfb4b1b8737be170b5a68d2d4782), primeiro marco do alvo Tang Nano 1K. O artefato correspondente foi gerado em um checkout local e reproduzido a partir de um clone do GitHub. A programação da placa, a integração com o leitor e os ensaios da bobina física estão pendentes.

## Configuração de referência

| Item | Configuração |
| --- | --- |
| FPGA | Sipeed Tang Nano 1K com Gowin GW1NZ-LV1QN48C6/I5, clock de 27 MHz e interfaces lógicas de 3,3 V. |
| Leitor previsto | AS608, UART 57.600 baud, 8N1 e protocolo EF01. Os testes usam um leitor simulado. A capacidade de cadastro depende da variante física. |
| Decisão de acesso | FPGA valida o quadro, avalia o limiar, aplica os vetos de porta e gabinete e limita o pulso lógico. |
| Carga de referência | FEC-91 de 12 V e 0,5 A, representada no ngspice por uma carga de 24 Ω com três indutâncias. |

[Top-level e pinagem](tang-nano-1k.md) · [Contrato da UART e dos sinais](especificacao.md) · [Hipóteses do modelo de potência](potencia.md)

## Ensaios reproduzidos

| Procedimento | Resultado |
| --- | --- |
| `make test-core` | 33.554.432 vetores no núcleo combinacional de 12 bits. |
| `make test` | Janela, corte, rearme e reset. Comunicação EF01 com respostas válidas e inválidas, limites de ID, vetos e pedido manual com falha no leitor. |
| `make test-tang-nano-1k` | Mesmos estímulos UART no núcleo e no top-level da placa a 27 MHz. Comparação de UART, acionamento, alarme e LEDs. |
| `make tang-nano-1k` | Síntese, roteamento e empacotamento concluídos a 27 MHz. O pós-roteamento usou **809 de 1.152 LUTs**, 364 de 864 registros e 15 I/Os. |
| `make plot-spice` | Partida em alta impedância, pulso normal e corte com comando mantido verificados no modelo. Pulso nominal de 1,000 s e corrente estabilizada de 0,499 A. |

O teste integrado acelera os temporizadores para simulação. O bitstream do alvo usa pulso lógico de 1.000 ms e rearme de 250 ms. A análise interna reportou 100,67 MHz estimados para o caminho crítico e atendeu à restrição de 27 MHz. A verificação física dos sincronizadores e dos sinais de campo fica para a bancada.

![Simulação mostrando o corte do gate mesmo com comando mantido, a corrente da bobina e sua queda após o pulso normal](figuras/potencia-tang-nano-1k.png)

O gráfico registra o modelo ngspice da bobina, com duas curvas de corrente para a carga de 50 mH com janela nominal e a de 150 mH com capacitância de tempo 20% maior. A proteção externa interrompe o pedido mantido entre 1,078 s e 1,616 s nos três cenários simulados. [Modelo e medições completas](potencia.md)

## Reproduzir o marco

No checkout do commit de referência, execute os alvos abaixo. As versões usadas foram GHDL 6.0.0, Yosys 0.72, nextpnr 0.11.1, Apicula 0.32 e ngspice 47. Consulte o [guia das ferramentas](tang-nano-1k.md#gerar-e-verificar) para instalar o fluxo Gowin.

```sh
make -j4 test test-core test-tang-nano-1k tang-nano-1k plot-spice
sha256sum build/tang-nano-1k/fechadura.fs
```

O bitstream do marco foi reproduzido byte a byte com SHA-256 `7b2e0d9742db704efc6958f9b57667c2df2fdc90f580fe9cfae5e71b1bf60b1d`. O relatório de recursos fica em `build/tang-nano-1k/relatorio.json`. As medições, as amostras e o gráfico do modelo ficam em `build/spice/`.

## Registro de bancada

Para cada etapa, anote a revisão da placa, o lote do leitor, o modelo da tranca, o commit e o hash do bitstream. Registre o arranjo de alimentação, os instrumentos e as capturas correspondentes.

| Etapa pendente | Evidência prevista |
| --- | --- |
| FPGA e leitor | Programação confirmada, níveis UART, resposta a `ReadSysPara`, capacidade reportada e busca com digital cadastrada e desconhecida. |
| Comando lógico | Capturas de `COIL_DRIVE` na partida, em reset e durante os vetos, com indicador ou analisador lógico. |
| Potência e atuação | Corrente, gate, dreno, corte do limitador independente, rearme, temperatura e retorno mecânico. |
| Meta de 4.095 usuários | Leitor qualificado, busca com 4.095 templates carregados e latência da busca em base cheia. |

[Sequência de bancada e próximos marcos](proximos-passos.md)
