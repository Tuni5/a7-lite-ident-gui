library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
use std.textio.all;

entity tb_ident is end entity;

architecture sim of tb_ident is
  constant CPB : positive := 8;
  constant TBIT : time := 20 ns * CPB;
  signal clk : std_logic := '0';
  signal rx, tx : std_logic := '1';
  signal key_n : std_logic_vector(1 downto 0) := "11";
  signal led_n : std_logic_vector(1 downto 0);
  signal done : boolean := false;

  procedure send(signal l : out std_logic; c : character) is
    variable v : std_logic_vector(7 downto 0) := std_logic_vector(to_unsigned(character'pos(c), 8));
  begin
    l <= '0'; wait for TBIT;
    for i in 0 to 7 loop l <= v(i); wait for TBIT; end loop;
    l <= '1'; wait for TBIT;
  end procedure;
begin
  clk <= not clk after 10 ns when not done else '0';

  dut : entity work.a7lite_ident
    generic map (CLKS_PER_BIT => CPB, GATE_BITS => 10, INV_STAGES => 12)
    port map (clk50 => clk, uart_rx => rx, uart_tx => tx, key_n => key_n, led_n => led_n);

  process
    variable ln : line;
    variable v  : std_logic_vector(7 downto 0);
    variable s  : string(1 to 120);
    variable n  : integer;
  begin
    wait for 7 ms;                 -- XADC braucht 4 x 1,3 ms; Oszillatoren je etwa 21 us
    for pass in 1 to 2 loop
      if pass = 2 then key_n <= "10"; wait for 1 us; end if;
      send(rx, 'x');               -- unbekanntes Zeichen: keine Antwort erwartet
      send(rx, '?');
      n := 0;
      loop
        wait until tx = '0' for 5 ms;
        assert tx = '0' report "keine Antwort" severity failure;
        wait for TBIT * 3 / 2;
        for i in 0 to 7 loop v(i) := tx; wait for TBIT; end loop;
        assert tx = '1' report "Stoppbit fehlt" severity failure;
        exit when v = X"0A";
        if v /= X"0D" then n := n + 1; s(n) := character'val(to_integer(unsigned(v))); end if;
      end loop;
      write(ln, s(1 to n)); writeline(output, ln);
    end loop;
    done <= true;
    wait;
  end process;
end architecture;
