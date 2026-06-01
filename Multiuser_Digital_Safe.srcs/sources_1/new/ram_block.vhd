library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.NUMERIC_STD.ALL;

-- Stores 5 user passwords (16 bits / 4 hex digits each) for slots 0-4.
-- Admin (slot 5) is never stored here -- handled by master comparator.
-- MASTER_RESET wipes all slot_valid bits at once (factory reset).
-- ERASE_SLOT wipes only the currently selected user slot (admin feature).
-- In both cases the RAM data is not physically cleared -- slot_valid = '0'
-- makes the slot invisible, SLOT_EMPTY goes high, and the user can then
-- set a fresh password which re-arms the valid bit on the next WE.

entity ram_block is
    Port (
        CLK          : in  std_logic;
        MASTER_RESET : in  std_logic;
        ERASE_SLOT   : in  std_logic;
        CURRENT_IDX  : in  std_logic_vector(2 downto 0);
        D_BUS        : in  std_logic_vector(15 downto 0);
        WE           : in  std_logic;
        USER_MATCH   : out std_logic;
        SLOT_EMPTY   : out std_logic
    );
end ram_block;

architecture Behavioral of ram_block is

    type ram_t is array(0 to 4) of std_logic_vector(15 downto 0);
    signal ram : ram_t := (others => (others => '0'));

    signal slot_valid    : std_logic_vector(4 downto 0) := (others => '0');
    signal is_user_slot  : std_logic;

begin

    is_user_slot <= '1' when unsigned(CURRENT_IDX) <= 4 else '0';

    process(CLK)
    begin
        if rising_edge(CLK) then
            if MASTER_RESET = '1' then
                -- Factory reset: all slots wiped at once
                slot_valid <= (others => '0');
            elsif ERASE_SLOT = '1' and is_user_slot = '1' then
                -- Admin erases one slot: just clear its valid bit
                slot_valid(to_integer(unsigned(CURRENT_IDX))) <= '0';
            elsif WE = '1' and is_user_slot = '1' then
                -- Normal write: save password and mark slot occupied
                ram(to_integer(unsigned(CURRENT_IDX)))        <= D_BUS;
                slot_valid(to_integer(unsigned(CURRENT_IDX))) <= '1';
            end if;
        end if;
    end process;

    USER_MATCH <= '1' when is_user_slot = '1'
                       and slot_valid(to_integer(unsigned(CURRENT_IDX))) = '1'
                       and D_BUS = ram(to_integer(unsigned(CURRENT_IDX)))
                  else '0';

    SLOT_EMPTY <= '1' when is_user_slot = '0'
                       or  slot_valid(to_integer(unsigned(CURRENT_IDX))) = '0'
                  else '0';

end Behavioral;