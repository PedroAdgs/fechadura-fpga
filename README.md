# Fechadura FPGA

Protótipo em VHDL de uma fechadura biométrica com um único FPGA para o controle digital. O leitor mantém a base de digitais e responde pela UART. O FPGA valida a resposta, decide a autorização e produz o comando lógico para o estágio de potência da tranca.

A [fechadura original de 12 bits](https://github.com/PedroAdgs/fechadura-eletronica-digital/tree/v3.0.0-rc.1) é a referência funcional. A primeira etapa deste projeto é demonstrar a cadeia em simulação antes de escolher a placa de desenvolvimento e o driver.
