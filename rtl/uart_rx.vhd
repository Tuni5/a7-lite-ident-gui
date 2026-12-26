-- UART receiver 8N1, samples at mid-bit
library ieee;
use ieee.std_logic_1164.all;

entity uart_rx is
  generic (CLKS_PER_BIT : positive := 434);
  port (
    clk   : in  std_logic;
    rxd   : in  std_logic;
    data  : out std_logic_vector(7 downto 0);
    valid : out std_logic);
end entity;

architecture rtl of uart_rx is
  signal s0, s1 : std_logic := '1';
  signal cnt    : integer range 0 to CLKS_PER_BIT-1 := 0;
  signal bits   : integer range 0 to 9 := 0;
  signal run    : std_logic := '0';
  signal sh     : std_logic_vector(7 downto 0) := (others => '0');
begin
  data <= sh;
  process (clk)
  begin
    if rising_edge(clk) then
      s0 <= rxd; s1 <= s0;
      valid <= '0';
      if run = '0' then
        if s1 = '0' then
          run  <= '1';
          cnt  <= CLKS_PER_BIT/2;
          bits <= 0;
        end if;
      elsif cnt = CLKS_PER_BIT-1 then
        cnt <= 0;
        if bits = 0 then              -- middle of the start bit
          if s1 = '0' then bits <= 1; else run <= '0'; end if;
        elsif bits = 9 then           -- stop bit
          run <= '0';
          if s1 = '1' then valid <= '1'; end if;
        else
          sh   <= s1 & sh(7 downto 1);
          bits <= bits + 1;
        end if;
      else
        cnt <= cnt + 1;
      end if;
    end if;
  end process;
end architecture;
