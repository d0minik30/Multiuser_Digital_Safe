library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.NUMERIC_STD.ALL;

-- Holds ALARM = '1' for 10 seconds after a START pulse.
-- The FSM uses ALARM to freeze the system
-- while the alarm is active. Counts down using TICK_1Hz as the enable.
entity alarm_timer is
    Port (
        CLK      : in  std_logic;
        RST      : in  std_logic;
        TICK_1Hz : in  std_logic;
        START    : in  std_logic;
        ALARM    : out std_logic
    );
end alarm_timer;

architecture Behavioral of alarm_timer is
    signal counter : unsigned(3 downto 0) := "0000";
    signal alrm    : std_logic := '0';
begin
    process(CLK)
    begin
        if rising_edge(CLK) then
            if RST = '1' then
                counter <= "0000";
                alrm    <= '0';
            elsif START = '1' then
                counter <= "1010";   -- 10 seconds
                alrm    <= '1';
            elsif alrm = '1' and TICK_1Hz = '1' then
                if counter = "0001" then alrm <= '0';
                else counter <= counter - 1;
                end if;
            end if;
        end if;
    end process;
    ALARM <= alrm;
end Behavioral;