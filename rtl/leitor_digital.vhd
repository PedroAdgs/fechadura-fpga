library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
use work.ef01_pkg.all;

entity leitor_digital is
    generic (
        PARTIDA_CICLOS, CONSULTA_CICLOS, VALIDADE_CICLOS : positive
    );
    port (
        clk, reset : in std_logic;
        link_ativo, cmd_valido : out std_logic;
        cmd : out comando_t;
        capacidade : out natural range 0 to 4095;
        cmd_pronto, ack_valido, falha_link : in std_logic;
        ack : in payload_ack_t;
        id : out std_logic_vector(11 downto 0) := (others => '0');
        conf : out std_logic_vector(3 downto 0) := (others => '0');
        valid_scan, falha : out std_logic
    );
end entity;

architecture rtl of leitor_digital is
    type estado_t is (partida, solicita, aguarda_ack, intervalo, publica, erro);
    signal estado : estado_t := partida;
    signal comando : comando_t := le_parametros;
    signal limite_busca : natural range 0 to 4095 := 0;
    signal aguarda_retirada : boolean := true;
    signal ciclo_partida : natural range 0 to PARTIDA_CICLOS - 1 := 0;
    signal ciclo_consulta : natural range 0 to CONSULTA_CICLOS - 1 := 0;
    signal ciclo_validade : natural range 0 to VALIDADE_CICLOS - 1 := 0;
begin
    link_ativo <= '1' when estado /= partida and reset = '0' else '0';
    cmd_valido <= '1' when estado = solicita else '0';
    valid_scan <= '1' when estado = publica and falha_link = '0' and reset = '0' else '0';
    falha <= '1' when estado = erro or falha_link = '1' else '0';
    cmd <= comando;
    capacidade <= limite_busca;

    process (clk)
        variable valor : natural;
    begin
        if rising_edge(clk) then
            if reset = '1' then
                estado <= partida;
                comando <= le_parametros;
                ciclo_partida <= 0;
                ciclo_consulta <= 0;
                ciclo_validade <= 0;
                limite_busca <= 0;
                aguarda_retirada <= true;
                id <= (others => '0');
                conf <= (others => '0');
            elsif falha_link = '1' then
                estado <= erro;
                id <= (others => '0');
                conf <= (others => '0');
            else
                case estado is
                    when partida =>
                        if ciclo_partida = PARTIDA_CICLOS - 1 then
                            estado <= solicita;
                        else
                            ciclo_partida <= ciclo_partida + 1;
                        end if;
                    when solicita =>
                        if cmd_pronto = '1' then
                            estado <= aguarda_ack;
                        end if;
                    when aguarda_ack =>
                        if ack_valido = '1' then
                            case comando is
                                when le_parametros =>
                                    valor := inteiro16(ack(5), ack(6));
                                    if ack(0) /= x"00" or valor = 0
                                       or inteiro16(ack(15), ack(16)) /= 6 then
                                        estado <= erro;
                                    else
                                        limite_busca <= minimum(valor, 4095);
                                        estado <= intervalo;
                                    end if;
                                when captura =>
                                    case ack(0) is
                                        when x"02" =>
                                            aguarda_retirada <= false;
                                            estado <= intervalo;
                                        when x"03" =>
                                            aguarda_retirada <= true;
                                            estado <= intervalo;
                                        when x"00" =>
                                            if aguarda_retirada then
                                                estado <= intervalo;
                                            else
                                                aguarda_retirada <= true;
                                                comando <= converte_imagem;
                                                estado <= solicita;
                                            end if;
                                        when others =>
                                            estado <= erro;
                                    end case;
                                when converte_imagem =>
                                    case ack(0) is
                                        when x"00" =>
                                            comando <= busca;
                                            estado <= solicita;
                                        when x"06" | x"07" | x"15" =>
                                            estado <= intervalo;
                                        when others =>
                                            estado <= erro;
                                    end case;
                                when busca =>
                                    valor := inteiro16(ack(1), ack(2));
                                    if ack(0) = x"09" then
                                        estado <= intervalo;
                                    elsif ack(0) /= x"00" or valor >= limite_busca then
                                        estado <= erro;
                                    else
                                        id <= std_logic_vector(to_unsigned(valor + 1, id'length));
                                        if ack(3) = x"00" then
                                            conf <= ack(4)(7 downto 4);
                                        else
                                            conf <= x"F";
                                        end if;
                                        ciclo_validade <= 0;
                                        estado <= publica;
                                    end if;
                            end case;
                        end if;
                    when intervalo =>
                        if ciclo_consulta = CONSULTA_CICLOS - 1 then
                            ciclo_consulta <= 0;
                            comando <= captura;
                            estado <= solicita;
                        else
                            ciclo_consulta <= ciclo_consulta + 1;
                        end if;
                    when publica =>
                        if ciclo_validade = VALIDADE_CICLOS - 1 then
                            id <= (others => '0');
                            conf <= (others => '0');
                            estado <= intervalo;
                        else
                            ciclo_validade <= ciclo_validade + 1;
                        end if;
                    when erro =>
                        id <= (others => '0');
                        conf <= (others => '0');
                end case;
            end if;
        end if;
    end process;
end architecture;
