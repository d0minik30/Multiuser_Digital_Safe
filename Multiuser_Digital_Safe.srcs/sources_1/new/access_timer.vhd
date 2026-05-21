library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.NUMERIC_STD.ALL;

-- Holds the safe "open" for 10 seconds after a correct password entry.
-- T_ACCESS is high while the access window is active; FSM uses it to
-- stay in the unlocked state. When the counter expires, T_ACCESS drops
-- and the FSM auto-locks the safe.
-- Same shape as alarm_timer (countdown with output reflecting the
-- "running" state) -- the only differences are the trigger and duration.
entity access_timer is
    Port (
        CLK      : in  std_logic;
        RST      : in  std_logic;
        TICK_1Hz : in  std_logic;
        START    : in  std_logic;
        T_ACCESS : out std_logic
    );
end access_timer;

architecture Behavioral of access_timer is
    signal counter : unsigned(3 downto 0) := "0000";
    signal entry   : std_logic := '0';
begin
    process(CLK)
    begin
        if rising_edge(CLK) then
            if RST = '1' then
                counter <= "0000";
                entry   <= '0';
            elsif START = '1' then
                counter <= "1010";   -- 10 seconds
                entry   <= '1';
            elsif entry = '1' and TICK_1Hz = '1' then
                if counter = "0001" then
                    entry <= '0';
                else
                    counter <= counter - 1;
                end if;
            end if;
        end if;
    end process;

    T_ACCESS <= entry;
end Behavioral;