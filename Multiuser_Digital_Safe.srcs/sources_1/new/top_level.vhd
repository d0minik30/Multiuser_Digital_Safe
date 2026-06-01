library IEEE;
use IEEE.STD_LOGIC_1164.ALL;

-- Top-level structural wrapper for the digital safe.
-- Target board: Nexys A7-100T (100 MHz oscillator).
-- Pin assignments must match the project XDC file.
--
-- Button mapping:
--   BTNC = OK      BTNL = LEFT (DEC_IDX)    BTNR = RIGHT (INC_IDX)
--   BTND = DOWN    BTNU = CLEAR
-- SW(15) = factory-reset safety switch (must be held with OK in S7).
-- 7-segment: we use the 5 rightmost displays (AN(4:0)).
--   AN(7:5) driven inactive ('1').
--   DP driven inactive ('1').
-- LEDs:
--   LED(0)  = LED_READY  (safe at idle, waiting for input)
--   LED(1)  = LED_UNLOCK (safe open, access granted)
--   LED(15) = LED_ALARM  (lockout / error)

entity top is
    Port (
        CLK  : in  std_logic;                      -- 100 MHz (E3)

        -- Keypad (PmodKYPD on JA)
        ROW  : in  std_logic_vector(3 downto 0);
        COL  : out std_logic_vector(3 downto 0);

        -- Pushbuttons
        BTNC : in  std_logic;                      -- OK
        BTND : in  std_logic;                      -- DOWN / escape
        BTNU : in  std_logic;                      -- CLEAR
        BTNL : in  std_logic;                      -- LEFT
        BTNR : in  std_logic;                      -- RIGHT

        -- Slide switches
        SW   : in  std_logic_vector(15 downto 0);  -- SW(15) = reset guard

        -- 7-segment display
        SEG  : out std_logic_vector(6 downto 0);   -- CA..CG, active low
        DP   : out std_logic;                      -- decimal point, always off
        AN   : out std_logic_vector(7 downto 0);   -- anodes, active low

        -- LEDs
        LED  : out std_logic_vector(15 downto 0)
    );
end top;

architecture Structural of top is

    component eu is
        Port (
            CLK           : in  std_logic;
            ROW           : in  std_logic_vector(3 downto 0);
            COL           : out std_logic_vector(3 downto 0);
            BTN_OK_RAW    : in  std_logic;
            BTN_DOWN_RAW  : in  std_logic;
            BTN_CLEAR_RAW : in  std_logic;
            BTN_LEFT_RAW  : in  std_logic;
            BTN_RIGHT_RAW : in  std_logic;
            SSD_SEG       : out std_logic_vector(6 downto 0);
            SSD_AN        : out std_logic_vector(4 downto 0);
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
            BTN_OK        : out std_logic;
            BTN_DOWN      : out std_logic;
            BTN_CLEAR     : out std_logic;
            BTN_LEFT      : out std_logic;
            BTN_RIGHT     : out std_logic;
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
            ERROR_COUN    : out std_logic_vector(1 downto 0)
        );
    end component;

    component control_unit is
        Port (
            CLK           : in  std_logic;
            BTN_OK        : in  std_logic;
            BTN_DOWN      : in  std_logic;
            BTN_CLEAR     : in  std_logic;
            BTN_LEFT      : in  std_logic;
            BTN_RIGHT     : in  std_logic;
            KEY_VALID     : in  std_logic;
            MASTER_MATCH  : in  std_logic;
            USER_MATCH    : in  std_logic;
            SLOT_EMPTY    : in  std_logic;
            FULL          : in  std_logic;
            IS_ADMIN_SLOT : in  std_logic;
            MAX_ERRORS    : in  std_logic;
            T_TIMEOUT     : in  std_logic;
            T_ALARM       : in  std_logic;
            T_ACCESS      : in  std_logic;
            SW15          : in  std_logic;
            LOAD_D_EN     : out std_logic;
            INC_DIGIT     : out std_logic;
            CLEAR_DIGITS  : out std_logic;
            INC_IDX       : out std_logic;
            DEC_IDX       : out std_logic;
            RESET_IDX     : out std_logic;
            WE            : out std_logic;
            ERASE_SLOT    : out std_logic;
            MASTER_RESET  : out std_logic;
            TIMEOUT_START : out std_logic;
            ALARM_START   : out std_logic;
            ACCESS_START  : out std_logic;
            INC_ERROR     : out std_logic;
            RESET_ERROR   : out std_logic;
            DISP_MODE     : out std_logic_vector(2 downto 0);
            LED_READY     : out std_logic;
            LED_UNLOCK    : out std_logic;
            LED_ALARM     : out std_logic
        );
    end component;

    -- ----------------------------------------------------------------
    -- CU → EU
    -- ----------------------------------------------------------------
    signal load_d_en_s    : std_logic;
    signal inc_digit_s    : std_logic;
    signal clear_digits_s : std_logic;
    signal inc_idx_s      : std_logic;
    signal dec_idx_s      : std_logic;
    signal reset_idx_s    : std_logic;
    signal we_s           : std_logic;
    signal erase_slot_s   : std_logic;
    signal master_reset_s : std_logic;
    signal timeout_start_s: std_logic;
    signal alarm_start_s  : std_logic;
    signal access_start_s : std_logic;
    signal inc_error_s    : std_logic;
    signal reset_error_s  : std_logic;
    signal disp_mode_s    : std_logic_vector(2 downto 0);

    -- ----------------------------------------------------------------
    -- EU → CU
    -- ----------------------------------------------------------------
    signal btn_ok_s       : std_logic;
    signal btn_down_s     : std_logic;
    signal btn_clear_s    : std_logic;
    signal btn_left_s     : std_logic;
    signal btn_right_s    : std_logic;
    signal key_valid_s    : std_logic;
    signal master_match_s : std_logic;
    signal user_match_s   : std_logic;
    signal slot_empty_s   : std_logic;
    signal full_s         : std_logic;
    signal is_admin_s     : std_logic;
    signal max_errors_s   : std_logic;
    signal t_timeout_s    : std_logic;
    signal t_alarm_s      : std_logic;
    signal t_access_s     : std_logic;
    signal error_coun_s : std_logic_vector(1 downto 0);

    -- ----------------------------------------------------------------
    -- CU LED outputs
    -- ----------------------------------------------------------------
    signal led_ready_s    : std_logic;
    signal led_unlock_s   : std_logic;
    signal led_alarm_s    : std_logic;
    
    signal led_err_15 : std_logic;
    signal led_err_14 : std_logic;
    signal led_err_13 : std_logic;
    signal show_error_leds : std_logic;
    
    signal error_anim_cnt   : integer range 0 to 9_999_999 := 0;
    signal error_anim_phase : integer range 0 to 2 := 0;


    -- ----------------------------------------------------------------
    -- SSD outputs from EU
    -- ----------------------------------------------------------------
    signal ssd_seg_s      : std_logic_vector(6 downto 0);
    signal ssd_an_s       : std_logic_vector(4 downto 0);

begin

    U_EU: eu port map (
        CLK           => CLK,
        ROW           => ROW,
        COL           => COL,
        BTN_OK_RAW    => BTNC,
        BTN_DOWN_RAW  => BTND,
        BTN_CLEAR_RAW => BTNU,
        BTN_LEFT_RAW  => BTNL,
        BTN_RIGHT_RAW => BTNR,
        SSD_SEG       => ssd_seg_s,
        SSD_AN        => ssd_an_s,
        LOAD_D_EN     => load_d_en_s,
        INC_DIGIT     => inc_digit_s,
        CLEAR_DIGITS  => clear_digits_s,
        INC_IDX       => inc_idx_s,
        DEC_IDX       => dec_idx_s,
        RESET_IDX     => reset_idx_s,
        WE            => we_s,
        ERASE_SLOT    => erase_slot_s,
        MASTER_RESET  => master_reset_s,
        TIMEOUT_START => timeout_start_s,
        ALARM_START   => alarm_start_s,
        ACCESS_START  => access_start_s,
        INC_ERROR     => inc_error_s,
        RESET_ERROR   => reset_error_s,
        DISP_MODE     => disp_mode_s,
        BTN_OK        => btn_ok_s,
        BTN_DOWN      => btn_down_s,
        BTN_CLEAR     => btn_clear_s,
        BTN_LEFT      => btn_left_s,
        BTN_RIGHT     => btn_right_s,
        KEY_VALID     => key_valid_s,
        MASTER_MATCH  => master_match_s,
        USER_MATCH    => user_match_s,
        SLOT_EMPTY    => slot_empty_s,
        FULL          => full_s,
        IS_ADMIN_SLOT => is_admin_s,
        MAX_ERRORS    => max_errors_s,
        T_TIMEOUT     => t_timeout_s,
        T_ALARM       => t_alarm_s,
        T_ACCESS      => t_access_s,
        ERROR_COUN => error_coun_s
    );

    U_CU: control_unit port map (
        CLK           => CLK,
        BTN_OK        => btn_ok_s,
        BTN_DOWN      => btn_down_s,
        BTN_CLEAR     => btn_clear_s,
        BTN_LEFT      => btn_left_s,
        BTN_RIGHT     => btn_right_s,
        KEY_VALID     => key_valid_s,
        MASTER_MATCH  => master_match_s,
        USER_MATCH    => user_match_s,
        SLOT_EMPTY    => slot_empty_s,
        FULL          => full_s,
        IS_ADMIN_SLOT => is_admin_s,
        MAX_ERRORS    => max_errors_s,
        T_TIMEOUT     => t_timeout_s,
        T_ALARM       => t_alarm_s,
        T_ACCESS      => t_access_s,
        SW15          => SW(15),
        LOAD_D_EN     => load_d_en_s,
        INC_DIGIT     => inc_digit_s,
        CLEAR_DIGITS  => clear_digits_s,
        INC_IDX       => inc_idx_s,
        DEC_IDX       => dec_idx_s,
        RESET_IDX     => reset_idx_s,
        WE            => we_s,
        ERASE_SLOT    => erase_slot_s,
        MASTER_RESET  => master_reset_s,
        TIMEOUT_START => timeout_start_s,
        ALARM_START   => alarm_start_s,
        ACCESS_START  => access_start_s,
        INC_ERROR     => inc_error_s,
        RESET_ERROR   => reset_error_s,
        DISP_MODE     => disp_mode_s,
        LED_READY     => led_ready_s,
        LED_UNLOCK    => led_unlock_s,
        LED_ALARM     => led_alarm_s
    );

    -- ----------------------------------------------------------------
    -- Board pin assignments
    -- 7-segment: use rightmost 5 displays (AN(4:0))
    -- AN(7:5) driven high (inactive). DP off.
    -- ----------------------------------------------------------------
    SEG            <= ssd_seg_s;
    DP             <= '1';
    AN(4 downto 0) <= ssd_an_s;
    AN(7 downto 5) <= "111";
    
    process(CLK)
    begin
        if rising_edge(CLK) then
            if show_error_leds = '1' and error_coun_s = "11" then
                if error_anim_cnt = 9_999_999 then
                    error_anim_cnt <= 0;
    
                    if error_anim_phase = 2 then
                        error_anim_phase <= 0;
                    else
                        error_anim_phase <= error_anim_phase + 1;
                    end if;
                else
                    error_anim_cnt <= error_anim_cnt + 1;
                end if;
            else
                error_anim_cnt   <= 0;
                error_anim_phase <= 0;
            end if;
        end if;
    end process;
    
    
    show_error_leds <= not led_ready_s;
    
    led_err_15 <= '1' when show_error_leds = '1' and error_coun_s = "01" else
              '1' when show_error_leds = '1' and error_coun_s = "10" else
              '1' when show_error_leds = '1' and error_coun_s = "11" and error_anim_phase = 0 else
              '0';

    led_err_14 <= '1' when show_error_leds = '1' and error_coun_s = "10" else
                  '1' when show_error_leds = '1' and error_coun_s = "11" and error_anim_phase = 1 else
                  '0';
    
    led_err_13 <= '1' when show_error_leds = '1' and error_coun_s = "11" and error_anim_phase = 2 else
                  '0';
    
    -- LEDs: remaining positions silent
    LED <= (0  => led_ready_s,
        1  => led_unlock_s,
        2  => (not slot_empty_s) and (not is_admin_s),
        13 => led_err_13,
        14 => led_err_14,
        15 => led_err_15,
        others => '0');

end Structural;