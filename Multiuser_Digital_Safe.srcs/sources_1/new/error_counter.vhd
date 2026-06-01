library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.NUMERIC_STD.ALL;

-- Counts wrong password attempts. Now keeps one counter per normal user slot.
-- Slots 0..4 each have their own error count, so one user's wrong attempts
-- do not affect another user.
-- Saturates at 3 (the threshold) and asserts MAX_ERRORS for the selected slot
-- so the FSM can trigger the alarm. Cleared by RESET_ERROR for the selected
-- slot or by RST for all slots.
entity error_counter is
    Port (
        CLK         : in  std_logic;
        RST         : in  std_logic;
        CURRENT_IDX : in  std_logic_vector(2 downto 0);
        INC_ERROR   : in  std_logic;
        RESET_ERROR : in  std_logic;
        MAX_ERRORS  : out std_logic;
        ERROR_COUN : out std_logic_vector(1 downto 0)
    );
end error_counter;

architecture Behavioral of error_counter is
    -- 2 bits holds 0..3. Threshold = 3.
    type error_array_t is array (0 to 4) of unsigned(1 downto 0);
    signal error_count : error_array_t := (others => "00");

    signal is_user_slot : std_logic;
    signal idx_int      : integer range 0 to 4 := 0;
begin
    ERROR_COUN <= std_logic_vector(error_count(idx_int));

    is_user_slot <= '1' when unsigned(CURRENT_IDX) <= 4 else '0';

    idx_int <= to_integer(unsigned(CURRENT_IDX)) when unsigned(CURRENT_IDX) <= 4 else 0;

    process(CLK)
    begin
        if rising_edge(CLK) then
            if RST = '1' then
                error_count <= (others => "00");

            elsif is_user_slot = '1' then
                if RESET_ERROR = '1' then
                    error_count(idx_int) <= "00";

                elsif INC_ERROR = '1' and error_count(idx_int) < "11" then
                    error_count(idx_int) <= error_count(idx_int) + 1;
                end if;
            end if;
        end if;
    end process;

    MAX_ERRORS <= '1' when is_user_slot = '1' and error_count(idx_int) = "11" else '0';

end Behavioral;