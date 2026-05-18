library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.NUMERIC_STD.ALL;

-- Generates two timebases from the 100 MHz board clock:
--   CLK_1kHz : bit-tap from cnt_fast(16). Toggles ~763 Hz, used for SSD scan.
--   TICK_1Hz : exact 1-cycle pulse every 100M cycles, used as enable for timers.
-- Two separate counters because the SSD doesn't need an accurate frequency
-- but the timers count actual seconds.

entity clk_divider is
    Port (
        CLK      : in  STD_LOGIC;
        RST      : in  STD_LOGIC;
        CLK_1kHz : out STD_LOGIC;
        TICK_1Hz : out STD_LOGIC
    );
end clk_divider;

architecture Behavioral of clk_divider is
    signal cnt_fast : unsigned(16 downto 0) := (others => '0');
    signal cnt_sec  : unsigned(26 downto 0) := (others => '0');
    signal tick_reg : std_logic := '0';
begin
    process(CLK)
    begin
        if rising_edge(CLK) then
            if RST = '1' then
                cnt_fast <= (others => '0');
                cnt_sec  <= (others => '0');
                tick_reg <= '0';
            else
                cnt_fast <= cnt_fast + 1;

                -- 99_999_999 = (100MHz / 1Hz) - 1.
                -- N-1 because counter starts at 0, so we live through N values
                -- (0..N-1) before resetting -> exactly N cycles = 1 second.
                if cnt_sec = 99_999_999 then
                    cnt_sec  <= (others => '0');
                    tick_reg <= '1';
                else
                    cnt_sec  <= cnt_sec + 1;
                    tick_reg <= '0';
                end if;
            end if;
        end if;
    end process;

    CLK_1kHz <= cnt_fast(16);
    TICK_1Hz <= tick_reg;
end Behavioral;