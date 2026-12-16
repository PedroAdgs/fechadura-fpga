library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

package ef01_pkg is
    subtype byte_t is std_logic_vector(7 downto 0);
    type bytes_t is array (natural range <>) of byte_t;
    type comando_t is (le_parametros, captura, converte_imagem, busca);
    subtype payload_ack_t is bytes_t(0 to 16);
    subtype checksum_t is unsigned(15 downto 0);
    constant CABECALHO : bytes_t(0 to 5) := (x"EF", x"01", others => x"FF");

    type pacote_comando_t is record
        bytes : bytes_t(0 to 16);
        tamanho : natural range 12 to 17;
    end record;

    function tamanho_payload(cmd : comando_t) return positive;
    function inteiro16(alto, baixo : byte_t) return natural;
    function pacote_comando(cmd : comando_t; capacidade : natural) return pacote_comando_t;
end package;

package body ef01_pkg is
    function tamanho_payload(cmd : comando_t) return positive is
    begin
        case cmd is
            when le_parametros => return 17;
            when captura | converte_imagem => return 1;
            when busca => return 5;
        end case;
    end function;

    function inteiro16(alto, baixo : byte_t) return natural is
    begin
        return 256 * to_integer(unsigned(alto)) + to_integer(unsigned(baixo));
    end function;

    function pacote_comando(cmd : comando_t; capacidade : natural) return pacote_comando_t is
        variable pacote : pacote_comando_t := (bytes => (others => x"00"), tamanho => 12);
        variable dados : bytes_t(0 to 5) := (others => x"00");
        variable quantidade : positive range 1 to 6 := 1;
        variable soma : checksum_t;
        variable capacidade_bits : unsigned(15 downto 0);
    begin
        case cmd is
            when le_parametros =>
                dados(0) := x"0F";
            when captura =>
                dados(0) := x"01";
            when converte_imagem =>
                dados(0 to 1) := (x"02", x"01");
                quantidade := 2;
            when busca =>
                capacidade_bits := to_unsigned(capacidade, 16);
                dados := (x"04", x"01", x"00", x"00",
                          std_logic_vector(capacidade_bits(15 downto 8)),
                          std_logic_vector(capacidade_bits(7 downto 0)));
                quantidade := 6;
        end case;
        pacote.bytes(0 to 5) := CABECALHO;
        pacote.bytes(6) := x"01";
        pacote.bytes(8) := std_logic_vector(to_unsigned(quantidade + 2, 8));
        soma := to_unsigned(quantidade + 3, soma'length);
        for i in dados'range loop
            if i < quantidade then
                pacote.bytes(9 + i) := dados(i);
                soma := soma + unsigned(dados(i));
            end if;
        end loop;
        pacote.bytes(9 + quantidade) := std_logic_vector(soma(15 downto 8));
        pacote.bytes(10 + quantidade) := std_logic_vector(soma(7 downto 0));
        pacote.tamanho := 11 + quantidade;
        return pacote;
    end function;
end package body;
