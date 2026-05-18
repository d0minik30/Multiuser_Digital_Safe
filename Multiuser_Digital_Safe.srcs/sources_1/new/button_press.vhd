library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.NUMERIC_STD.ALL;

entity btn_edge is
    Port (
        CLK   : in  std_logic;
        BTN   : in  std_logic;
        PULSE : out std_logic
    );
end btn_edge;

architecture Behavioral of btn_edge is
    -- 100 MHz × 10 ms = 1_000_000 cycles
    constant STABLE_N : integer := 1_000_000;
    signal cnt    : integer range 0 to STABLE_N := 0;
    signal stable : std_logic := '0';   -- debounced level
    signal stable_d : std_logic := '0'; -- one-cycle delay
begin
    process(CLK)
    begin
        if rising_edge(CLK) then
            if BTN = stable then
                cnt <= 0;                       -- matches → no change
            elsif cnt = STABLE_N - 1 then
                stable <= BTN;                  -- stable long enough → accept
                cnt <= 0;
            else
                cnt <= cnt + 1;                 -- different but not stable yet
            end if;

            stable_d <= stable;                 -- for edge detection
        end if;
    end process;

    PULSE <= stable and not stable_d;           -- 1-cycle pulse on rising edge
end Behavioral;