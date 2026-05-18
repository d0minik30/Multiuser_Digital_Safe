library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.NUMERIC_STD.ALL;

-- Tracks which of the 4 password digits the user is currently typing.
-- Counts 0..4 (not 0..3) so we can distinguish "about to type digit 4" from "already typed 4 digits" 
-- the latter sets FULL so the FSM can ignore further keypresses.
entity digit_pos_counter is
    Port (
        CLK          : in  std_logic;
        RST          : in  std_logic;
        INC_DIGIT    : in  std_logic;
        CLEAR_DIGITS : in  std_logic;
        DIGIT_POS    : out std_logic_vector(1 downto 0);
        FULL         : out std_logic
    );
end digit_pos_counter;

architecture Behavioral of digit_pos_counter is
    -- 3 bits so we can hold the value 4 (binary 100). Only the low 2 bits
    -- are exposed as DIGIT_POS -- they cycle 00,01,10,11 = which digit register loads.
    signal count : unsigned(2 downto 0) := (others => '0');
begin
    process(CLK)
    begin
        if rising_edge(CLK) then
            if RST = '1' or CLEAR_DIGITS = '1' then
                count <= (others => '0');
            elsif INC_DIGIT = '1' and count < 4 then
                count <= count + 1;
            end if;
        end if;
    end process;

    DIGIT_POS <= std_logic_vector(count(1 downto 0));
    FULL      <= '1' when count = 4 else '0';
end Behavioral;