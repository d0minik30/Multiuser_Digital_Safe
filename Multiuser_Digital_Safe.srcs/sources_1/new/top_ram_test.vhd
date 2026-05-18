library IEEE;
use IEEE.STD_LOGIC_1164.ALL;

entity top_ram_test is
    Port (
        CLK     : in  std_logic;                        -- 100 MHz
        CLEAR   : in  std_logic;                        -- BTNU, level
        SAVE    : in  std_logic;                        -- BTNC, edge-detected
        DEC_BTN : in  std_logic;                        -- BTNL, edge-detected
        INC_BTN : in  std_logic;                        -- BTNR, edge-detected
        M_RESET : in  std_logic;                        -- SW15, level (master reset)
        ROW     : in  std_logic_vector(3 downto 0);     -- PMOD JA[7..10]
        COL     : out std_logic_vector(3 downto 0);     -- PMOD JA[1..4]
        SSD_SEG : out std_logic_vector(6 downto 0);
        SSD_AN  : out std_logic_vector(7 downto 0);
        LED     : out std_logic_vector(4 downto 0)
    );
end top_ram_test;

architecture Behavioral of top_ram_test is
    signal clk_1khz   : std_logic;
    signal tick_1hz   : std_logic;

    signal key_data   : std_logic_vector(3 downto 0);
    signal key_valid  : std_logic;

    signal digit_pos  : std_logic_vector(1 downto 0);
    signal full       : std_logic;
    signal load_d     : std_logic_vector(3 downto 0);

    signal d1, d2, d3, d4 : std_logic_vector(3 downto 0);
    signal d_bus       : std_logic_vector(15 downto 0);

    signal blank_mask  : std_logic_vector(3 downto 0);
    signal an4         : std_logic_vector(3 downto 0);

    signal current_idx : std_logic_vector(2 downto 0);

    signal inc_pulse   : std_logic;
    signal dec_pulse   : std_logic;
    signal save_pulse  : std_logic;

    signal user_match  : std_logic;
    signal slot_empty  : std_logic;
begin

    -- Clock divider
    u_clk : entity work.clk_divider
        port map (
            CLK      => CLK,
            RST      => M_RESET,
            CLK_1kHz => clk_1khz,
            TICK_1Hz => tick_1hz
        );

    -- Keypad scanner
    u_kbd : entity work.keypad_scanner
        port map (
            CLK       => CLK,
            RST       => M_RESET,
            ROW       => ROW,
            COL       => COL,
            KEY_DATA  => key_data,
            KEY_VALID => key_valid
        );

    -- Digit position counter
    u_pos : entity work.digit_pos_counter
        port map (
            CLK          => CLK,
            RST          => M_RESET,
            INC_DIGIT    => key_valid,
            CLEAR_DIGITS => CLEAR,
            DIGIT_POS    => digit_pos,
            FULL         => full
        );

    -- LOAD_D one-hot, gated by key_valid and not full
    load_d <= "0001" when (digit_pos = "00" and key_valid = '1' and full = '0') else
              "0010" when (digit_pos = "01" and key_valid = '1' and full = '0') else
              "0100" when (digit_pos = "10" and key_valid = '1' and full = '0') else
              "1000" when (digit_pos = "11" and key_valid = '1' and full = '0') else
              "0000";

    -- Four digit registers
    u_r1 : entity work.digit_register
        port map (CLK => CLK, RST => M_RESET, KEY_DATA => key_data,
                  LOAD => load_d(0), CLEAR => CLEAR, D => d1);
    u_r2 : entity work.digit_register
        port map (CLK => CLK, RST => M_RESET, KEY_DATA => key_data,
                  LOAD => load_d(1), CLEAR => CLEAR, D => d2);
    u_r3 : entity work.digit_register
        port map (CLK => CLK, RST => M_RESET, KEY_DATA => key_data,
                  LOAD => load_d(2), CLEAR => CLEAR, D => d3);
    u_r4 : entity work.digit_register
        port map (CLK => CLK, RST => M_RESET, KEY_DATA => key_data,
                  LOAD => load_d(3), CLEAR => CLEAR, D => d4);

    -- Left-to-right fill on D_BUS
    d_bus <= d1 & d2 & d3 & d4;

    blank_mask <= "1111" when full = '1' else
                  "1110" when digit_pos = "11" else
                  "1100" when digit_pos = "10" else
                  "1000" when digit_pos = "01" else
                  "0000";

    -- Button debouncers + edge detectors
    u_inc : entity work.btn_press
        port map (CLK => CLK, BTN => INC_BTN, PULSE => inc_pulse);
    u_dec : entity work.btn_press
        port map (CLK => CLK, BTN => DEC_BTN, PULSE => dec_pulse);
    u_sav : entity work.btn_press
        port map (CLK => CLK, BTN => SAVE,    PULSE => save_pulse);

    -- User index counter (5 users, wraps 0..4)
    u_idx : entity work.user_index_counter
        port map (
            CLK         => CLK,
            RST         => M_RESET,
            INC_IDX     => inc_pulse,
            DEC_IDX     => dec_pulse,
            RESET_IDX   => '0',
            CURRENT_IDX => current_idx
        );

    -- RAM block
    u_ram : entity work.ram_block
        port map (
            CLK          => CLK,
            MASTER_RESET => M_RESET,
            CURRENT_IDX  => current_idx,
            D_BUS        => d_bus,
            WE           => save_pulse,
            USER_MATCH   => user_match,
            SLOT_EMPTY   => slot_empty
        );

    -- SSD controller
    u_ssd : entity work.ssd_controller
        port map (
            CLK_1kHz   => clk_1khz,
            RST        => M_RESET,
            D_BUS      => d_bus,
            BLANK_MASK => blank_mask,
            SSD_SEG    => SSD_SEG,
            SSD_AN     => an4
        );

    -- Map 4 anodes to rightmost board digits; turn off the upper 4
    SSD_AN(3 downto 0) <= an4;
    SSD_AN(7 downto 4) <= "1111";

    -- LED indicators
    LED(0)          <= user_match;     -- match
    LED(1)          <= slot_empty;     -- current slot empty
    LED(4 downto 2) <= current_idx;    -- which user is selected

end Behavioral;