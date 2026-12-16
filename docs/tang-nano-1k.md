# Alvo Tang Nano 1K

A [descrição VHDL da placa](../placas/tang-nano-1k/fechadura_tang_nano_1k.vhd) usa o oscilador de 27 MHz da Sipeed Tang Nano 1K com o Gowin GW1NZ-LV1QN48C6/I5. O núcleo genérico executa a UART EF01, a validação biométrica e a janela de pulso. O top-level adapta as polaridades dos contatos, do DIP e dos LEDs conforme o [contrato lógico](especificacao.md). [Pinagem da Sipeed](https://en.wiki.sipeed.com/hardware/en/tang/Tang-Nano-1K/assets/1k-pin.png) · [Exemplo oficial de reset e LEDs](https://github.com/sipeed/TangNano-1K-examples/tree/main/example_led/led_prj/src)

## Interface elétrica da placa

O [arquivo de restrições](../placas/tang-nano-1k/pinos.cst) usa o número do pino do FPGA exibido na pinagem oficial. Numerações de pinos do BL702 correspondem ao programador da placa.

| Sinal | Pino FPGA | Função |
| --- | --- | --- |
| `clk` | 47 | Oscilador de 27 MHz na placa. |
| `reset_n` | 13 | Botão A na placa, ativo em nível baixo. |
| `led_auth_n` e `led_falha_n` | 11 e 9 | LEDs verde e vermelho, ativos em nível baixo. |
| `leitor_rx` e `leitor_tx` | 23 e 22 | Recepção e transmissão do FPGA, LVCMOS 3,3 V. |
| `botao_n` | 18 | Contato normalmente aberto. Fechar para GND solicita a saída interna. |
| `reed_n` | 17 | Fechar para GND indica porta alinhada. Fio aberto inibe o acionamento. |
| `tamper` | 16 | Fechar para GND indica gabinete normal. Fio aberto aciona o veto e o alarme. |
| `nt[0]` a `nt[3]` | 28, 35, 34, 20 | Cada posição ON aterra NT e representa o bit de limiar 1. |
| `coil_drive` | 19 | Saída lógica ativa em alto para o estágio externo. |
| `alarm` | 29 | Saída lógica ativa em alto para indicação externa. |

Use os conectores de expansão com acessórios RGB desconectados. As entradas de contato têm polarização para 3,3 V nas restrições. Para ensaio com chicote, use polarização e condicionamento externos. O driver necessita de um estado desligado definido por hardware antes da configuração do FPGA.

Confirme a alimentação, a pinagem e os níveis de **RX e TX do lote do AS608** pelo código da unidade, pelo manual e por medição. A UART liga TX de um dispositivo a RX do outro, com referência comum. O padrão do protótipo é EF01 a 57.600 baud, 8N1. Use `ReadSysPara` para verificar o perfil e a capacidade reportada antes de validar busca 1:N. [Perfil UART usado como referência](https://dfimg.dfrobot.com/nobody/wiki/f4fd9de3830b858d4c661a6f12acf305.pdf)

## Gerar e verificar

```sh
make test-tang-nano-1k
make tang-nano-1k
```

O primeiro alvo passa o mesmo estímulo EF01 ao núcleo e ao top-level da placa em 27 MHz, com temporizações aceleradas para regressão. O banco compara UART, acionamento, alarme e LEDs. O segundo usa os tempos padrão da placa e escreve `fechadura.fs`, `relatorio.json`, `sintese.log` e `roteamento.log` em `build/tang-nano-1k/`. Use o relatório pós-roteamento para conferir recursos e o atendimento a 27 MHz.

O relatório pós-roteamento usa 809 de 1.152 LUTs e 364 de 864 registros. A análise fechou a meta de 27 MHz, com 100,67 MHz estimados no caminho interno reportado pelo nextpnr.

O fluxo foi verificado com GHDL 6.0.0, Yosys 0.72, nextpnr 0.11.1 e Apicula 0.32. As opções `-noalu -nowidelut` e o compartilhamento de contadores entre intervalos mutuamente exclusivos reduziram a pressão de colocação na 1K. O GHDL informa que ignora a anotação `ASYNC_REG` na exportação Verilog. A cadeia de dois registros existe no RTL. A colocação dos sincronizadores e o fechamento físico de CDC devem ser avaliados na implementação. [Apicula e dispositivos suportados](https://github.com/YosysHQ/apicula)

Para reproduzir a instalação de ferramentas Gowin em um ambiente Python isolado:

```sh
python3 -m venv build/ferramentas-gowin
build/ferramentas-gowin/bin/python -m pip install \
  yowasp-yosys==0.72.0.0.post1310 \
  yowasp-nextpnr-himbaechel-gowin==0.11.1.0.post826
make tang-nano-1k
```

O Make usa o ambiente local quando presente e aceita substituição pelas variáveis `GHDL`, `YOSYS`, `NEXTPNR_GOWIN` e `GOWIN_PACK`. Se o GHDL estiver fora do PATH, acrescente `GHDL=/caminho/ghdl`. A geração do arquivo `.fs` termina no computador. A programação em SRAM ou memória persistente deve ser ensaiada com a revisão física à mão. [Orientação de programação da Sipeed](https://en.wiki.sipeed.com/hardware/en/tang/Tang-Nano-1K/Nano-1k.html#addition)
