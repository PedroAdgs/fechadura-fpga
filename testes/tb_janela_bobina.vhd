library ieee;
use ieee.std_logic_1164.all;
use std.env.finish;

entity tb_janela_bobina is
end entity;

architecture teste of tb_janela_bobina is
    signal clk, pedido : std_logic := '0';
    signal reset, permissao : std_logic := '1';
    signal coil_drive : std_logic;
begin
    clk <= not clk after 5 ns;
    dut : entity work.janela_bobina
        generic map (PULSO_CICLOS => 4, REARME_CICLOS => 3)
        port map (clk, reset, pedido, permissao, coil_drive);

    process
        procedure ciclos(n : positive; esperado : std_logic; caso : string) is
        begin
            for i in 1 to n loop
                wait until rising_edge(clk);
                wait for 1 ns;
                assert coil_drive = esperado report caso severity failure;
            end loop;
        end procedure;
    begin
        pedido <= '1';
        ciclos(2, '0', "pedido durante reset");
        reset <= '0';
        ciclos(5, '0', "pedido retido na partida");
        pedido <= '0';
        ciclos(3, '0', "rearme");
        pedido <= '1';
        ciclos(4, '1', "duracao exata");
        ciclos(7, '0', "corte com pedido mantido");

        pedido <= '0';
        ciclos(2, '0', "repouso menor que o rearme");
        pedido <= '1';
        ciclos(5, '0', "pedido precoce nao rearma");
        pedido <= '0';
        ciclos(3, '0', "repouso de rearme");
        pedido <= '1';
        ciclos(1, '1', "segundo pulso");
        permissao <= '0';
        wait for 1 ns;
        assert coil_drive = '0' report "cancelamento antes do proximo clock" severity failure;
        ciclos(1, '0', "veto reconhecido");
        permissao <= '1';
        ciclos(5, '0', "retirar veto nao repete pulso");

        pedido <= '0';
        ciclos(3, '0', "rearme apos veto");
        pedido <= '1';
        ciclos(1, '1', "liberacao apos novo pedido");
        reset <= '1';
        wait for 1 ns;
        assert coil_drive = '0' report "reset cortou o pulso" severity failure;
        ciclos(1, '0', "reset em acionamento");
        reset <= '0';
        ciclos(5, '0', "reset nao rearma com pedido retido");
        report "Janela: pulso, corte, veto, rearme e reset verificados";
        finish;
    end process;
end architecture;
