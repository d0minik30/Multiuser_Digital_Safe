library IEEE;
use IEEE.STD_LOGIC_1164.ALL;

-- One 4-bit register holding a single password digit.
-- Instantiated 5x in the top: positions 1..4 always hold user-pw digits,
-- position 5 is used only when the admin slot is selected (5-digit master code).
-- LOAD is driven externally so only the "current digit" register captures
-- KEY_DATA on a given keypress.
entity digit_register is
    Port (
        CLK      : in  std_logic;
        RST      : in  std_logic;
        KEY_DATA : in  std_logic_vector(3 downto 0);
        LOAD     : in  std_logic;
        CLEAR    : in  std_logic;
        D        : out std_logic_vector(3 downto 0)
    );
end digit_register;

architecture Behavioral of digit_register is
    signal s : std_logic_vector(3 downto 0) := "0000";
begin
    process(CLK)
    begin
        if rising_edge(CLK) then
            -- RST and CLEAR both wipe. CLEAR is a logical signal from the FSM
            -- (lets us reset typed digits without resetting other modules).
            if RST = '1' or CLEAR = '1' then
                s <= "0000";
            elsif LOAD = '1' then
                s <= KEY_DATA;
            end if;
        end if;
    end process;

    D <= s;
end Behavioral;