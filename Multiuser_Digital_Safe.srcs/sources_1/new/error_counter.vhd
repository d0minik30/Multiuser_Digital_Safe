library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.NUMERIC_STD.ALL;

-- Counts wrong password attempts. Saturates at 3 (the threshold) and
-- asserts MAX_ERRORS so the FSM can trigger the alarm. Cleared by
-- RESET_ERROR (typically after a correct entry) or RST.
entity error_counter is
    Port (
        CLK         : in  std_logic;
        RST         : in  std_logic;
        INC_ERROR   : in  std_logic;
        RESET_ERROR : in  std_logic;
        MAX_ERRORS  : out std_logic
    );
end error_counter;

architecture Behavioral of error_counter is
    -- 2 bits holds 0..3. Threshold = 3.
    signal error_count : unsigned(1 downto 0) := "00";
begin
    process(CLK)
    begin
        if rising_edge(CLK) then
            if RST = '1' or RESET_ERROR = '1' then
                error_count <= "00";
            elsif INC_ERROR = '1' and error_count < "11" then
                error_count <= error_count + 1;
            end if;
        end if;
    end process;

    MAX_ERRORS <= '1' when error_count = "11" else '0';
end Behavioral;