library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
use std.env.all;

entity tb_fechadura is
end entity;

architecture teste of tb_fechadura is
    signal id : std_logic_vector(11 downto 0) := (others => '0');
    signal conf, thresh, diff : std_logic_vector(3 downto 0) := (others => '0');
    signal par, valid_scan, btn_exit, tamper : std_logic := '0';
    signal door_closed : std_logic := '1';
    signal carry, id_ok, e_par, auth, unlock, alarm, par_err : std_logic;
    signal user_n : std_logic_vector(7 downto 0);
    signal seg : std_logic_vector(6 downto 0);
    type digitos is array (0 to 9) of natural;
    constant padrao : digitos := (126, 48, 109, 121, 51, 91, 31, 112, 127, 115);

    function bit_logico(valor : boolean) return std_logic is
    begin
        if valor then
            return '1';
        end if;
        return '0';
    end function;
begin
    dut: entity work.fechadura
        port map (id, conf, thresh, par, valid_scan, btn_exit, door_closed, tamper,
                  diff, carry, id_ok, e_par, auth, unlock, alarm, par_err, user_n, seg);

    process
        variable ones, user_expected, seg_expected, minterm : integer;
        variable bad_parity, allowed, a, b, p, t : boolean;
        constant trava_m : std_logic_vector(15 downto 0) := x"4440";
        constant alarme_m : std_logic_vector(15 downto 0) := x"AAAB";
        variable test_index : natural := 0;
    begin
        wait for 1 ns;
        assert unlock = '0' and alarm = '0' and seg = "0000000" and user_n = x"FF"
            report "Falha no repouso inicial" severity failure;
        for i in 0 to 4095 loop
            for c in 0 to 15 loop
                for threshold in 0 to 15 loop
                    for flags in 0 to 31 loop
                        id <= std_logic_vector(to_unsigned(i, 12));
                        conf <= std_logic_vector(to_unsigned(c, 4));
                        thresh <= std_logic_vector(to_unsigned(threshold, 4));
                        par <= bit_logico(flags mod 2 = 1);
                        valid_scan <= bit_logico((flags / 2) mod 2 = 1);
                        b := (flags / 4) mod 2 = 1;
                        p := (flags / 8) mod 2 = 1;
                        t := flags >= 16;
                        btn_exit <= bit_logico(b);
                        door_closed <= bit_logico(p);
                        tamper <= bit_logico(t);
                        wait for 1 ns;

                        ones := flags mod 2;
                        for bit_index in 0 to 11 loop
                            ones := ones + (i / (2 ** bit_index)) mod 2;
                        end loop;
                        bad_parity := ones mod 2 = 1;
                        allowed := i /= 0;
                        a := valid_scan = '1' and not bad_parity and allowed and c >= threshold;
                        minterm := 8 * boolean'pos(a) + 4 * boolean'pos(b)
                                 + 2 * boolean'pos(p) + boolean'pos(t);
                        user_expected := 255;
                        if a and i < 8 then
                            user_expected := 255 - 2 ** i;
                        end if;
                        seg_expected := 0;
                        if valid_scan = '1' and i <= 9 then
                            seg_expected := padrao(i);
                        end if;

                        assert unsigned(diff) = (c - threshold) mod 16 and carry = bit_logico(c >= threshold)
                            report "Subtrator, vetor " & natural'image(test_index) severity failure;
                        assert id_ok = bit_logico(allowed) and e_par = bit_logico(bad_parity)
                            and par_err = bit_logico(bad_parity and valid_scan = '1') and auth = bit_logico(a)
                            report "Autorizacao, vetor " & natural'image(test_index) severity failure;
                        assert unlock = trava_m(minterm) and alarm = alarme_m(minterm)
                            report "Trava/alarme, vetor " & natural'image(test_index) severity failure;
                        assert unsigned(user_n) = user_expected and unsigned(seg) = seg_expected
                            report "Display/LEDs, vetor " & natural'image(test_index) severity failure;
                        test_index := test_index + 1;
                    end loop;
                end loop;
            end loop;
        end loop;
        report natural'image(test_index) & " vetores verificados";
        finish;
    end process;
end architecture;
