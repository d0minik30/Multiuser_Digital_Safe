library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.NUMERIC_STD.ALL;

-- Selects which of the 5 user slots is currently active.
-- INC_IDX / DEC_IDX come from debounced BTNR/BTNL edge pulses.
-- Wraps at the boundaries (4 -> 0 on increment, 0 -> 4 on decrement)
-- so the user never gets "stuck" at an end.
entity user_index_counter is
    Port (
        CLK         : in  std_logic;
        RST         : in  std_logic;
        INC_IDX     : in  std_logic;
        DEC_IDX     : in  std_logic;
        RESET_IDX   : in  std_logic;
        CURRENT_IDX : out std_logic_vector(2 downto 0)
    );
end user_index_counter;

architecture Behavioral of user_index_counter is
    signal count : unsigned(2 downto 0) := "000";
    -- 5 users, so valid indices are 0..4. The 3-bit width allows 0..7
    -- but we cap at 4 manually with this constant.
    constant MAX_IDX : unsigned(2 downto 0) := "100";
begin
    process(CLK)
    begin
        if rising_edge(CLK) then
            if RST = '1' or RESET_IDX = '1' then
                count <= "000";
            elsif INC_IDX = '1' then
                if count < MAX_IDX then
                    count <= count + 1;
                else
                    count <= "000";
                end if;
            elsif DEC_IDX = '1' then
                if count = "000" then
                    count <= MAX_IDX;
                else
                    count <= count - 1;
                end if;
            end if;
        end if;
    end process;

    CURRENT_IDX <= std_logic_vector(count);
end Behavioral;