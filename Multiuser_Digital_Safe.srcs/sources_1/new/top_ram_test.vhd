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
        LED     : out std_logic_vector(7 downto 0)
    );
end top_ram_test;

architecture Behavioral of top_ram_test is
    signal max_err_d    : std_logic := '0';
    signal alarm_start  : std_logic;
    signal alarm_active : std_logic;

    signal save_pulse_g : std_logic;
    signal inc_pulse_g  : std_logic;
    signal dec_pulse_g  : std_logic;
    signal key_valid_g  : std_logic;

    signal user_match_reg   : std_logic := '0';
    signal master_match_reg : std_logic := '0';

    signal clk_1khz   : std_logic;
    signal tick_1hz   : std_logic;

    signal key_data   : std_logic_vector(3 downto 0);
    signal key_valid  : std_logic;

    signal digit_pos  : std_logic_vector(2 downto 0);
    signal full       : std_logic;
    signal load_d     : std_logic_vector(4 downto 0);

    signal d1, d2, d3, d4, d5 : std_logic_vector(3 downto 0);
    signal d_bus       : std_logic_vector(19 downto 0);

    signal blank_mask  : std_logic_vector(4 downto 0);
    signal an5         : std_logic_vector(4 downto 0);

    signal current_idx : std_logic_vector(2 downto 0);
    signal ram_idx     : std_logic_vector(2 downto 0);
    signal admin_mode  : std_logic;

    signal inc_pulse   : std_logic;
    signal dec_pulse   : std_logic;
    signal save_pulse  : std_logic;

    signal user_match   : std_logic;
    signal slot_empty   : std_logic;
    signal master_match : std_logic;
    signal max_errors   : std_logic;

    signal we_int    : std_logic;
    signal inc_err   : std_logic;
    signal reset_err : std_logic;
begin

    -- Admin slot is current_idx = 5. Used to switch digit_pos_counter
    -- to 5-digit mode and to suppress RAM access.
    admin_mode <= '1' when current_idx = "101" else '0';

    -- Edge detect on MAX_ERRORS to fire alarm START once on the rising edge
    process(CLK)
    begin
        if rising_edge(CLK) then
            max_err_d <= max_errors;
        end if;
    end process;
    alarm_start <= max_errors and not max_err_d;

    -- Latch match status on save_pulse so LEDs only update on BTNC press
    process(CLK)
    begin
        if rising_edge(CLK) then
            if M_RESET = '1' or CLEAR = '1' then
                user_match_reg   <= '0';
                master_match_reg <= '0';
            elsif save_pulse_g = '1' then
                user_match_reg   <= user_match;
                master_match_reg <= master_match;
            end if;
        end if;
    end process;

    u_alm : entity work.alarm_timer
        port map (
            CLK      => CLK,
            RST      => M_RESET,
            TICK_1Hz => tick_1hz,
            START    => alarm_start,
            ALARM    => alarm_active
        );

    u_clk : entity work.clk_divider
        port map (
            CLK      => CLK,
            RST      => M_RESET,
            CLK_1kHz => clk_1khz,
            TICK_1Hz => tick_1hz
        );

    u_kbd : entity work.keypad_scanner
        port map (
            CLK       => CLK,
            RST       => M_RESET,
            ROW       => ROW,
            COL       => COL,
            KEY_DATA  => key_data,
            KEY_VALID => key_valid
        );

    u_pos : entity work.digit_pos_counter
        port map (
            CLK          => CLK,
            RST          => M_RESET,
            INC_DIGIT    => key_valid_g,
            CLEAR_DIGITS => CLEAR,
            ADMIN_MODE   => admin_mode,
            DIGIT_POS    => digit_pos,
            FULL         => full
        );

    -- One-hot select of which digit register loads on this keypress.
    -- Position 4 (d5) is only used in admin mode.
    load_d <= "00001" when (digit_pos = "000" and key_valid_g = '1' and full = '0') else
              "00010" when (digit_pos = "001" and key_valid_g = '1' and full = '0') else
              "00100" when (digit_pos = "010" and key_valid_g = '1' and full = '0') else
              "01000" when (digit_pos = "011" and key_valid_g = '1' and full = '0') else
              "10000" when (digit_pos = "100" and key_valid_g = '1' and full = '0') else
              "00000";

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
    u_r5 : entity work.digit_register
        port map (CLK => CLK, RST => M_RESET, KEY_DATA => key_data,
                  LOAD => load_d(4), CLEAR => CLEAR, D => d5);

    -- d1 is leftmost on the display (first typed), d5 is rightmost.
    -- In user mode, d5 stays "0000" and gets blanked via blank_mask.
    d_bus <= d1 & d2 & d3 & d4 & d5;

    -- Number of digits typed = unsigned(digit_pos). Fill blank_mask
    -- left-to-right (bit 4 = leftmost AN4, bit 0 = rightmost AN0).
    with digit_pos select
        blank_mask <= "00000" when "000",
                      "10000" when "001",
                      "11000" when "010",
                      "11100" when "011",
                      "11110" when "100",
                      "11111" when "101",
                      "00000" when others;

    u_inc : entity work.btn_press
        port map (CLK => CLK, BTN => INC_BTN, PULSE => inc_pulse);
    u_dec : entity work.btn_press
        port map (CLK => CLK, BTN => DEC_BTN, PULSE => dec_pulse);
    u_sav : entity work.btn_press
        port map (CLK => CLK, BTN => SAVE,    PULSE => save_pulse);

    u_idx : entity work.user_index_counter
        port map (
            CLK         => CLK,
            RST         => M_RESET,
            INC_IDX     => inc_pulse_g,
            DEC_IDX     => dec_pulse_g,
            RESET_IDX   => '0',
            CURRENT_IDX => current_idx
        );

    -- Master comparator sees the full 20-bit input (5 hex digits).
    u_mc : entity work.master_code_comparator
        port map (
            D_BUS        => d_bus,
            MASTER_MATCH => master_match
        );

    -- RAM only knows about slots 0..4. When admin is selected, force
    -- the address to 0 so we never read or write out-of-bounds; we_int
    -- is also held low in admin mode so nothing actually happens to slot 0.
    ram_idx <= "000" when admin_mode = '1' else current_idx;

    -- BTNC behavior depends on slot state:
    --   empty user slot                         -> write the typed password
    --   typed pw matches stored or master code  -> correct entry, reset errors
    --   wrong pw on occupied user slot          -> increment error counter
    -- In admin mode, only the master code path matters; writes are blocked.
    we_int    <= save_pulse_g and slot_empty and not admin_mode;
    inc_err   <= save_pulse_g and (not slot_empty) and (not user_match) and (not master_match) and (not admin_mode);
    reset_err <= (save_pulse_g and (user_match or master_match)) or M_RESET;

    -- Alarm freeze: block user-driven actions while the alarm is active.
    -- CLEAR and M_RESET stay un-gated so the emergency exits still work.
    save_pulse_g <= save_pulse and not alarm_active;
    inc_pulse_g  <= inc_pulse  and not alarm_active;
    dec_pulse_g  <= dec_pulse  and not alarm_active;
    key_valid_g  <= key_valid  and not alarm_active;

    -- RAM stores 4-digit user passwords. Use d1..d4 (upper 16 bits of d_bus).
    u_ram : entity work.ram_block
        port map (
            CLK          => CLK,
            MASTER_RESET => M_RESET,
            CURRENT_IDX  => ram_idx,
            D_BUS        => d_bus(19 downto 4),
            WE           => we_int,
            USER_MATCH   => user_match,
            SLOT_EMPTY   => slot_empty
        );

    u_err : entity work.error_counter
        port map (
            CLK         => CLK,
            RST         => M_RESET,
            INC_ERROR   => inc_err,
            RESET_ERROR => reset_err,
            MAX_ERRORS  => max_errors
        );

    u_ssd : entity work.ssd_controller
        port map (
            CLK_1kHz   => clk_1khz,
            RST        => M_RESET,
            D_BUS      => d_bus,
            BLANK_MASK => blank_mask,
            SSD_SEG    => SSD_SEG,
            SSD_AN     => an5
        );

    -- Drive the 5 rightmost anodes; turn off the upper 3.
    SSD_AN(4 downto 0) <= an5;
    SSD_AN(7 downto 5) <= "111";

    LED(0)          <= user_match_reg;
    LED(1)          <= slot_empty;
    LED(4 downto 2) <= current_idx;
    LED(5)          <= master_match_reg;
    LED(6)          <= max_errors;
    LED(7)          <= alarm_active;

end Behavioral;