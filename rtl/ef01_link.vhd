library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
use work.ef01_pkg.all;

entity ef01_link is
    generic (
        TIMEOUT_CICLOS : positive;
        SILENCIO_CICLOS : positive
    );
    port (
        clk, reset, habilitado : in std_logic;
        cmd_valido : in std_logic;
        cmd : in comando_t;
        capacidade : in natural range 0 to 4095;
        cmd_pronto : out std_logic;
        ack_valido, falha : out std_logic;
        ack : out payload_ack_t;
        tx_dado : out byte_t;
        tx_valido : out std_logic;
        tx_pronto : in std_logic;
        rx_dado : in byte_t;
        rx_valido, rx_erro : in std_logic
    );
end entity;

architecture rtl of ef01_link is
    type estado_t is (ocioso, envia, aguarda_tx, recebe, silencio, erro);
    signal estado : estado_t := ocioso;
    signal pacote : pacote_comando_t;
    signal indice_tx : natural range 0 to 16 := 0;
    signal indice_rx : natural range 0 to 27 := 0;
    signal tamanho : positive range 1 to 17 := 1;
    signal soma : checksum_t := (others => '0');
    signal prazo : natural range 0 to TIMEOUT_CICLOS - 1 := 0;
    signal quietude : natural range 0 to SILENCIO_CICLOS - 1 := 0;
begin
    cmd_pronto <= '1' when estado = ocioso and habilitado = '1' and reset = '0' else '0';
    falha <= '1' when estado = erro else '0';
    tx_valido <= '1' when estado = envia else '0';
    tx_dado <= pacote.bytes(indice_tx);

    process (clk)
        variable cabecalho_ok : boolean;
    begin
        if rising_edge(clk) then
            ack_valido <= '0';
            if reset = '1' or habilitado = '0' then
                estado <= ocioso;
                ack <= (others => x"00");
                pacote <= (bytes => (others => x"00"), tamanho => 12);
            elsif rx_erro = '1' or (rx_valido = '1' and estado /= recebe) then
                estado <= erro;
            else
                case estado is
                    when ocioso =>
                        if cmd_valido = '1' then
                            pacote <= pacote_comando(cmd, capacidade);
                            tamanho <= tamanho_payload(cmd);
                            indice_tx <= 0;
                            estado <= envia;
                        end if;
                    when envia =>
                        if tx_pronto = '1' then
                            if indice_tx = pacote.tamanho - 1 then
                                estado <= aguarda_tx;
                            else
                                indice_tx <= indice_tx + 1;
                            end if;
                        end if;
                    when aguarda_tx =>
                        if tx_pronto = '1' then
                            prazo <= 0;
                            indice_rx <= 0;
                            soma <= to_unsigned(7 + tamanho + 2, soma'length);
                            estado <= recebe;
                        end if;
                    when recebe =>
                        if prazo = TIMEOUT_CICLOS - 1 then
                            estado <= erro;
                        else
                            prazo <= prazo + 1;
                            if rx_valido = '1' then
                                if indice_rx <= 8 then
                                    case indice_rx is
                                        when 0 to 5 => cabecalho_ok := rx_dado = CABECALHO(indice_rx);
                                        when 6 => cabecalho_ok := rx_dado = x"07";
                                        when 7 => cabecalho_ok := rx_dado = x"00";
                                        when others => cabecalho_ok := unsigned(rx_dado) = tamanho + 2;
                                    end case;
                                    if cabecalho_ok then
                                        indice_rx <= indice_rx + 1;
                                    else
                                        estado <= erro;
                                    end if;
                                elsif indice_rx < 9 + tamanho then
                                    ack(indice_rx - 9) <= rx_dado;
                                    soma <= soma + unsigned(rx_dado);
                                    indice_rx <= indice_rx + 1;
                                elsif indice_rx = 9 + tamanho then
                                    if unsigned(rx_dado) = soma(15 downto 8) then
                                        indice_rx <= indice_rx + 1;
                                    else
                                        estado <= erro;
                                    end if;
                                elsif unsigned(rx_dado) = soma(7 downto 0) then
                                    quietude <= 0;
                                    estado <= silencio;
                                else
                                    estado <= erro;
                                end if;
                            end if;
                        end if;
                    when silencio =>
                        if quietude = SILENCIO_CICLOS - 1 then
                            ack_valido <= '1';
                            estado <= ocioso;
                        else
                            quietude <= quietude + 1;
                        end if;
                    when erro =>
                        null;
                end case;
            end if;
        end if;
    end process;
end architecture;
