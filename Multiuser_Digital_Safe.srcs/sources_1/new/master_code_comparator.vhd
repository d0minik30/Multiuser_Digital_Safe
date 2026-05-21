library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.NUMERIC_STD.ALL;

-- Compares the typed input to the hardcoded admin code (5 hex digits).
-- Admin is recognized by typing the master code from any state, not by
-- a RAM slot -- this module sits outside ram_block and watches D_BUS.
entity master_code_comparator is
    Port (
        D_BUS        : in  std_logic_vector(19 downto 0);
        MASTER_MATCH : out std_logic
    );
end master_code_comparator;

architecture Behavioral of master_code_comparator is
begin
    MASTER_MATCH <= '1' when D_BUS = x"FFFFF" else '0';
end Behavioral;