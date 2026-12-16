library ieee;
use ieee.std_logic_1164.all;
use work.ef01_pkg.all;

entity uart_8n1 is
    generic (
        CLOCK_HZ : positive;
        BAUD : positive := 57_600
    );
    port (
        clk, reset : in std_logic;
        rx : in std_logic;
        tx : out std_logic;
        tx_dado : in byte_t;
        tx_valido : in std_logic;
        tx_pronto : out std_logic;
        rx_dado : out byte_t;
        rx_valido, rx_erro : out std_logic
    );
end entity;

architecture rtl of uart_8n1 is
    constant CICLOS_BIT : positive := (CLOCK_HZ + BAUD / 2) / BAUD;
    signal tx_bits : std_logic_vector(9 downto 0) := (others => '1');
    signal tx_restantes : natural range 0 to 10 := 0;
    signal tx_contagem : natural range 0 to CICLOS_BIT - 1 := 0;

    type estado_rx_t is (ocioso, inicio, dados, parada);
    signal estado_rx : estado_rx_t := ocioso;
    signal rx_meta, rx_sync : std_logic := '1';
    signal rx_bits : byte_t := (others => '0');
    signal rx_indice : natural range 0 to 7 := 0;
    signal rx_contagem : natural range 0 to CICLOS_BIT - 1 := 0;

    attribute async_reg : string;
    attribute async_reg of rx_meta, rx_sync : signal is "true";
begin
    assert CICLOS_BIT >= 8 report "clock insuficiente para a UART" severity failure;
    assert abs(real(CICLOS_BIT) * real(BAUD) / real(CLOCK_HZ) - 1.0) <= 0.02
        report "erro do divisor UART acima de 2%" severity failure;

    tx <= '1' when reset = '1' else tx_bits(0);
    tx_pronto <= '1' when tx_restantes = 0 and reset = '0' else '0';

    process (clk)
    begin
        if rising_edge(clk) then
            if reset = '1' then
                tx_bits <= (others => '1');
                tx_restantes <= 0;
                tx_contagem <= 0;
            elsif tx_restantes = 0 then
                if tx_valido = '1' then
                    tx_bits <= '1' & tx_dado & '0';
                    tx_restantes <= 10;
                    tx_contagem <= CICLOS_BIT - 1;
                end if;
            elsif tx_contagem = 0 then
                tx_bits <= '1' & tx_bits(9 downto 1);
                tx_restantes <= tx_restantes - 1;
                tx_contagem <= CICLOS_BIT - 1;
            else
                tx_contagem <= tx_contagem - 1;
            end if;
        end if;
    end process;

    process (clk)
    begin
        if rising_edge(clk) then
            rx_meta <= rx;
            rx_sync <= rx_meta;
            rx_valido <= '0';
            rx_erro <= '0';
            if reset = '1' then
                estado_rx <= ocioso;
                rx_dado <= (others => '0');
                rx_contagem <= 0;
                rx_indice <= 0;
            elsif rx_contagem /= 0 then
                rx_contagem <= rx_contagem - 1;
            else
                case estado_rx is
                    when ocioso =>
                        if rx_sync = '0' then
                            estado_rx <= inicio;
                            rx_contagem <= CICLOS_BIT / 2 - 1;
                        end if;
                    when inicio =>
                        if rx_sync = '0' then
                            estado_rx <= dados;
                            rx_indice <= 0;
                            rx_contagem <= CICLOS_BIT - 1;
                        else
                            estado_rx <= ocioso;
                        end if;
                    when dados =>
                        rx_bits(rx_indice) <= rx_sync;
                        rx_contagem <= CICLOS_BIT - 1;
                        if rx_indice = 7 then
                            estado_rx <= parada;
                        else
                            rx_indice <= rx_indice + 1;
                        end if;
                    when parada =>
                        estado_rx <= ocioso;
                        if rx_sync = '1' then
                            rx_dado <= rx_bits;
                            rx_valido <= '1';
                        else
                            rx_erro <= '1';
                        end if;
                end case;
            end if;
        end if;
    end process;
end architecture;
