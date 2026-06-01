library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.NUMERIC_STD.ALL;

-- Selects which slot is currently active. Navigates 0..5 with wrap:
--   indices 0..4 = the 5 user slots stored in RAM
--   index 5      = admin slot (no RAM entry, handled by master comparator)
-- INC_IDX / DEC_IDX come from debounced BTNR / BTNL edge pulses.
-- IS_ADMIN_SLOT: '1' when index = 5; gates 5th digit entry in CU and
--                digit position counter.

entity user_index_counter is
    Port (
        CLK           : in  std_logic;
        RST           : in  std_logic;
        INC_IDX       : in  std_logic;
        DEC_IDX       : in  std_logic;
        RESET_IDX     : in  std_logic;
        CURRENT_IDX   : out std_logic_vector(2 downto 0);
        IS_ADMIN_SLOT : out std_logic
    );
end user_index_counter;

architecture Behavioral of user_index_counter is
    signal count : unsigned(2 downto 0) := "000";
    constant MAX_IDX : unsigned(2 downto 0) := "101";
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

    CURRENT_IDX   <= std_logic_vector(count);
    IS_ADMIN_SLOT <= '1' when count = MAX_IDX else '0';

end Behavioral;