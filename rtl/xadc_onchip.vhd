-- XADC im Default-Modus (nur interne Sensoren), Auslesen ueber DRP.
-- Werte 12 Bit: Temperatur, VCCINT, VCCAUX, VCCBRAM.
library ieee;
use ieee.std_logic_1164.all;
library unisim;
use unisim.vcomponents.all;

entity xadc_onchip is
  port (
    clk     : in  std_logic;
    temp    : out std_logic_vector(11 downto 0);
    vccint  : out std_logic_vector(11 downto 0);
    vccaux  : out std_logic_vector(11 downto 0);
    vccbram : out std_logic_vector(11 downto 0));
end entity;

architecture rtl of xadc_onchip is
  signal daddr : std_logic_vector(6 downto 0) := (others => '0');
  signal den   : std_logic := '0';
  signal drdy  : std_logic;
  signal do    : std_logic_vector(15 downto 0);
  signal sel   : integer range 0 to 3 := 0;
  signal busy  : std_logic := '0';
  signal tmo   : integer range 0 to 65535 := 0;
  signal r_t, r_i, r_a, r_b : std_logic_vector(11 downto 0) := (others => '0');
begin
  u_xadc : XADC
    generic map (
      INIT_40 => X"0000",
      INIT_41 => X"0F0F",    -- Default-Sequenz, Alarme aus
      INIT_42 => X"0400")    -- ADCCLK = DCLK / 4 = 12,5 MHz
    port map (
      DADDR => daddr, DCLK => clk, DEN => den, DI => X"0000", DWE => '0',
      DO => do, DRDY => drdy, RESET => '0',
      CONVST => '0', CONVSTCLK => '0',
      VP => '0', VN => '0', VAUXP => X"0000", VAUXN => X"0000",
      ALM => open, BUSY => open, CHANNEL => open, EOC => open, EOS => open,
      JTAGBUSY => open, JTAGLOCKED => open, JTAGMODIFIED => open,
      MUXADDR => open, OT => open);

  temp <= r_t; vccint <= r_i; vccaux <= r_a; vccbram <= r_b;

  process (clk)
  begin
    if rising_edge(clk) then
      den <= '0';
      if busy = '0' then
        case sel is
          when 0 => daddr <= "0000000";
          when 1 => daddr <= "0000001";
          when 2 => daddr <= "0000010";
          when others => daddr <= "0000110";
        end case;
        if tmo = 65535 then       -- etwa 760 Lesungen je Sekunde
          den <= '1'; busy <= '1'; tmo <= 0;
        else
          tmo <= tmo + 1;
        end if;
      elsif drdy = '1' then
        case sel is
          when 0 => r_t <= do(15 downto 4);
          when 1 => r_i <= do(15 downto 4);
          when 2 => r_a <= do(15 downto 4);
          when others => r_b <= do(15 downto 4);
        end case;
        busy <= '0';
        if sel = 3 then sel <= 0; else sel <= sel + 1; end if;
      elsif tmo = 65535 then      -- DRP antwortet nicht: neu versuchen
        busy <= '0'; tmo <= 0;
      else
        tmo <= tmo + 1;
      end if;
    end if;
  end process;
end architecture;
