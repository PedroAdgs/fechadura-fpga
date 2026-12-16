# Fechadura FPGA

Protótipo de fechadura biométrica com um único FPGA para o controle digital. O leitor armazena e compara as digitais. O FPGA valida a resposta UART, decide a autorização e entrega o comando lógico ao estágio de potência da tranca.

```mermaid
flowchart LR
    L["Leitor biométrico"] <-->|UART EF01| F["FPGA: validação, autorização e janela"]
    C["Botão, reed, tamper e limiar"] --> F
    F -->|COIL_DRIVE| P["Estágio de potência externo"]
    P --> B["Bobina da tranca"]
```

O primeiro protótipo está implementado em **VHDL-2008**. As simulações exercitam a interface serial, a autorização de IDs de 1 a 4095, os vetos e a janela de acionamento. A **Tang Nano 1K** é o alvo de referência a 27 MHz. Há um fluxo reproduzível de síntese, roteamento e geração de bitstream, além de um modelo ngspice do acionamento. Os ensaios físicos estão pendentes.

O [registro de validação](docs/validacao.md) reúne o commit de referência, os resultados digitais e elétricos, as formas de onda, o SHA-256 do bitstream e as evidências a coletar em bancada.

## Executar localmente

Use GHDL com suporte a VHDL-2008 e GNU Make. Ambiente verificado com GHDL 6.0.0.

```sh
make test               # Janela de acionamento e integração UART
make test-core          # Regressão exaustiva do núcleo combinacional
make test-tang-nano-1k   # Integração da interface a 27 MHz
make tang-nano-1k        # Bitstream e relatório pós-roteamento
make plot-spice          # Simulação elétrica com gráfico
make synth              # Síntese genérica
```

Se o GHDL estiver fora do `PATH`, passe `GHDL=/caminho/para/ghdl` ao Make. Para inspecionar as formas de onda após a análise, execute em `build/` o comando abaixo.

```sh
ghdl -r --std=08 tb_fechadura_fpga --assert-level=error --wave=integracao.ghw
```

Para gerar o bitstream, consulte a instalação das [ferramentas Gowin](docs/tang-nano-1k.md#gerar-e-verificar). A simulação elétrica usa ngspice e o gráfico usa gnuplot.

## Projeto

- [Tang Nano 1K e mapa de pinos](docs/tang-nano-1k.md)
- [Modelo elétrico da bobina e resultados](docs/potencia.md)
- [Próximos passos do protótipo](docs/proximos-passos.md)
- [Contrato do protótipo e passos de bancada](docs/especificacao.md)
- [Top-level da Tang Nano 1K em VHDL](placas/tang-nano-1k/fechadura_tang_nano_1k.vhd) · [Núcleo integrado](rtl/fechadura_fpga.vhd)
- [Banco de teste da UART e do acionamento](testes/tb_fechadura_fpga.vhd)
- [Projeto de referência, revisão de 12 bits](https://github.com/PedroAdgs/fechadura-eletronica-digital/tree/v3.0.0-rc.1)

Os arquivos `rtl/fechadura.vhd` e `testes/tb_fechadura.vhd` foram reaproveitados da tag de referência, commit `608bc1292a9bda0cdbbc211c60f23da5b7968e4a`. A comunicação EF01, a lógica sequencial do leitor, a janela digital e a integração são desenvolvidas neste repositório.
