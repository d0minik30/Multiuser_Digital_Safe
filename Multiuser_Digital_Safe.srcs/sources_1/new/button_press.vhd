library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.NUMERIC_STD.ALL;

-- Debounce + rising-edge detector for an onboard pushbutton.
-- Output PULSE is high for exactly one CLK cycle per press, regardless
-- of how long the button is held -- so the user-visible counters
-- increment by 1 per press, not by thousands.
entity btn_press is
    Port (
        CLK   : in  std_logic;
        BTN   : in  std_logic;
        PULSE : out std_logic
    );
end btn_press;

architecture Behavioral of btn_press is
    constant STABLE_N : integer := 1_000_000;
    signal cnt      : integer range 0 to STABLE_N := 0;
    signal stable   : std_logic := '0';
    signal stable_d : std_logic := '0';
begin
    process(CLK)
    begin
        if rising_edge(CLK) then
            if BTN = stable then
                cnt <= 0;
            elsif cnt = STABLE_N - 1 then
                stable <= BTN;
                cnt    <= 0;
            else
                cnt <= cnt + 1;
            end if;

            stable_d <= stable;
        end if;
    end process;

    PULSE <= stable and not stable_d;
end Behavioral;