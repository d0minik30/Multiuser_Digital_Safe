-- =============================================================
-- clk_divider.vhd
-- Resource 9: Frequency Divider
-- Generates CLK_1Hz and CLK_1kHz from 100 MHz system clock
-- Based on counter bit-tap method (same style as freq_div)
-- cnt(26) toggles at ~1.49 Hz  → used as CLK_1Hz  for timers
-- cnt(16) toggles at ~763 Hz   → used as CLK_1kHz for SSD
-- =============================================================

library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.NUMERIC_STD.ALL;

entity clk_divider is
    Port (
        CLK      : in  STD_LOGIC;
        RST      : in  STD_LOGIC;
        CLK_1kHz : out STD_LOGIC;   -- ~763 Hz, fine for SSD
        TICK_1Hz : out STD_LOGIC    -- 1-cycle pulse every 1.000 s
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
                if cnt_sec = 99_999_999 then
                    cnt_sec  <= (others => '0');
                    tick_reg <= '1';   -- one-cycle pulse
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