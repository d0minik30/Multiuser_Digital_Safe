library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.NUMERIC_STD.ALL;

-- Counts down 10 seconds of inactivity. Each START pulse reloads the
-- counter, so every keypress effectively "kicks the can" further down
-- the road. STOP cancels silently. Expiry asserts T_TIMEOUT until reset.
entity timeout_timer is
    Port (
        CLK       : in  std_logic;
        RST       : in  std_logic;
        TICK_1Hz  : in  std_logic;
        START     : in  std_logic;
        STOP      : in  std_logic;
        T_TIMEOUT : out std_logic
    );
end timeout_timer;

architecture Behavioral of timeout_timer is
    signal counter : unsigned(3 downto 0) := "0000";
    signal running : std_logic := '0';
    signal expired : std_logic := '0';
begin
    process(CLK)
    begin
        if rising_edge(CLK) then
            if RST = '1' then
                counter <= "0000";
                running <= '0';
                expired <= '0';
            elsif START = '1' then
                counter <= "1010";
                running <= '1';
                expired <= '0';
            elsif STOP = '1' then
                running <= '0';
                expired <= '0';
            elsif running = '1' and TICK_1Hz = '1' then
                if counter = "0001" then
                    running <= '0';
                    expired <= '1';
                else
                    counter <= counter - 1;
                end if;
            end if;
        end if;
    end process;
    T_TIMEOUT <= expired;
end Behavioral;