-- Ring oscillator with a counter in the oscillator domain.
-- Sequence from outside: clr = 1, clr = 0, en = 1 for the measuring window, en = 0,
-- wait briefly, read count (it stands still then).
library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity ro_meas is
  generic (INV_STAGES : positive := 12);
  port (
    en    : in  std_logic;
    clr   : in  std_logic;
    count : out std_logic_vector(23 downto 0));
end entity;

architecture rtl of ro_meas is
  signal osc : std_logic;
  signal c   : unsigned(23 downto 0) := (others => '0');
begin
  u_osc : entity work.ring_osc
    generic map (INV_STAGES => INV_STAGES)
    port map (en => en, osc => osc);

  process (osc, clr)
  begin
    if clr = '1' then
      c <= (others => '0');
    elsif rising_edge(osc) then
      c <= c + 1;
    end if;
  end process;
  count <= std_logic_vector(c);
end architecture;
