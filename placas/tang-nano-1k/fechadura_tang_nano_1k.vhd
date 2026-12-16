library ieee;
use ieee.std_logic_1164.all;

entity fechadura_tang_nano_1k is
    generic (
        PARTIDA_MS : positive := 500;
        CONSULTA_MS : positive := 50;
        TIMEOUT_MS : positive := 2500;
        VALIDADE_MS : positive := 3000;
        PULSO_MS : positive := 1000;
        REARME_MS : positive := 250
    );
    port (
        clk, reset_n : in std_logic;
        leitor_rx : in std_logic;
        leitor_tx : out std_logic;
        botao_n, reed_n, tamper : in std_logic;
        nt : in std_logic_vector(3 downto 0);
        coil_drive, alarm : out std_logic;
        led_auth_n, led_falha_n : out std_logic
    );
end entity;

architecture rtl of fechadura_tang_nano_1k is
    signal auth, falha_leitor : std_logic;
begin
    -- Os contatos fecham para GND. O tamper alto representa circuito aberto.
    controle : entity work.fechadura_fpga
        generic map (
            CLOCK_HZ => 27_000_000, PARTIDA_MS => PARTIDA_MS, CONSULTA_MS => CONSULTA_MS,
            TIMEOUT_MS => TIMEOUT_MS, VALIDADE_MS => VALIDADE_MS,
            PULSO_MS => PULSO_MS, REARME_MS => REARME_MS
        )
        port map (
            clk => clk, reset => not reset_n, leitor_rx => leitor_rx, leitor_tx => leitor_tx,
            btn_exit => not botao_n, door_closed => not reed_n, tamper => tamper,
            thresh => not nt, id => open, conf => open, valid_scan => open,
            falha_leitor => falha_leitor, auth => auth, unlock => open,
            alarm => alarm, coil_drive => coil_drive
        );

    led_auth_n <= not auth;
    led_falha_n <= not falha_leitor;
end architecture;
