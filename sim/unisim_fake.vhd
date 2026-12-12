-- Ersatz fuer die Xilinx-Bibliothek "unisim", nur fuer die GHDL-Simulation.
library ieee;
use ieee.std_logic_1164.all;
package vcomponents is
  component DNA_PORT
    generic (SIM_DNA_VALUE : bit_vector(56 downto 0) := (others => '0'));
    port (DOUT : out std_ulogic; CLK, DIN, READ, SHIFT : in std_ulogic);
  end component;
  component EFUSE_USR
    generic (SIM_EFUSE_VALUE : bit_vector(31 downto 0) := X"00000000");
    port (EFUSEUSR : out std_logic_vector(31 downto 0));
  end component;
  component LUT1
    generic (INIT : bit_vector := X"0");
    port (O : out std_ulogic; I0 : in std_ulogic);
  end component;
  component LUT2
    generic (INIT : bit_vector := X"0");
    port (O : out std_ulogic; I0, I1 : in std_ulogic);
  end component;
  component XADC
    generic (INIT_40, INIT_41, INIT_42 : bit_vector(15 downto 0) := X"0000");
    port (
      ALM : out std_logic_vector(7 downto 0); BUSY : out std_ulogic;
      CHANNEL : out std_logic_vector(4 downto 0);
      DO : out std_logic_vector(15 downto 0); DRDY, EOC, EOS : out std_ulogic;
      JTAGBUSY, JTAGLOCKED, JTAGMODIFIED : out std_ulogic;
      MUXADDR : out std_logic_vector(4 downto 0); OT : out std_ulogic;
      CONVST, CONVSTCLK : in std_ulogic;
      DADDR : in std_logic_vector(6 downto 0); DCLK, DEN : in std_ulogic;
      DI : in std_logic_vector(15 downto 0); DWE, RESET : in std_ulogic;
      VAUXN, VAUXP : in std_logic_vector(15 downto 0); VN, VP : in std_ulogic);
  end component;
end package;

library ieee; use ieee.std_logic_1164.all;
entity DNA_PORT is
  generic (SIM_DNA_VALUE : bit_vector(56 downto 0) := (others => '0'));
  port (DOUT : out std_ulogic; CLK, DIN, READ, SHIFT : in std_ulogic);
end entity;
architecture sim of DNA_PORT is
  -- Testwert 0x12345678 9ABCDE5 (57 Bit): oberstes Bit zuerst
  constant V : std_logic_vector(56 downto 0) := "0" & X"A5C3F0123456B7";
  signal r : std_logic_vector(56 downto 0) := (others => '0');
begin
  DOUT <= r(56);
  process (CLK) begin
    if rising_edge(CLK) then
      if READ = '1' then r <= V;
      elsif SHIFT = '1' then r <= r(55 downto 0) & DIN; end if;
    end if;
  end process;
end architecture;

library ieee; use ieee.std_logic_1164.all;
entity EFUSE_USR is
  generic (SIM_EFUSE_VALUE : bit_vector(31 downto 0) := X"00000000");
  port (EFUSEUSR : out std_logic_vector(31 downto 0));
end entity;
architecture sim of EFUSE_USR is begin
  EFUSEUSR <= X"00C0FFEE";
end architecture;

library ieee; use ieee.std_logic_1164.all;
entity LUT1 is
  generic (INIT : bit_vector := X"0");
  port (O : out std_ulogic; I0 : in std_ulogic);
end entity;
architecture sim of LUT1 is begin
  O <= '0' after 400 ps when I0 = '1' else '1' after 400 ps;   -- INIT "01": Inverter
end architecture;

library ieee; use ieee.std_logic_1164.all;
entity LUT2 is
  generic (INIT : bit_vector := X"0");
  port (O : out std_ulogic; I0, I1 : in std_ulogic);
end entity;
architecture sim of LUT2 is begin
  O <= '0' after 400 ps when (I0 = '1' and I1 = '1') else '1' after 400 ps;   -- INIT 7: NAND
end architecture;

library ieee; use ieee.std_logic_1164.all;
entity XADC is
  generic (INIT_40, INIT_41, INIT_42 : bit_vector(15 downto 0) := X"0000");
  port (
    ALM : out std_logic_vector(7 downto 0); BUSY : out std_ulogic;
    CHANNEL : out std_logic_vector(4 downto 0);
    DO : out std_logic_vector(15 downto 0); DRDY, EOC, EOS : out std_ulogic;
    JTAGBUSY, JTAGLOCKED, JTAGMODIFIED : out std_ulogic;
    MUXADDR : out std_logic_vector(4 downto 0); OT : out std_ulogic;
    CONVST, CONVSTCLK : in std_ulogic;
    DADDR : in std_logic_vector(6 downto 0); DCLK, DEN : in std_ulogic;
    DI : in std_logic_vector(15 downto 0); DWE, RESET : in std_ulogic;
    VAUXN, VAUXP : in std_logic_vector(15 downto 0); VN, VP : in std_ulogic);
end entity;
architecture sim of XADC is
  signal d1, d2 : std_ulogic := '0';
  signal a : std_logic_vector(6 downto 0);
begin
  process (DCLK) begin
    if rising_edge(DCLK) then
      d1 <= DEN; d2 <= d1; DRDY <= d2;
      if DEN = '1' then a <= DADDR; end if;
      if d2 = '1' then
        case a is
          when "0000000" => DO <= X"9C60";   -- 0x9C6 = 34,7 C
          when "0000001" => DO <= X"5550";   -- 1,000 V
          when "0000010" => DO <= X"99A0";   -- 1,800 V
          when "0000110" => DO <= X"5540";
          when others    => DO <= X"FFFF";
        end case;
      end if;
    end if;
  end process;
end architecture;
