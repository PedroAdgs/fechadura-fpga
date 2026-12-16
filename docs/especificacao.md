# Contrato do protótipo FPGA

## Interface lógica

| Porta | Sentido | Significado |
| --- | --- | --- |
| `clk`, `reset` | Entrada | Clock da placa e reset ativo em alto, com desativação sincronizada. |
| `leitor_rx`, `leitor_tx` | Entrada, saída | RX e TX relativos ao FPGA. UART 57.600 baud, 8N1, repouso alto. |
| `btn_exit` | Entrada | Alto com solicitação manual. |
| `door_closed` | Entrada | Alto com a porta alinhada. |
| `tamper` | Entrada | Alto com gabinete aberto. A interface externa deve também produzir alto em caso de fio aberto. |
| `thresh[3:0]` | Entrada | Limiar de 0 a 15. O bit 3 tem peso 8. Ajuste em repouso. |
| `id[11:0]`, `conf[3:0]`, `valid_scan` | Saída | Diagnósticos do quadro biométrico publicado. |
| `falha_leitor` | Saída | Inibição biométrica após falha de comunicação ou dados fora do contrato. O reset reinicializa a sessão. |
| `auth`, `unlock`, `alarm` | Saída | Decisões lógicas do núcleo de referência. |
| `coil_drive` | Saída | Comando ativo em alto para o driver de potência externo, sujeito à janela digital. |

As entradas de campo são níveis lógicos já condicionados. A sincronização de dois estágios no FPGA trata a passagem ao domínio do clock. Condicionamento elétrico, polarização e tratamento de contatos dependem da placa escolhida e do cabeamento.

## Comunicação e autorização

O perfil usa endereçamento `FFFFFFFF` e comandos EF01 `ReadSysPara`, `GenImg`, `Img2Tz` e `Search`. O FPGA confere cabeçalho, endereço, tipo, comprimento, checksum e silêncio após o ACK. A sessão inibe a biometria em caso de falha persistente até reset. O botão interno continua sujeito aos vetos de porta e gabinete durante essa falha. [Manual de referência EF01](https://dfimg.dfrobot.com/nobody/wiki/f4fd9de3830b858d4c661a6f12acf305.pdf)

A busca começa na página zero e usa `min(capacidade_reportada, 4095)` posições. O ID vale `página + 1`, a pontuação publicada vale `min(score, 255) >> 4` e a autorização exige quadro válido e pontuação igual ou maior que o limiar. Um dedo mantido precisa ser retirado para armar nova captura. O cadastro de digitais é feito separadamente no leitor. A paridade do núcleo original é calculada sobre o barramento interno. A verificação da transmissão serial é feita pelo decodificador EF01.

O núcleo calcula `UNLOCK` a partir da autorização biométrica ou do botão, condicionado a porta fechada e tamper inativo. Para limitar `COIL_DRIVE`, a janela exige repouso do pedido antes do rearme. Porta, tamper, fim do pedido e reset podem interromper um pulso. A remoção do veto com pedido ainda mantido exige um novo pedido após o rearme.

## Temporização do top-level

| Parâmetro | Padrão inicial |
| --- | ---: |
| `CLOCK_HZ` | 50 MHz |
| `UART_BAUD` | 57.600 |
| `PARTIDA_MS` | 500 ms |
| `CONSULTA_MS` | 50 ms |
| `TIMEOUT_MS` | 2.500 ms por ACK |
| `SILENCIO_MS` | 1 ms |
| `VALIDADE_MS` | 3.000 ms |
| `PULSO_MS` | 1.000 ms |
| `REARME_MS` | 250 ms de repouso |

Ajuste o clock à placa escolhida. O divisor UART arredonda para o inteiro mais próximo e a elaboração verifica um erro máximo de 2%. Os tempos de pulso e rearme são valores de partida para simulação. A unidade física determinará o pulso útil, o intervalo entre acionamentos e o regime térmico.

## Evidência disponível

- `make test` simula a duração da janela, cancelamento, rearme, pedido retido no reset, UART, inventário de capacidade, IDs de fronteira e a saída manual com falha do leitor. Exercita também score insuficiente, ausência de correspondência, página inválida, capacidade zero, checksum, endereço, comprimento, byte excedente, stop bit e timeout.
- `make test-core` executa os 33.554.432 vetores do núcleo reaproveitado.
- `make synth` gera Verilog com GHDL. O GHDL avisa que ignora o atributo `ASYNC_REG`. A ferramenta do FPGA escolhido deve reconhecer os sincronizadores na implementação física. [Referência do atributo no Vivado](https://docs.amd.com/r/2026.1-English/ug912-vivado-properties/ASYNC_REG)

## Da simulação para a bancada

1. Escolher a placa e o leitor pelo modelo e revisão. Definir clock, tensão de I/O, alimentação, atribuições de pinos e programação persistente conforme os manuais.
2. Confirmar os níveis da UART e verificar o comando com analisador lógico ou indicador, antes de experimentar carga de potência.
3. Projetar o estágio de potência com nível desligado definido na partida e em reset, limitação de pulso independente do FPGA e caminho para a energia indutiva no desligamento. Para a primeira prova, observar a saída com carga de teste e ensaiar as condições de partida, reset e perda de clock. [Nota da TI sobre cargas indutivas](https://www.ti.com/document-viewer/lit/html/snvaa45)
4. Ensaiar a unidade da tranca e medir corrente, tensão de desligamento, duração do pulso, rearme, temperatura e retorno mecânico. A capacidade máxima de cadastros depende da variante do leitor e da sua busca em base cheia.
