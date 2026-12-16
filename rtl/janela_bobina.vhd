library ieee;
use ieee.std_logic_1164.all;

entity janela_bobina is
    generic (
        PULSO_CICLOS : positive;
        REARME_CICLOS : positive
    );
    port (
        clk, reset : in std_logic;
        pedido, permissao : in std_logic;
        coil_drive : out std_logic
    );
end entity;

architecture rtl of janela_bobina is
    type estado_t is (aguarda_repouso, armada, acionada);
    signal estado : estado_t := aguarda_repouso;
    constant MAX_CICLOS : positive := maximum(PULSO_CICLOS, REARME_CICLOS);
    signal ciclo : natural range 0 to MAX_CICLOS - 1 := 0;
begin
    coil_drive <= '1' when estado = acionada and pedido = '1'
                           and permissao = '1' and reset = '0' else '0';

    process (clk)
    begin
        if rising_edge(clk) then
            if reset = '1' then
                estado <= aguarda_repouso;
                ciclo <= 0;
            else
                case estado is
                    when aguarda_repouso =>
                        if pedido = '1' then
                            ciclo <= 0;
                        elsif ciclo = REARME_CICLOS - 1 then
                            estado <= armada;
                        else
                            ciclo <= ciclo + 1;
                        end if;
                    when armada =>
                        if pedido = '1' then
                            ciclo <= 0;
                            if permissao = '1' then
                                estado <= acionada;
                            else
                                estado <= aguarda_repouso;
                            end if;
                        end if;
                    when acionada =>
                        if pedido = '0' or permissao = '0'
                           or ciclo = PULSO_CICLOS - 1 then
                            ciclo <= 0;
                            estado <= aguarda_repouso;
                        else
                            ciclo <= ciclo + 1;
                        end if;
                end case;
            end if;
        end if;
    end process;
end architecture;
