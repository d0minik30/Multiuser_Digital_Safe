library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.NUMERIC_STD.ALL;

entity ram_block is
    Port (
        CLK          : in  std_logic;
        MASTER_RESET : in  std_logic;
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
signal slot_valid : std_logic_vector(4 downto 0) := (others => '0');

begin
    process(CLK)
    begin
        if rising_edge(CLK) then
            if MASTER_RESET = '1' then slot_valid <= "00000";
            elsif WE = '1' then 
                ram(to_integer(unsigned(CURRENT_IDX))) <= D_BUS; 
                slot_valid(to_integer(unsigned(CURRENT_IDX))) <= '1';
            end if;
        end if;
    end process;
    USER_MATCH <= '1' when D_BUS = ram(to_integer(unsigned(CURRENT_IDX))) AND 
                           slot_valid(to_integer(unsigned(CURRENT_IDX))) = '1'
                      else '0';
    SLOT_EMPTY <= not slot_valid(to_integer(unsigned(CURRENT_IDX)));

end Behavioral;