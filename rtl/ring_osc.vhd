-- Ringoszillator: 1 NAND (Freigabe) + INV_STAGES Inverter, alles LUTs.
-- INV_STAGES muss gerade sein. Stufen gesamt = INV_STAGES + 1.
library ieee;
use ieee.std_logic_1164.all;
library unisim;
use unisim.vcomponents.all;

entity ring_osc is
  generic (INV_STAGES : positive := 12);
  port (
    en  : in  std_logic;
    osc : out std_logic);
end entity;

architecture rtl of ring_osc is
  signal chain : std_logic_vector(INV_STAGES downto 0);
  attribute DONT_TOUCH : string;
  attribute DONT_TOUCH of chain : signal is "true";
begin
  u_nand : LUT2
    generic map (INIT => X"7")
    port map (O => chain(0), I0 => en, I1 => chain(INV_STAGES));

  g_inv : for i in 1 to INV_STAGES generate
    attribute DONT_TOUCH of u_lut : label is "true";
  begin
    u_lut : LUT1
      generic map (INIT => "01")
      port map (O => chain(i), I0 => chain(i-1));
  end generate;

  osc <= chain(INV_STAGES);
end architecture;
