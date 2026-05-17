library IEEE;
use IEEE.STD_LOGIC_1164.ALL;

entity top_test_key_ssd is
    Port (
        CLK     : in  std_logic;
        RST     : in  std_logic;
        CLEAR   : in  std_logic;
        ROW     : in  std_logic_vector(3 downto 0);
        COL     : out std_logic_vector(3 downto 0);
        SSD_SEG : out std_logic_vector(6 downto 0);
        SSD_AN  : out std_logic_vector(7 downto 0)
    );
end top_test_key_ssd;

architecture Behavioral of top_test_key_ssd is
    signal clk_1khz  : std_logic;
    signal tick_1hz  : std_logic;

    signal key_data  : std_logic_vector(3 downto 0);
    signal key_valid : std_logic;

    signal digit_pos : std_logic_vector(1 downto 0);
    signal full      : std_logic;
    signal load_d    : std_logic_vector(3 downto 0);

    signal d1, d2, d3, d4 : std_logic_vector(3 downto 0);
    signal d_bus       : std_logic_vector(15 downto 0);
    signal blank_mask  : std_logic_vector(3 downto 0);
    signal an4         : std_logic_vector(3 downto 0);
begin

    u_clk : entity work.clk_divider
        port map (CLK => CLK, RST => RST,
                  CLK_1kHz => clk_1khz, TICK_1Hz => tick_1hz);

    u_kbd : entity work.keypad_scanner
        port map (CLK => CLK, RST => RST,
                  ROW => ROW, COL => COL,
                  KEY_DATA => key_data, KEY_VALID => key_valid);

    u_pos : entity work.digit_pos_counter
        port map (CLK => CLK, RST => RST,
                  INC_DIGIT => key_valid, CLEAR_DIGITS => CLEAR,
                  DIGIT_POS => digit_pos, FULL => full);

    -- LOAD_D one-hot, gated by key_valid and not full
    load_d <= "0001" when (digit_pos = "00" and key_valid = '1' and full = '0') else
              "0010" when (digit_pos = "01" and key_valid = '1' and full = '0') else
              "0100" when (digit_pos = "10" and key_valid = '1' and full = '0') else
              "1000" when (digit_pos = "11" and key_valid = '1' and full = '0') else
              "0000";

    u_r1 : entity work.digit_register
        port map (CLK => CLK, RST => RST, KEY_DATA => key_data,
                  LOAD => load_d(0), CLEAR => CLEAR, D => d1);
    u_r2 : entity work.digit_register
        port map (CLK => CLK, RST => RST, KEY_DATA => key_data,
                  LOAD => load_d(1), CLEAR => CLEAR, D => d2);
    u_r3 : entity work.digit_register
        port map (CLK => CLK, RST => RST, KEY_DATA => key_data,
                  LOAD => load_d(2), CLEAR => CLEAR, D => d3);
    u_r4 : entity work.digit_register
        port map (CLK => CLK, RST => RST, KEY_DATA => key_data,
                  LOAD => load_d(3), CLEAR => CLEAR, D => d4);

    -- LEFT-TO-RIGHT fill:
    -- d1 (first typed) goes leftmost  → D_BUS(15..12) → scan_pos "11" → AN3
    -- d4 (last typed)  goes rightmost → D_BUS( 3.. 0) → scan_pos "00" → AN0
    d_bus <= d1 & d2 & d3 & d4;

    -- BLANK_MASK indexed by scan_pos:
    --   scan_pos=00 (AN0, rightmost) = bit 0
    --   scan_pos=11 (AN3, leftmost)  = bit 3
    -- After N digits typed, the leftmost N positions are valid.
    blank_mask <= "1111" when full = '1' else
                  "1110" when digit_pos = "11" else
                  "1100" when digit_pos = "10" else
                  "1000" when digit_pos = "01" else
                  "0000";

    u_ssd : entity work.ssd_controller
        port map (CLK_1kHz => clk_1khz, RST => RST,
                  D_BUS => d_bus, BLANK_MASK => blank_mask,
                  SSD_SEG => SSD_SEG, SSD_AN => an4);

    SSD_AN(3 downto 0) <= an4;
    SSD_AN(7 downto 4) <= "1111";

end Behavioral;