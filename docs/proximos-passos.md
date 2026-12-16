# Próximos passos do protótipo

| Prioridade | Entrega | Critério para avançar |
| --- | --- | --- |
| 1 | Bancada digital com Tang Nano 1K e AS608 | Confirmar perfil e capacidade por `ReadSysPara`, registrar UART, testar cadastro e observar os LEDs e `COIL_DRIVE` com indicador ou analisador lógico. Medir o pulso de 1 s e conferir partida, reset, porta, tamper e falha do leitor. |
| 2 | Estágio físico de potência | Escolher e prototipar o limitador independente. Ensaiar com carga resistiva, inclusive GPIO mantido, interrupção do clock e retorno de alimentação. Registrar gate, corrente e dreno. |
| 3 | Ensaio eletromecânico | Medir corrente, pulso mínimo útil, repetição, aquecimento e retorno da lingueta da unidade FEC-91. Usar as medições para ajustar a janela e o intervalo entre acionamentos. |
| 4 | Placa portadora e teste de montagem | Desenhar alimentação, proteção, conectores, condicionamento dos contatos e pontos de teste. Usar a pinagem da placa da bancada e manter o laço de 12 V da bobina fora da protoboard. |
| 5 | Qualificação para 4.095 usuários e manutenção | Selecionar um leitor com capacidade confirmada, medição de busca em base cheia e protocolo documentado. Automatizar as regressões e definir um processo de cadastro, troca de leitor e registro de falhas. |

Comece pelo [alvo Tang Nano 1K](tang-nano-1k.md) e use os [registro de validação do protótipo](validacao.md) como referência para o ensaio. Um detector de porta e de gabinete deve continuar vetando o acionamento mesmo sob solicitação legítima. Na operação planejada, o leitor guarda os templates e o FPGA trabalha com identificador, pontuação e estado.
