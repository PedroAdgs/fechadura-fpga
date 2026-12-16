# Fechadura FPGA

Protótipo de fechadura biométrica com um único FPGA para o controle digital. O leitor armazena e compara as digitais. O FPGA valida a resposta UART, decide a autorização e entrega o comando lógico ao estágio de potência da tranca.

```mermaid
flowchart LR
    L["Leitor biométrico"] <-->|UART EF01| F["FPGA: validação, autorização e janela"]
    C["Botão, reed, tamper e limiar"] --> F
    F -->|COIL_DRIVE| P["Estágio de potência externo"]
    P --> B["Bobina da tranca"]
```

O primeiro protótipo está implementado em **VHDL-2008**. As simulações exercitam a interface serial, a autorização de IDs de 1 a 4095, os vetos e a janela de acionamento. O projeto ainda está na etapa de simulação e síntese genérica. A escolha da placa, o mapeamento de pinos e os ensaios físicos são etapas posteriores.

## Executar localmente

Use GHDL com suporte a VHDL-2008 e GNU Make. Ambiente verificado com GHDL 6.0.0.

```sh
make test       # Janela de acionamento e integração UART no nível dos bits
make test-core  # Regressão exaustiva do núcleo combinacional
make synth      # Verilog sintetizado em build/fechadura_fpga.v
```

Se o GHDL estiver fora do `PATH`, passe `GHDL=/caminho/para/ghdl` ao Make. Para inspecionar as formas de onda após a análise, execute em `build/` o comando abaixo.

```sh
ghdl -r --std=08 tb_fechadura_fpga --assert-level=error --wave=integracao.ghw
```

## Projeto

- [Contrato do protótipo e passos de bancada](docs/especificacao.md)
- [Top-level em VHDL](rtl/fechadura_fpga.vhd)
- [Banco de teste da UART e do acionamento](testes/tb_fechadura_fpga.vhd)
- [Projeto de referência, revisão de 12 bits](https://github.com/PedroAdgs/fechadura-eletronica-digital/tree/v3.0.0-rc.1)

Os arquivos `rtl/fechadura.vhd` e `testes/tb_fechadura.vhd` foram reaproveitados da tag de referência, commit `608bc1292a9bda0cdbbc211c60f23da5b7968e4a`. A comunicação EF01, a lógica sequencial do leitor, a janela digital e a integração são desenvolvidas neste repositório.
