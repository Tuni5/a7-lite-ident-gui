-- Liest die 57-Bit-Device-DNA (DNA_PORT) und FUSE_USER (EFUSE_USR).
-- dna(56) ist das zuerst ausgegebene Bit.
library ieee;
use ieee.std_logic_1164.all;
library unisim;
use unisim.vcomponents.all;

entity dna_read is
  port (
    clk   : in  std_logic;
    dna   : out std_logic_vector(56 downto 0);
    fuse  : out std_logic_vector(31 downto 0);
    valid : out std_logic);
end entity;

architecture rtl of dna_read is
  type st_t is (S_WAIT, S_READ, S_SHIFT, S_DONE);
  signal st      : st_t := S_WAIT;
  signal wcnt    : integer range 0 to 255 := 0;
  signal n       : integer range 0 to 57 := 0;
  signal rd, shf : std_logic := '0';
  signal dout    : std_logic;
  signal reg     : std_logic_vector(56 downto 0) := (others => '0');
begin
  u_dna : DNA_PORT
    port map (DOUT => dout, CLK => clk, DIN => '0', READ => rd, SHIFT => shf);

  u_fuse : EFUSE_USR
    port map (EFUSEUSR => fuse);

  dna   <= reg;
  valid <= '1' when st = S_DONE else '0';

  process (clk)
  begin
    if rising_edge(clk) then
      rd <= '0'; shf <= '0';
      case st is
        when S_WAIT =>
          if wcnt = 255 then st <= S_READ; rd <= '1'; else wcnt <= wcnt + 1; end if;
        when S_READ =>            -- READ liegt jetzt an, wird mit der naechsten Flanke uebernommen
          st <= S_SHIFT; n <= 0;
        when S_SHIFT =>           -- abwechselnd: Bit uebernehmen, dann schieben
          if shf = '0' and n < 57 then
            reg <= reg(55 downto 0) & dout;
            n   <= n + 1;
            shf <= '1';
          elsif shf = '0' then
            st <= S_DONE;
          end if;
        when S_DONE => null;
      end case;
    end if;
  end process;
end architecture;
