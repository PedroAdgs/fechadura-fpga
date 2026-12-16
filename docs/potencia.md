# Modelo elétrico da bobina

O [circuito ngspice](../modelos/potencia.cir) representa uma saída de 3,3 V, um buffer lógico de 5 V, uma janela independente do FPGA, um MOSFET de chaveamento e a recirculação da corrente no diodo. O ensaio inclui partida com a saída do FPGA desconectada, um comando normal de 1 s e um comando que fica alto além da janela. O RC de janela, o buffer e o MOSFET são modelos comportamentais.

A referência de carga é a FEC-91 de 12 V e 0,5 A. O modelo usa 24 Ω como aproximação e varre 10, 50 e 150 mH, pois a indutância da unidade física ainda precisa ser medida. O chaveamento assume 35 mΩ com gate excitado em 5 V, valor de catálogo do IRLZ44N na região especificada. A arquitetura requer um driver entre o GPIO e o MOSFET e um caminho definido para a corrente indutiva. [Ficha da FEC-91](https://www.usinainfo.com.br/mini-fechadura-eletrica-solenoide/fechadura-eletrica-solenoide-12v-nf-compacta-fec-91-lingueta-superior-8073.html) · [IRLZ44N da Infineon](https://www.infineon.com/part/IRLZ44N) · [Nota da TI sobre cargas indutivas](https://www.ti.com/document-viewer/lit/html/snvaa45)

## Resultados em ngspice 47

| Ensaio | Resultado no modelo |
| --- | --- |
| Partida com o GPIO em alta impedância | Corrente inferior a 1 µA no cenário simulado. |
| Pedido de 1 s, cenário nominal de 50 mH | Pulso de 1,000 s e corrente média de 0,499 A no trecho estabilizado. |
| GPIO mantido em nível alto | Corte em 1,078 s, 1,347 s e 1,616 s com a capacitância de tempo de 0,8, 1,0 e 1,2 µF. |
| Recirculação | Pico de 12,53 V no dreno. Queda abaixo de 10 mA em 1,24 ms, 6,21 ms e 18,63 ms nos três cenários de indutância. |

Execute `make spice`. O alvo salva as medições em `build/spice/potencia.log` e as formas de onda em `build/spice/potencia.dat`. Use `make plot-spice` com gnuplot para gerar `build/spice/potencia.png`. A rotina falha se o modelo deixar corrente indevida na partida, perder o pulso nominal ou exceder os limites simulados de corte e recirculação.

[Gráfico versionado e registro de validação](validacao.md#ensaios-reproduzidos)

## Próximas decisões de hardware

O limitador físico necessita de temporização independente, polarização que mantenha o gate desligado durante a configuração e inibição na queda e no retorno de alimentação. Para a seleção dos componentes, o 74HCT221 é um candidato a monoestável. Dimensione a janela com as tolerâncias e fugas dos componentes reais, e verifique em bancada se o circuito exige uma nova borda após a partida ou retorno da fonte. O ponto de corte térmico, a corrente real e o movimento serão definidos pela unidade ensaiada. [Datasheet do 74HCT221](https://assets.nexperia.com/documents/data-sheet/74HCT221.pdf)
