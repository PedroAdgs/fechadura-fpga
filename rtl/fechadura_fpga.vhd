library ieee;
use ieee.std_logic_1164.all;
use work.ef01_pkg.all;

entity fechadura_fpga is
    generic (
        CLOCK_HZ : positive := 50_000_000;
        UART_BAUD : positive := 57_600;
        PARTIDA_MS : positive := 500;
        CONSULTA_MS : positive := 50;
        TIMEOUT_MS : positive := 2500;
        SILENCIO_MS : positive := 1;
        VALIDADE_MS : positive := 3000;
        PULSO_MS : positive := 1000;
        REARME_MS : positive := 250
    );
    port (
        clk, reset : in std_logic;
        leitor_rx : in std_logic;
        leitor_tx : out std_logic;
        -- Entradas lógicas já condicionadas, conforme docs/especificacao.md.
        btn_exit, door_closed, tamper : in std_logic;
        thresh : in std_logic_vector(3 downto 0);
        id : out std_logic_vector(11 downto 0);
        conf : out std_logic_vector(3 downto 0);
        valid_scan, falha_leitor, auth, unlock, alarm, coil_drive : out std_logic
    );
end entity;

architecture rtl of fechadura_fpga is
    constant CICLOS_MS : positive := CLOCK_HZ / 1000;
    signal reset_meta, reset_sync : std_logic := '1';
    signal entradas_prontas : std_logic_vector(2 downto 0) := (others => '0');
    signal btn_meta, btn_sync, porta_meta, porta_sync : std_logic := '0';
    signal tamper_meta, tamper_sync : std_logic := '1';
    signal thresh_meta, thresh_sync : std_logic_vector(3 downto 0) := (others => '1');

    signal tx_dado, rx_dado : byte_t;
    signal tx_valido, tx_pronto, rx_valido, rx_erro : std_logic;
    signal cmd : comando_t;
    signal capacidade : natural range 0 to 4095;
    signal ack : payload_ack_t;
    signal link_ativo, cmd_valido, cmd_pronto, ack_valido, falha_link : std_logic;
    signal par : std_logic;
    signal permissao, pedido, reset_janela : std_logic;

    attribute async_reg : string;
    attribute async_reg of reset_meta, reset_sync, btn_meta, btn_sync,
                           porta_meta, porta_sync, tamper_meta, tamper_sync,
                           thresh_meta, thresh_sync : signal is "true";
begin
    assert CLOCK_HZ mod 1000 = 0
        report "use uma frequência inteira em kHz para as temporizações em ms" severity failure;

    process (clk, reset)
    begin
        if reset = '1' then
            reset_meta <= '1';
            reset_sync <= '1';
        elsif rising_edge(clk) then
            reset_meta <= '0';
            reset_sync <= reset_meta;
        end if;
    end process;

    process (clk)
    begin
        if rising_edge(clk) then
            btn_meta <= btn_exit;
            btn_sync <= btn_meta;
            porta_meta <= door_closed;
            porta_sync <= porta_meta;
            tamper_meta <= tamper;
            tamper_sync <= tamper_meta;
            thresh_meta <= thresh;
            thresh_sync <= thresh_meta;
            if reset_sync = '1' then
                entradas_prontas <= (others => '0');
            else
                entradas_prontas <= entradas_prontas(1 downto 0) & '1';
            end if;
        end if;
    end process;

    uart : entity work.uart_8n1
        generic map (CLOCK_HZ => CLOCK_HZ, BAUD => UART_BAUD)
        port map (
            clk => clk, reset => reset_sync, rx => leitor_rx, tx => leitor_tx,
            tx_dado => tx_dado, tx_valido => tx_valido, tx_pronto => tx_pronto,
            rx_dado => rx_dado, rx_valido => rx_valido, rx_erro => rx_erro
        );

    protocolo : entity work.ef01_link
        generic map (
            TIMEOUT_CICLOS => TIMEOUT_MS * CICLOS_MS,
            SILENCIO_CICLOS => SILENCIO_MS * CICLOS_MS
        )
        port map (
            clk => clk, reset => reset_sync, habilitado => link_ativo,
            cmd_valido => cmd_valido, cmd => cmd, capacidade => capacidade,
            cmd_pronto => cmd_pronto, ack_valido => ack_valido, falha => falha_link, ack => ack,
            tx_dado => tx_dado, tx_valido => tx_valido, tx_pronto => tx_pronto,
            rx_dado => rx_dado, rx_valido => rx_valido, rx_erro => rx_erro
        );

    leitor : entity work.leitor_digital
        generic map (
            PARTIDA_CICLOS => PARTIDA_MS * CICLOS_MS,
            CONSULTA_CICLOS => CONSULTA_MS * CICLOS_MS,
            VALIDADE_CICLOS => VALIDADE_MS * CICLOS_MS
        )
        port map (
            clk => clk, reset => reset_sync, link_ativo => link_ativo,
            cmd_valido => cmd_valido, cmd => cmd, capacidade => capacidade,
            cmd_pronto => cmd_pronto, ack_valido => ack_valido, ack => ack, falha_link => falha_link,
            id => id, conf => conf, valid_scan => valid_scan, falha => falha_leitor
        );

    -- O barramento é interno. A proteção do transporte UART fica no decodificador EF01.
    par <= xor id;
    nucleo : entity work.fechadura
        port map (
            id => id, conf => conf, thresh => thresh_sync, par => par,
            valid_scan => valid_scan, btn_exit => btn_sync, door_closed => porta_sync,
            tamper => tamper_sync, auth => auth, unlock => unlock, alarm => alarm,
            diff => open, carry => open, id_ok => open, e_par => open,
            par_err => open, user_n => open, seg => open
        );

    pedido <= auth or btn_sync;
    permissao <= porta_sync and not tamper_sync;
    reset_janela <= reset_sync or not entradas_prontas(2);
    janela : entity work.janela_bobina
        generic map (PULSO_CICLOS => PULSO_MS * CICLOS_MS, REARME_CICLOS => REARME_MS * CICLOS_MS)
        port map (clk, reset_janela, pedido, permissao, coil_drive);
end architecture;
