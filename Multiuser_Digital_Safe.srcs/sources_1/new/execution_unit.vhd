library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.NUMERIC_STD.ALL;

entity eu is
    Port (
        -- System clock
        CLK           : in  std_logic;
        -- Keypad
        ROW           : in  std_logic_vector(3 downto 0);
        COL           : out std_logic_vector(3 downto 0);
        -- Raw button inputs (debounced internally)
        BTN_OK_RAW    : in  std_logic;
        BTN_DOWN_RAW  : in  std_logic;
        BTN_CLEAR_RAW : in  std_logic;
        BTN_LEFT_RAW  : in  std_logic;
        BTN_RIGHT_RAW : in  std_logic;
        -- 7-segment display
        SSD_SEG       : out std_logic_vector(6 downto 0);
        SSD_AN        : out std_logic_vector(4 downto 0);
        -- CU → EU: control signals
        LOAD_D_EN     : in  std_logic;
        INC_DIGIT     : in  std_logic;
        CLEAR_DIGITS  : in  std_logic;
        INC_IDX       : in  std_logic;
        DEC_IDX       : in  std_logic;
        RESET_IDX     : in  std_logic;
        WE            : in  std_logic;
        ERASE_SLOT    : in  std_logic;
        MASTER_RESET  : in  std_logic;
        TIMEOUT_START : in  std_logic;
        ALARM_START   : in  std_logic;
        ACCESS_START  : in  std_logic;
        INC_ERROR     : in  std_logic;
        RESET_ERROR   : in  std_logic;
        DISP_MODE     : in  std_logic_vector(2 downto 0);
        -- EU → CU: debounced button pulses
        BTN_OK        : out std_logic;
        BTN_DOWN      : out std_logic;
        BTN_CLEAR     : out std_logic;
        BTN_LEFT      : out std_logic;
        BTN_RIGHT     : out std_logic;
        -- EU → CU: status flags
        KEY_VALID     : out std_logic;
        MASTER_MATCH  : out std_logic;
        USER_MATCH    : out std_logic;
        SLOT_EMPTY    : out std_logic;
        FULL          : out std_logic;
        IS_ADMIN_SLOT : out std_logic;
        MAX_ERRORS    : out std_logic;
        T_TIMEOUT     : out std_logic;
        T_ALARM       : out std_logic;
        T_ACCESS      : out std_logic;
        ERROR_COUN : out std_logic_vector(1 downto 0)
    );
end eu;

architecture Structural of eu is

    component clk_divider is
        Port ( CLK: in std_logic; RST: in std_logic;
               CLK_1kHz: out std_logic; TICK_1Hz: out std_logic );
    end component;

    component keypad_scanner is
        Port ( CLK: in std_logic; RST: in std_logic;
               ROW: in  std_logic_vector(3 downto 0);
               COL: out std_logic_vector(3 downto 0);
               KEY_DATA:  out std_logic_vector(3 downto 0);
               KEY_VALID: out std_logic );
    end component;

    component btn_press is
        Port ( CLK: in std_logic; BTN: in std_logic; PULSE: out std_logic );
    end component;

    component digit_register is
        Port ( CLK: in std_logic; RST: in std_logic;
               KEY_DATA: in  std_logic_vector(3 downto 0);
               LOAD:  in  std_logic;
               CLEAR: in  std_logic;
               D:     out std_logic_vector(3 downto 0) );
    end component;

    component digit_pos_counter is
        Port ( CLK: in std_logic; RST: in std_logic;
               INC_DIGIT:    in  std_logic;
               CLEAR_DIGITS: in  std_logic;
               ADMIN_MODE:   in  std_logic;
               DIGIT_POS:    out std_logic_vector(2 downto 0);
               FULL:         out std_logic );
    end component;

    component user_index_counter is
        Port ( CLK: in std_logic; RST: in std_logic;
               INC_IDX:       in  std_logic;
               DEC_IDX:       in  std_logic;
               RESET_IDX:     in  std_logic;
               CURRENT_IDX:   out std_logic_vector(2 downto 0);
               IS_ADMIN_SLOT: out std_logic );
    end component;

    component timeout_timer is
        Port ( CLK: in std_logic; RST: in std_logic;
               TICK_1Hz:  in  std_logic;
               START:     in  std_logic;
               STOP:      in  std_logic;
               T_TIMEOUT: out std_logic );
    end component;

    component alarm_timer is
        Port ( CLK: in std_logic; RST: in std_logic;
               TICK_1Hz: in  std_logic;
               START:    in  std_logic;
               ALARM:    out std_logic );
    end component;

    component access_timer is
        Port ( CLK: in std_logic; RST: in std_logic;
               TICK_1Hz: in  std_logic;
               START:    in  std_logic;
               T_ACCESS: out std_logic );
    end component;

    component error_counter is
        Port ( CLK: in std_logic; RST: in std_logic;
               CURRENT_IDX: in std_logic_vector(2 downto 0);
               INC_ERROR:   in  std_logic;
               RESET_ERROR: in  std_logic;
               MAX_ERRORS:  out std_logic;
               ERROR_COUN : out std_logic_vector(1 downto 0));
    end component;

    component ram_block is
        Port ( CLK:          in  std_logic;
               MASTER_RESET: in  std_logic;
               ERASE_SLOT:   in  std_logic;
               CURRENT_IDX:  in  std_logic_vector(2 downto 0);
               D_BUS:        in  std_logic_vector(15 downto 0);
               WE:           in  std_logic;
               USER_MATCH:   out std_logic;
               SLOT_EMPTY:   out std_logic );
    end component;

    component master_code_comparator is
        Port ( D_BUS:        in  std_logic_vector(19 downto 0);
               MASTER_MATCH: out std_logic );
    end component;

    component ssd_controller is
        Port ( CLK_1kHz:    in  std_logic;
               RST:         in  std_logic;
               CURRENT_IDX: in  std_logic_vector(2 downto 0);
               DISP_MODE:   in  std_logic_vector(2 downto 0);
               D_BUS:       in  std_logic_vector(19 downto 0);
               BLANK_MASK:  in  std_logic_vector(4 downto 0);
               IS_ADMIN_SLOT : in std_logic;
               SSD_SEG:     out std_logic_vector(6 downto 0);
               SSD_AN:      out std_logic_vector(4 downto 0) );
    end component;

    -- Clock signals
    signal clk_1khz    : std_logic;
    signal tick_1hz    : std_logic;

    -- Keypad
    signal key_data    : std_logic_vector(3 downto 0);

    -- Index counter
    signal current_idx : std_logic_vector(2 downto 0);
    signal is_admin    : std_logic;

    -- Digit position counter
    signal digit_pos   : std_logic_vector(2 downto 0);
    signal full_int    : std_logic;

    -- Digit register outputs
    signal d1, d2, d3, d4, d5 : std_logic_vector(3 downto 0);

    -- LOAD_D one-hot decoded and gated
    signal load_d        : std_logic_vector(4 downto 0);
    signal load_d_gated  : std_logic_vector(4 downto 0);

    -- Data buses
    signal d_bus_16 : std_logic_vector(15 downto 0);
    signal d_bus_20 : std_logic_vector(19 downto 0);

    -- BLANK_MASK
    signal blank_mask : std_logic_vector(4 downto 0);

begin

    -- ----------------------------------------------------------------
    -- Clock divider
    -- ----------------------------------------------------------------
    U_CLK: clk_divider port map (
        CLK      => CLK, RST => '0',
        CLK_1kHz => clk_1khz,
        TICK_1Hz => tick_1hz
    );

    -- ----------------------------------------------------------------
    -- Keypad scanner
    -- ----------------------------------------------------------------
    U_KB: keypad_scanner port map (
        CLK       => CLK, RST => '0',
        ROW       => ROW, COL => COL,
        KEY_DATA  => key_data,
        KEY_VALID => KEY_VALID
    );

    -- ----------------------------------------------------------------
    -- Button debouncers
    -- ----------------------------------------------------------------
    U_OK:    btn_press port map (CLK => CLK, BTN => BTN_OK_RAW,    PULSE => BTN_OK);
    U_DOWN:  btn_press port map (CLK => CLK, BTN => BTN_DOWN_RAW,  PULSE => BTN_DOWN);
    U_CLEAR: btn_press port map (CLK => CLK, BTN => BTN_CLEAR_RAW, PULSE => BTN_CLEAR);
    U_LEFT:  btn_press port map (CLK => CLK, BTN => BTN_LEFT_RAW,  PULSE => BTN_LEFT);
    U_RIGHT: btn_press port map (CLK => CLK, BTN => BTN_RIGHT_RAW, PULSE => BTN_RIGHT);

    -- ----------------------------------------------------------------
    -- User index counter
    -- ----------------------------------------------------------------
    U_IDX: user_index_counter port map (
        CLK           => CLK, RST => '0',
        INC_IDX       => INC_IDX,
        DEC_IDX       => DEC_IDX,
        RESET_IDX     => RESET_IDX,
        CURRENT_IDX   => current_idx,
        IS_ADMIN_SLOT => is_admin
    );
    IS_ADMIN_SLOT <= is_admin;

    -- ----------------------------------------------------------------
    -- Digit position counter
    -- ADMIN_MODE connects directly to IS_ADMIN_SLOT from index counter
    -- ----------------------------------------------------------------
    U_DPOS: digit_pos_counter port map (
        CLK          => CLK, RST => '0',
        INC_DIGIT    => INC_DIGIT,
        CLEAR_DIGITS => CLEAR_DIGITS,
        ADMIN_MODE   => is_admin,
        DIGIT_POS    => digit_pos,
        FULL         => full_int
    );
    FULL <= full_int;

    -- ----------------------------------------------------------------
    -- LOAD_D one-hot decoder: maps DIGIT_POS to which register loads
    -- Gated by LOAD_D_EN from CU
    -- ----------------------------------------------------------------
    with digit_pos select
        load_d <= "00001" when "000",
                  "00010" when "001",
                  "00100" when "010",
                  "01000" when "011",
                  "10000" when "100",
                  "00000" when others;

    load_d_gated <= load_d when LOAD_D_EN = '1' else "00000";

    -- ----------------------------------------------------------------
    -- Digit registers (5 instances)
    -- D1 = first digit typed (rightmost), D5 = admin 5th digit (leftmost)
    -- ----------------------------------------------------------------
    U_D1: digit_register port map (
        CLK => CLK, RST => '0', KEY_DATA => key_data,
        LOAD => load_d_gated(0), CLEAR => CLEAR_DIGITS, D => d1
    );
    U_D2: digit_register port map (
        CLK => CLK, RST => '0', KEY_DATA => key_data,
        LOAD => load_d_gated(1), CLEAR => CLEAR_DIGITS, D => d2
    );
    U_D3: digit_register port map (
        CLK => CLK, RST => '0', KEY_DATA => key_data,
        LOAD => load_d_gated(2), CLEAR => CLEAR_DIGITS, D => d3
    );
    U_D4: digit_register port map (
        CLK => CLK, RST => '0', KEY_DATA => key_data,
        LOAD => load_d_gated(3), CLEAR => CLEAR_DIGITS, D => d4
    );
    U_D5: digit_register port map (
        CLK => CLK, RST => '0', KEY_DATA => key_data,
        LOAD => load_d_gated(4), CLEAR => CLEAR_DIGITS, D => d5
    );

    -- ----------------------------------------------------------------
    -- Data bus assembly
    -- D_BUS_20: D5(19:16) D4(15:12) D3(11:8) D2(7:4) D1(3:0)
    --   used by SSD controller and master code comparator
    -- D_BUS_16: D4(15:12) D3(11:8) D2(7:4) D1(3:0)
    --   used by RAM block (user passwords are 4 digits only)
    -- ----------------------------------------------------------------
    d_bus_20 <= d5 & d4 & d3 & d2 & d1;
    d_bus_16 <= d4 & d3 & d2 & d1;

    -- ----------------------------------------------------------------
    -- BLANK_MASK: bit i = '1' when digit (i+1) has been entered
    -- DIGIT_POS holds how many digits have been loaded so far
    -- ----------------------------------------------------------------
    blank_mask(0) <= '1' when unsigned(digit_pos) > 0 else '0';
    blank_mask(1) <= '1' when unsigned(digit_pos) > 1 else '0';
    blank_mask(2) <= '1' when unsigned(digit_pos) > 2 else '0';
    blank_mask(3) <= '1' when unsigned(digit_pos) > 3 else '0';
    blank_mask(4) <= '1' when unsigned(digit_pos) > 4 else '0';

    -- ----------------------------------------------------------------
    -- RAM block
    -- ----------------------------------------------------------------
    U_RAM: ram_block port map (
        CLK          => CLK,
        MASTER_RESET => MASTER_RESET,
        ERASE_SLOT   => ERASE_SLOT,
        CURRENT_IDX  => current_idx,
        D_BUS        => d_bus_16,
        WE           => WE,
        USER_MATCH   => USER_MATCH,
        SLOT_EMPTY   => SLOT_EMPTY
    );

    -- ----------------------------------------------------------------
    -- Master code comparator
    -- ----------------------------------------------------------------
    U_MCOMP: master_code_comparator port map (
        D_BUS        => d_bus_20,
        MASTER_MATCH => MASTER_MATCH
    );

    -- ----------------------------------------------------------------
    -- Timers
    -- STOP on timeout_timer tied to '0': the CU ignores T_TIMEOUT
    -- in states where it is irrelevant, so no explicit stop needed.
    -- ----------------------------------------------------------------
    U_TIMEOUT: timeout_timer port map (
        CLK       => CLK, RST => '0',
        TICK_1Hz  => tick_1hz,
        START     => TIMEOUT_START,
        STOP      => '0',
        T_TIMEOUT => T_TIMEOUT
    );

    U_ALARM: alarm_timer port map (
        CLK      => CLK, RST => '0',
        TICK_1Hz => tick_1hz,
        START    => ALARM_START,
        ALARM    => T_ALARM
    );

    U_ACCESS: access_timer port map (
        CLK      => CLK, RST => '0',
        TICK_1Hz => tick_1hz,
        START    => ACCESS_START,
        T_ACCESS => T_ACCESS
    );

    -- ----------------------------------------------------------------
    -- Error counter
    -- ----------------------------------------------------------------
    U_ERR: error_counter port map (
        CLK         => CLK, RST => '0',
        CURRENT_IDX => current_idx,
        INC_ERROR   => INC_ERROR,
        RESET_ERROR => RESET_ERROR,
        MAX_ERRORS  => MAX_ERRORS,
        ERROR_COUN => ERROR_COUN
    );

    -- ----------------------------------------------------------------
    -- SSD controller
    -- ----------------------------------------------------------------
    U_SSD: ssd_controller port map (
        CLK_1kHz    => clk_1khz,
        RST         => '0',
        CURRENT_IDX => current_idx,
        DISP_MODE   => DISP_MODE,
        D_BUS       => d_bus_20,
        BLANK_MASK  => blank_mask,
        IS_ADMIN_SLOT => is_admin,
        SSD_SEG     => SSD_SEG,
        SSD_AN      => SSD_AN
    );

end Structural;