-- tf-a7-lite-ident: Identitaets- und Geschwindigkeits-Check fuer das MicroPhase A7-Lite
-- Reines VHDL, keine CPU. Der PC fragt mit '?' (115200 8N1), das FPGA antwortet mit einer Zeile:
--   $ID1 <dna:15> <fuse_user:8> <temp:3> <vccint:3> <vccaux:3> <vccbram:3> <ro0:6> .. <ro5:6> <keys:1>
-- Alle Werte hexadezimal. keys: Bit0 = KEY1, Bit1 = KEY2 (1 = gedrueckt).
library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity a7lite_ident is
  generic (
    CLKS_PER_BIT : positive := 434;   -- 50 MHz / 115200
    GATE_BITS    : positive := 20;    -- Messfenster 2**20 Takte = 20,97 ms
    INV_STAGES   : positive := 12);
  port (
    clk50   : in  std_logic;
    uart_rx : in  std_logic;
    uart_tx : out std_logic;
    key_n   : in  std_logic_vector(1 downto 0);
    led_n   : out std_logic_vector(1 downto 0));
end entity;

architecture rtl of a7lite_ident is
  constant N_RO : positive := 6;
  constant TEMPLATE : string :=
    "$ID1 xxxxxxxxxxxxxxx xxxxxxxx xxx xxx xxx xxx " &
    "xxxxxx xxxxxx xxxxxx xxxxxx xxxxxx xxxxxx x" & CR & LF;
  constant N_NIB : positive := 15 + 8 + 12 + 6*N_RO + 1;   -- 72

  type ord_t is array (1 to TEMPLATE'length) of integer range 0 to N_NIB-1;
  function make_ord return ord_t is
    variable r : ord_t;
    variable k : integer := 0;
  begin
    for i in 1 to TEMPLATE'length loop
      if k < N_NIB then r(i) := k; else r(i) := N_NIB-1; end if;
      if TEMPLATE(i) = 'x' then k := k + 1; end if;
    end loop;
    return r;
  end function;
  constant ORD : ord_t := make_ord;

  function hexchar(n : std_logic_vector(3 downto 0)) return std_logic_vector is
    variable v : integer;
  begin
    v := to_integer(unsigned(n));
    if v < 10 then return std_logic_vector(to_unsigned(48 + v, 8));
    else return std_logic_vector(to_unsigned(55 + v, 8)); end if;
  end function;

  -- Messwerte
  signal dna       : std_logic_vector(56 downto 0);
  signal fuse      : std_logic_vector(31 downto 0);
  signal temp, vint, vaux, vbram : std_logic_vector(11 downto 0) := (others => '0');
  type cnt_arr is array (0 to N_RO-1) of std_logic_vector(23 downto 0);
  signal ro_cnt    : cnt_arr;
  signal ro_val    : cnt_arr := (others => (others => '0'));
  signal ro_en     : std_logic_vector(N_RO-1 downto 0) := (others => '0');
  signal ro_clr    : std_logic := '0';

  -- Ablauf Ringoszillatoren
  type mst_t is (M_CLR, M_RUN, M_SETTLE, M_LATCH);
  signal mst   : mst_t := M_CLR;
  signal msel  : integer range 0 to N_RO-1 := 0;
  signal mcnt  : unsigned(GATE_BITS downto 0) := (others => '0');

  -- UART
  signal rx_data, tx_data : std_logic_vector(7 downto 0);
  signal rx_valid, tx_start, tx_busy : std_logic;
  signal snap   : std_logic_vector(4*N_NIB-1 downto 0) := (others => '0');
  signal sidx   : integer range 0 to TEMPLATE'length := 0;   -- 0 = Ruhe
  signal key_s0, key_s1 : std_logic_vector(1 downto 0) := "11";

  -- LEDs
  signal beat  : unsigned(25 downto 0) := (others => '0');
  signal link  : unsigned(24 downto 0) := (others => '0');
begin
  ---------------------------------------------------------------------------
  u_dna : entity work.dna_read
    port map (clk => clk50, dna => dna, fuse => fuse, valid => open);

  u_xadc : entity work.xadc_onchip
    port map (clk => clk50, temp => temp, vccint => vint, vccaux => vaux, vccbram => vbram);

  g_ro : for i in 0 to N_RO-1 generate
    u_ro : entity work.ro_meas
      generic map (INV_STAGES => INV_STAGES)
      port map (en => ro_en(i), clr => ro_clr, count => ro_cnt(i));
  end generate;

  u_rx : entity work.uart_rx
    generic map (CLKS_PER_BIT => CLKS_PER_BIT)
    port map (clk => clk50, rxd => uart_rx, data => rx_data, valid => rx_valid);

  u_tx : entity work.uart_tx
    generic map (CLKS_PER_BIT => CLKS_PER_BIT)
    port map (clk => clk50, data => tx_data, start => tx_start, busy => tx_busy, txd => uart_tx);

  ---------------------------------------------------------------------------
  -- Ringoszillatoren nacheinander messen (immer nur einer laeuft)
  process (clk50)
  begin
    if rising_edge(clk50) then
      case mst is
        when M_CLR =>
          ro_clr <= '1'; ro_en <= (others => '0');
          mcnt <= mcnt + 1;
          if mcnt(4) = '1' then
            ro_clr <= '0'; mcnt <= (others => '0'); mst <= M_RUN;
          end if;
        when M_RUN =>
          if mcnt(GATE_BITS) = '1' then
            ro_en <= (others => '0'); mcnt <= (others => '0'); mst <= M_SETTLE;
          else
            ro_en(msel) <= '1';
            mcnt <= mcnt + 1;
          end if;
        when M_SETTLE =>
          mcnt <= mcnt + 1;
          if mcnt(4) = '1' then mst <= M_LATCH; end if;
        when M_LATCH =>
          ro_val(msel) <= ro_cnt(msel);
          if msel = N_RO-1 then msel <= 0; else msel <= msel + 1; end if;
          mcnt <= (others => '0'); mst <= M_CLR;
      end case;
    end if;
  end process;

  ---------------------------------------------------------------------------
  -- Antwort auf '?'
  process (clk50)
    variable c : character;
    variable o : integer range 0 to N_NIB-1;
  begin
    if rising_edge(clk50) then
      key_s0 <= key_n; key_s1 <= key_s0;
      tx_start <= '0';
      if link /= 0 then link <= link - 1; end if;

      if sidx = 0 then
        if rx_valid = '1' and rx_data = X"3F" then
          snap <= "000" & dna & fuse & temp & vint & vaux & vbram
                  & ro_val(0) & ro_val(1) & ro_val(2) & ro_val(3) & ro_val(4) & ro_val(5)
                  & "00" & not key_s1(1) & not key_s1(0);
          sidx <= 1;
          link <= (others => '1');
        end if;
      elsif tx_busy = '0' and tx_start = '0' then
        c := TEMPLATE(sidx);
        o := ORD(sidx);
        if c = 'x' then
          tx_data <= hexchar(snap(4*(N_NIB-1-o)+3 downto 4*(N_NIB-1-o)));
        else
          tx_data <= std_logic_vector(to_unsigned(character'pos(c), 8));
        end if;
        tx_start <= '1';
        if sidx = TEMPLATE'length then sidx <= 0; else sidx <= sidx + 1; end if;
      end if;
    end if;
  end process;

  ---------------------------------------------------------------------------
  -- LED1: Herzschlag etwa 0,75 Hz. LED2: leuchtet, solange der PC abfragt.
  process (clk50)
  begin
    if rising_edge(clk50) then
      beat <= beat + 1;
    end if;
  end process;
  led_n(0) <= not beat(25);
  led_n(1) <= '0' when link /= 0 else '1';
end architecture;
