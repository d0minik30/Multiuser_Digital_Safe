library IEEE;
use IEEE.STD_LOGIC_1164.ALL;

-- DISP_MODE encoding (must match ssd_controller):
--   "000" ENTRY    digit echo with BLANK_MASK
--   "001" USE_N    U S E - n
--   "010" OPEN     o P E n -
--   "011" ERR      - - E r r
--   "100" PASS_N   P A S S n
--   "101" RESET    r E S E t
--   "110" CHG_P    C H G - P
--   "111" blank


entity control_unit is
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
end control_unit;

architecture Behavioral of control_unit is

    type state_t is (
        S1_IDX_SEL,
        S1_5_CHECK_SLOT,

        S2_CODE_ENTRY,
        S2_5_CODE_ENTRY,
        S2A_ADMIN_ENTRY,

        S3_CHECK,
        S2_WE,

        S4_ACCESS,
        S4_FAIL,
        S4_ERR_CHECK,
        S5_ALARM,

        S6_MASTER_MENU,
        S7_MASTER_RESET,
        S8_MASTER_CHG_SEL,
        S9_MASTER_CHG_ENTRY,
        S9_WE,
        S9_ERASE_PASSWORD
    );

    signal current_state : state_t := S1_IDX_SEL;
    signal next_state    : state_t;

    -- '0' = CHG P, '1' = rESEt
    signal menu_sel      : std_logic := '0';
    signal menu_sel_next : std_logic;

begin

    process(CLK)
    begin
        if rising_edge(CLK) then
            current_state <= next_state;
            menu_sel      <= menu_sel_next;
        end if;
    end process;

    process(current_state, menu_sel,
            BTN_OK, BTN_DOWN, BTN_CLEAR, BTN_LEFT, BTN_RIGHT,
            KEY_VALID, MASTER_MATCH, USER_MATCH, SLOT_EMPTY, FULL,
            IS_ADMIN_SLOT, MAX_ERRORS, T_TIMEOUT, T_ALARM, T_ACCESS, SW15)
    begin
        next_state    <= current_state;
        menu_sel_next <= menu_sel;

        LOAD_D_EN     <= '0';
        INC_DIGIT     <= '0';
        CLEAR_DIGITS  <= '0';

        INC_IDX       <= '0';
        DEC_IDX       <= '0';
        RESET_IDX     <= '0';

        WE            <= '0';
        ERASE_SLOT    <= '0';
        MASTER_RESET  <= '0';

        TIMEOUT_START <= '0';
        ALARM_START   <= '0';
        ACCESS_START  <= '0';

        INC_ERROR     <= '0';
        RESET_ERROR   <= '0';

        DISP_MODE     <= "111";

        LED_READY     <= '0';
        LED_UNLOCK    <= '0';
        LED_ALARM     <= '0';

        case current_state is

            when S1_IDX_SEL =>
                DISP_MODE    <= "001";
                LED_READY    <= '1';
                CLEAR_DIGITS <= '1';

                if BTN_RIGHT = '1' then
                    INC_IDX <= '1';

                elsif BTN_LEFT = '1' then
                    DEC_IDX <= '1';

                elsif BTN_OK = '1' then
                    CLEAR_DIGITS  <= '0';
                    TIMEOUT_START <= '1';

                    if IS_ADMIN_SLOT = '1' then
                        next_state <= S2A_ADMIN_ENTRY;
                    else
                        next_state <= S1_5_CHECK_SLOT;
                    end if;
                end if;

            when S1_5_CHECK_SLOT =>
                DISP_MODE    <= "001";
                CLEAR_DIGITS <= '1';

                if SLOT_EMPTY = '1' then
                    next_state <= S2_CODE_ENTRY;
                else
                    next_state <= S2_5_CODE_ENTRY;
                end if;

            when S2_CODE_ENTRY =>
                DISP_MODE <= "000";

                if BTN_DOWN = '1' or T_TIMEOUT = '1' then
                    RESET_IDX  <= '1';
                    next_state <= S1_IDX_SEL;

                elsif BTN_CLEAR = '1' then
                    CLEAR_DIGITS  <= '1';
                    TIMEOUT_START <= '1';

                elsif KEY_VALID = '1' and FULL = '0' then
                    LOAD_D_EN     <= '1';
                    INC_DIGIT     <= '1';
                    TIMEOUT_START <= '1';

                elsif BTN_OK = '1' and FULL = '1' then
                    next_state <= S2_WE;
                end if;

            when S2_5_CODE_ENTRY =>
                DISP_MODE <= "000";

                if BTN_DOWN = '1' or T_TIMEOUT = '1' then
                    RESET_IDX  <= '1';
                    next_state <= S1_IDX_SEL;

                elsif BTN_CLEAR = '1' then
                    CLEAR_DIGITS  <= '1';
                    TIMEOUT_START <= '1';

                elsif KEY_VALID = '1' and FULL = '0' then
                    LOAD_D_EN     <= '1';
                    INC_DIGIT     <= '1';
                    TIMEOUT_START <= '1';

                elsif BTN_OK = '1' and FULL = '1' then
                    next_state <= S3_CHECK;
                end if;

            when S2A_ADMIN_ENTRY =>
                DISP_MODE <= "000";

                if BTN_DOWN = '1' or T_TIMEOUT = '1' then
                    RESET_IDX  <= '1';
                    next_state <= S1_IDX_SEL;

                elsif BTN_CLEAR = '1' then
                    CLEAR_DIGITS  <= '1';
                    TIMEOUT_START <= '1';

                elsif KEY_VALID = '1' and FULL = '0' then
                    LOAD_D_EN     <= '1';
                    INC_DIGIT     <= '1';
                    TIMEOUT_START <= '1';

                elsif BTN_OK = '1' then
                    if FULL = '1' and MASTER_MATCH = '1' then
                        ACCESS_START  <= '1';
                        menu_sel_next <= '0';
                        next_state    <= S6_MASTER_MENU;
                    else
                        RESET_IDX  <= '1';
                        next_state <= S1_IDX_SEL;
                    end if;
                end if;

            when S3_CHECK =>
                DISP_MODE <= "000";

                if USER_MATCH = '1' then
                    RESET_ERROR  <= '1';
                    ACCESS_START <= '1';
                    next_state   <= S4_ACCESS;
                else
                    next_state <= S4_FAIL;
                end if;

            when S2_WE =>
                WE         <= '1';
                next_state <= S1_IDX_SEL;

            when S4_ACCESS =>
                DISP_MODE  <= "010";
                LED_UNLOCK <= '1';

                -- Current access_timer keeps T_ACCESS high while running.
                if BTN_DOWN = '1' or T_ACCESS = '0' then
                    RESET_IDX  <= '1';
                    next_state <= S1_IDX_SEL;
                end if;

            when S4_FAIL =>
                DISP_MODE <= "011";
                LED_ALARM <= '1';
                INC_ERROR <= '1';
                next_state <= S4_ERR_CHECK;
            
            when S4_ERR_CHECK =>
                DISP_MODE <= "011";
                LED_ALARM <= '1';
            
                if MAX_ERRORS = '1' then
                    ALARM_START <= '1';
                    next_state <= S5_ALARM;
                else
                    CLEAR_DIGITS <= '1';
                    TIMEOUT_START <= '1';
                    next_state <= S2_5_CODE_ENTRY;
                end if;

            when S5_ALARM =>
                DISP_MODE <= "011";
                LED_ALARM <= '1';

                -- Current alarm_timer keeps T_ALARM high while running.
                if T_ALARM = '0' then
                    RESET_ERROR  <= '1';
                    CLEAR_DIGITS <= '1';
                    next_state   <= S1_IDX_SEL;
                end if;

            when S6_MASTER_MENU =>
                LED_UNLOCK <= '1';

                if menu_sel = '0' then
                    DISP_MODE <= "110";
                else
                    DISP_MODE <= "101";
                end if;

                if BTN_DOWN = '1' or T_ACCESS = '0' then
                    RESET_IDX  <= '1';
                    next_state <= S1_IDX_SEL;

                elsif BTN_OK = '1' then
                    if menu_sel = '1' then
                        next_state <= S7_MASTER_RESET;
                    else
                        RESET_IDX     <= '1';
                        CLEAR_DIGITS  <= '1';
                        next_state    <= S8_MASTER_CHG_SEL;
                    end if;

                elsif BTN_RIGHT = '1' or BTN_LEFT = '1' then
                    menu_sel_next <= not menu_sel;
                    ACCESS_START <= '1';
                end if;
                

            when S7_MASTER_RESET =>
                DISP_MODE  <= "101";
                LED_UNLOCK <= '1';

                if T_ACCESS = '0' then
                    RESET_IDX  <= '1';
                    next_state <= S1_IDX_SEL;

                elsif BTN_DOWN = '1' then
                    next_state <= S6_MASTER_MENU;

                elsif SW15 = '1' and BTN_OK = '1' then
                    MASTER_RESET <= '1';
                    RESET_ERROR  <= '1';
                    RESET_IDX    <= '1';
                    next_state   <= S1_IDX_SEL;
                end if;

            when S8_MASTER_CHG_SEL =>
                DISP_MODE    <= "001";
                LED_UNLOCK   <= '1';
                CLEAR_DIGITS <= '1';

                if T_ACCESS = '0' then
                    RESET_IDX  <= '1';
                    next_state <= S1_IDX_SEL;

                elsif IS_ADMIN_SLOT = '1' then
                    RESET_IDX <= '1';

                elsif BTN_RIGHT = '1' then
                    INC_IDX <= '1';
                    ACCESS_START <= '1';

                elsif BTN_LEFT = '1' then
                    DEC_IDX <= '1';
                    ACCESS_START <= '1';

                elsif BTN_DOWN = '1' then
                    ACCESS_START <= '1';
                    next_state <= S9_ERASE_PASSWORD;

                elsif BTN_OK = '1' then
                    ACCESS_START <= '1';
                    next_state <= S9_MASTER_CHG_ENTRY;
                end if;


            when S9_MASTER_CHG_ENTRY =>
                DISP_MODE  <= "000";
                LED_UNLOCK <= '1';

                if T_ACCESS = '0' then
                    RESET_IDX  <= '1';
                    next_state <= S1_IDX_SEL;

                elsif BTN_DOWN = '1' then
                    CLEAR_DIGITS <= '1';
                    ACCESS_START <= '1';
                    next_state <= S8_MASTER_CHG_SEL;

                elsif BTN_CLEAR = '1' then
                    CLEAR_DIGITS <= '1';
                    ACCESS_START <= '1';

                elsif KEY_VALID = '1' and FULL = '0' then
                    LOAD_D_EN <= '1';
                    INC_DIGIT <= '1';
                    ACCESS_START <= '1';

                elsif BTN_OK = '1' and FULL = '1' then
                    next_state <= S9_WE;
                    ACCESS_START <= '1';
                end if;

            when S9_WE =>
                WE         <= '1';
                RESET_IDX  <= '1';
                RESET_ERROR  <= '1';
                next_state <= S1_IDX_SEL;

            when S9_ERASE_PASSWORD =>
                ERASE_SLOT   <= '1';
                RESET_ERROR  <= '1';
                CLEAR_DIGITS <= '1';
                RESET_IDX    <= '1';
                next_state   <= S1_IDX_SEL;

            when others =>
                RESET_IDX  <= '1';
                next_state <= S1_IDX_SEL;

        end case;
    end process;

end Behavioral;