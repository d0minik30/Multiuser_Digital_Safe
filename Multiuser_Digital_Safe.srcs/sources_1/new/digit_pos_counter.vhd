library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.NUMERIC_STD.ALL;

entity digit_pos_counter is
    Port (
        CLK          : in  std_logic;
        RST          : in  std_logic;
        INC_DIGIT    : in  std_logic;
        CLEAR_DIGITS : in  std_logic;
        DIGIT_POS    : out std_logic_vector(1 downto 0);  -- which slot to write next
        FULL         : out std_logic                       -- '1' when 4 digits done
    );
end digit_pos_counter;

architecture Behavioral of digit_pos_counter is
    signal count : unsigned(2 downto 0) := (others => '0');   -- 0..4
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