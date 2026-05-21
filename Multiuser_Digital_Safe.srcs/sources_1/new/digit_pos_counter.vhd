library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.NUMERIC_STD.ALL;

-- Tracks which password digit the user is currently typing.
-- Supports two lengths via the ADMIN_MODE input:
--   ADMIN_MODE = '0' -> 4-digit user passwords, FULL fires at 4
--   ADMIN_MODE = '1' -> 5-digit admin code,    FULL fires at 5
-- DIGIT_POS is 3 bits because the admin path uses positions 0..4.
entity digit_pos_counter is
    Port (
        CLK          : in  std_logic;
        RST          : in  std_logic;
        INC_DIGIT    : in  std_logic;
        CLEAR_DIGITS : in  std_logic;
        ADMIN_MODE   : in  std_logic;
        DIGIT_POS    : out std_logic_vector(2 downto 0);
        FULL         : out std_logic
    );
end digit_pos_counter;

architecture Behavioral of digit_pos_counter is
    signal count     : unsigned(2 downto 0) := (others => '0');
    signal max_count : unsigned(2 downto 0);
begin
    -- 4 digits in user mode, 5 in admin mode
    max_count <= "101" when ADMIN_MODE = '1' else "100";

    process(CLK)
    begin
        if rising_edge(CLK) then
            if RST = '1' or CLEAR_DIGITS = '1' then
                count <= (others => '0');
            elsif INC_DIGIT = '1' and count < max_count then
                count <= count + 1;
            end if;
        end if;
    end process;

    DIGIT_POS <= std_logic_vector(count);
    FULL      <= '1' when count = max_count else '0';
end Behavioral;