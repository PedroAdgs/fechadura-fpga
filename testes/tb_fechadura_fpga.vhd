library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
use std.env.finish;
use work.ef01_pkg.all;

entity tb_fechadura_fpga is
    generic (TESTAR_TANG_NANO_1K : boolean := false);
end entity;

architecture teste of tb_fechadura_fpga is
    function frequencia return positive is
    begin
        if TESTAR_TANG_NANO_1K then
            return 27_000_000;
        end if;
        return 2_000_000;
    end function;

    constant CLOCK_HZ : positive := frequencia;
    constant T_CLK : time := 1 sec / CLOCK_HZ;
    constant T_BIT : time := 17_361 ns;
    constant SIM_PULSO : time := 2 ms;
    constant SIM_VALID : time := 6 ms;
    signal clk : std_logic := '0';
    signal reset, sensor_tx, porta : std_logic := '1';
    signal sensor_rx, btn, tamper : std_logic := '0';
    signal id : std_logic_vector(11 downto 0);
    signal conf : std_logic_vector(3 downto 0);
    signal valido, falha, auth, unlock, alarm, coil : std_logic;
    signal pulsos : natural := 0;
begin
    clk <= not clk after T_CLK / 2;
    dut : entity work.fechadura_fpga
        generic map (
            CLOCK_HZ => CLOCK_HZ, PARTIDA_MS => 2, CONSULTA_MS => 1,
            TIMEOUT_MS => 15, VALIDADE_MS => 6, PULSO_MS => 2, REARME_MS => 1
        )
        port map (
            clk => clk, reset => reset, leitor_rx => sensor_tx, leitor_tx => sensor_rx,
            btn_exit => btn, door_closed => porta, tamper => tamper, thresh => x"9",
            id => id, conf => conf, valid_scan => valido, falha_leitor => falha,
            auth => auth, unlock => unlock, alarm => alarm, coil_drive => coil
        );

    placa : if TESTAR_TANG_NANO_1K generate
        signal placa_tx, placa_coil, placa_alarm, led_auth_n, led_falha_n : std_logic;
    begin
        tang : entity work.fechadura_tang_nano_1k
            generic map (
                PARTIDA_MS => 2, CONSULTA_MS => 1, TIMEOUT_MS => 15,
                VALIDADE_MS => 6, PULSO_MS => 2, REARME_MS => 1
            )
            port map (
                clk => clk, reset_n => not reset, leitor_rx => sensor_tx, leitor_tx => placa_tx,
                botao_n => not btn, reed_n => not porta, tamper => tamper, nt => not x"9",
                coil_drive => placa_coil, alarm => placa_alarm,
                led_auth_n => led_auth_n, led_falha_n => led_falha_n
            );

        process
        begin
            wait until falling_edge(clk);
            assert placa_tx = sensor_rx and placa_coil = coil and placa_alarm = alarm
                   and led_auth_n = not auth and led_falha_n = not falha
                report "interface da Tang Nano 1K divergiu do núcleo" severity failure;
        end process;
    end generate;

    process (coil)
    begin
        if rising_edge(coil) then
            pulsos <= pulsos + 1;
            assert unlock = '1' and reset = '0'
                report "pulso fora da autorizacao e das permissoes" severity failure;
        end if;
    end process;

    process
    begin
        wait for 350 ms;
        assert false report "teste de integracao excedeu prazo" severity failure;
    end process;

    process
        procedure transmite(dado : byte_t; stop_bit : std_logic := '1') is
        begin
            sensor_tx <= '0';
            wait for T_BIT;
            for i in 0 to 7 loop
                sensor_tx <= dado(i);
                wait for T_BIT;
            end loop;
            sensor_tx <= stop_bit;
            wait for T_BIT;
            sensor_tx <= '1';
        end procedure;

        procedure recebe(dado_esperado : byte_t) is
            variable dado : byte_t;
        begin
            wait until falling_edge(sensor_rx) for 20 ms;
            assert sensor_rx = '0' report "comando UART ausente" severity failure;
            wait for T_BIT + T_BIT / 2;
            for i in 0 to 7 loop
                dado(i) := sensor_rx;
                wait for T_BIT;
            end loop;
            assert sensor_rx = '1' report "stop bit do comando" severity failure;
            assert dado = dado_esperado
                report "comando: esperado " & to_hstring(dado_esperado)
                       & ", recebido " & to_hstring(dado) severity failure;
        end procedure;

        procedure comando(dados : bytes_t) is
            variable soma : natural := 1 + dados'length + 2;
        begin
            recebe(x"EF");
            recebe(x"01");
            for i in 1 to 4 loop
                recebe(x"FF");
            end loop;
            recebe(x"01");
            recebe(x"00");
            recebe(std_logic_vector(to_unsigned(dados'length + 2, 8)));
            for i in dados'range loop
                recebe(dados(i));
                soma := soma + to_integer(unsigned(dados(i)));
            end loop;
            recebe(std_logic_vector(to_unsigned(soma / 256, 8)));
            recebe(std_logic_vector(to_unsigned(soma mod 256, 8)));
        end procedure;

        procedure responde(
            dados : bytes_t;
            checksum_invalido : boolean := false;
            excedente : boolean := false;
            endereco_invalido : boolean := false
        ) is
            variable soma : natural := 7 + dados'length + 2;
        begin
            wait for 2 * T_BIT;
            transmite(x"EF");
            transmite(x"01");
            if endereco_invalido then
                transmite(x"FE");
            else
                transmite(x"FF");
            end if;
            for i in 1 to 3 loop
                transmite(x"FF");
            end loop;
            transmite(x"07");
            transmite(x"00");
            transmite(std_logic_vector(to_unsigned(dados'length + 2, 8)));
            for i in dados'range loop
                transmite(dados(i));
                soma := soma + to_integer(unsigned(dados(i)));
            end loop;
            transmite(std_logic_vector(to_unsigned(soma / 256, 8)));
            if checksum_invalido then
                soma := soma + 1;
            end if;
            transmite(std_logic_vector(to_unsigned(soma mod 256, 8)));
            if excedente then
                transmite(x"A5");
            end if;
        end procedure;

        procedure reinicia is
        begin
            reset <= '1';
            sensor_tx <= '1';
            wait for 20 us;
            assert coil = '0' and falha = '0' report "reset do prototipo" severity failure;
            reset <= '0';
        end procedure;

        procedure parametros(cap : natural) is
            variable dados : bytes_t(0 to 16) := (others => x"00");
        begin
            comando((0 => x"0F"));
            dados(5) := std_logic_vector(to_unsigned(cap / 256, 8));
            dados(6) := std_logic_vector(to_unsigned(cap mod 256, 8));
            dados(16) := x"06";
            responde(dados);
        end procedure;

        procedure busca_com(cap_busca : natural) is
        begin
            comando((0 => x"01"));
            responde((0 => x"02"));
            comando((0 => x"01"));
            responde((0 => x"00"));
            comando((x"02", x"01"));
            responde((0 => x"00"));
            comando((x"04", x"01", x"00", x"00",
                     std_logic_vector(to_unsigned(cap_busca / 256, 8)),
                     std_logic_vector(to_unsigned(cap_busca mod 256, 8))));
        end procedure;

        procedure espera_falha(caso : string) is
        begin
            if falha /= '1' then
                wait until falha = '1' for 20 ms;
            end if;
            assert falha = '1' and valido = '0' and auth = '0' and coil = '0'
                report caso severity failure;
            wait for 2 ms;
            assert falha = '1' and sensor_rx = '1' report "falha deve reter ate reset" severity failure;
        end procedure;

        variable inicio : time;
        variable total : natural;
    begin
        btn <= '1';
        reinicia;
        wait for 1100 us;
        assert pulsos = 0 report "botoeira retida na partida" severity failure;
        btn <= '0';
        parametros(5000);

        comando((0 => x"01"));
        responde((0 => x"00")); -- Dedo que estava presente ao iniciar.
        busca_com(4095);
        responde((x"00", x"0F", x"FE", x"01", x"00"));
        wait until coil = '1' for 2 ms;
        assert coil = '1' report "pulso biometrico" severity failure;
        inicio := now;
        wait for 1 us;
        assert valido = '1' and id = x"FFF" and conf = x"F" and auth = '1'
            report "publicacao do ID 4095 e normalizacao do score" severity failure;
        wait until coil = '0' for 3 ms;
        assert abs(now - inicio - SIM_PULSO) < T_CLK and unlock = '1'
            report "pulso deve expirar com pedido ainda presente" severity failure;
        wait until valido = '0' for SIM_VALID;
        assert valido = '0' and pulsos = 1 report "fim do quadro e ausencia de pulso repetido" severity failure;
        comando((0 => x"01"));
        responde((0 => x"00")); -- Mesmo dedo após a expiração.
        busca_com(4095);
        responde((x"00", x"00", x"00", x"00", x"80"));
        wait until valido = '1' for 2 ms;
        wait for 1 us;
        assert valido = '1' and id = x"001" and conf = x"8"
               and auth = '0' and coil = '0' and pulsos = 1
            report "ID 1 com pontuacao abaixo do limiar" severity failure;

        reinicia;
        parametros(162);
        busca_com(162);
        responde((x"09", x"00", x"00", x"00", x"00"));
        wait for 1400 us;
        assert valido = '0' and auth = '0' and falha = '0' and pulsos = 1
            report "busca sem correspondencia" severity failure;
        comando((0 => x"01"));
        responde((0 => x"00")); -- O dedo da busca anterior continua no leitor.
        busca_com(162);
        responde((x"00", x"00", x"A2", x"00", x"F0"));
        espera_falha("pagina fora da capacidade");

        reinicia;
        parametros(0);
        espera_falha("capacidade zero");

        reinicia;
        parametros(162);
        comando((0 => x"01"));
        responde((0 => x"02"), checksum_invalido => true);
        espera_falha("checksum incorreto");

        reinicia;
        parametros(162);
        comando((0 => x"01"));
        responde((0 => x"02"), excedente => true);
        espera_falha("byte extra imediatamente apos ACK");

        reinicia;
        parametros(162);
        comando((0 => x"01"));
        responde((0 => x"02"), endereco_invalido => true);
        espera_falha("endereco incorreto");

        reinicia;
        parametros(162);
        comando((0 => x"01"));
        responde((x"02", x"00"));
        espera_falha("tamanho incorreto do ACK");

        reinicia;
        parametros(162);
        comando((0 => x"01"));
        wait for 2 * T_BIT;
        transmite(x"EF", stop_bit => '0');
        espera_falha("erro de stop bit");

        reinicia;
        parametros(162);
        comando((0 => x"01"));
        wait for 2 * T_BIT;
        transmite(x"EF");
        transmite(x"01");
        espera_falha("timeout com ACK truncado");

        total := pulsos;
        porta <= '0';
        wait for 10 us;
        btn <= '1';
        wait for 200 us;
        porta <= '1';
        wait for 2 ms;
        assert pulsos = total and coil = '0' report "fechar a porta com pedido mantido" severity failure;
        btn <= '0';
        wait for 1100 us;
        btn <= '1';
        wait until coil = '1' for 10 us;
        assert coil = '1' and falha = '1' report "saida manual com leitor inibido" severity failure;
        tamper <= '1';
        wait for 2 us;
        assert coil = '0' and unlock = '0' and alarm = '1'
            report "tamper deve cortar o pulso" severity failure;
        tamper <= '0';
        wait for 2 ms;
        assert coil = '0' and pulsos = total + 1 report "tamper sem repeticao" severity failure;

        btn <= '0';
        wait for 1100 us;
        btn <= '1';
        wait until coil = '1' for 10 us;
        assert coil = '1' report "botoeira após rearme" severity failure;
        porta <= '0';
        wait for 2 us;
        assert coil = '0' and unlock = '0' report "reed deve cortar o pulso em curso" severity failure;
        porta <= '1';
        wait for 2 ms;
        assert coil = '0' and pulsos = total + 2 report "fechar a porta sem repetir pulso" severity failure;

        if TESTAR_TANG_NANO_1K then
            report "Tang Nano 1K: interface VHDL equivalente ao núcleo em 27 MHz";
        end if;
        report "Integracao UART: comandos EF01, fronteiras, temporizacao e falhas verificados";
        finish;
    end process;
end architecture;
