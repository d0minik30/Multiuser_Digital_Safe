library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.NUMERIC_STD.ALL;

-- Multiplexes 5 hex digits from D_BUS onto the shared 7-segment display.
-- Persistence-of-vision: at ~763 Hz scan, each of the 5 digits is lit
-- ~150 times per second, still fast enough that the eye sees a steady display.
-- BLANK_MASK selects per-digit between hex output and a dash, so positions
-- the user hasn't typed yet show "-" instead of a confusing "0".
-- 5 digits to accommodate the admin's 5-digit master code; user passwords
-- (4 digits) use positions 0..3 with position 4 blanked via BLANK_MASK.
-- Bit order: SSD_SEG(6) = A, SSD_SEG(0) = G. Active low (0 = lit).

entity ssd_controller is
    Port (
        CLK_1kHz   : in  std_logic;
        RST        : in  std_logic;
        D_BUS      : in  std_logic_vector(19 downto 0);
        BLANK_MASK : in  std_logic_vector(4 downto 0);
        SSD_SEG    : out std_logic_vector(6 downto 0);
        SSD_AN     : out std_logic_vector(4 downto 0)
    );
end ssd_controller;

architecture Behavioral of ssd_controller is
    signal scan_pos  : unsigned(2 downto 0) := (others => '0');
    signal nibble    : std_logic_vector(3 downto 0);
    signal show_dash : std_logic;
    signal hex_pat   : std_logic_vector(6 downto 0);
begin

    -- Scan counter cycles 0..4 (5 positions), wraps to 0.
    process(CLK_1kHz, RST)
    begin
        if RST = '1' then
            scan_pos <= (others => '0');
        elsif rising_edge(CLK_1kHz) then
            if scan_pos = "100" then
                scan_pos <= (others => '0');
            else
                scan_pos <= scan_pos + 1;
            end if;
        end if;
    end process;

    with scan_pos select
        nibble <= D_BUS( 3 downto  0) when "000",
                  D_BUS( 7 downto  4) when "001",
                  D_BUS(11 downto  8) when "010",
                  D_BUS(15 downto 12) when "011",
                  D_BUS(19 downto 16) when others;

    with scan_pos select
        SSD_AN <= "11110" when "000",
                  "11101" when "001",
                  "11011" when "010",
                  "10111" when "011",
                  "01111" when others;

    show_dash <= '1' when BLANK_MASK(to_integer(scan_pos)) = '0' else '0';

    -- Patterns read as ABCDEFG (left to right). '0' = lit, '1' = off.
    with nibble select
        hex_pat <= "0000001" when x"0",
                   "1001111" when x"1",
                   "0010010" when x"2",
                   "0000110" when x"3",
                   "1001100" when x"4",
                   "0100100" when x"5",
                   "0100000" when x"6",
                   "0001111" when x"7",
                   "0000000" when x"8",
                   "0000100" when x"9",
                   "0001000" when x"A",
                   "1100000" when x"B",
                   "0110001" when x"C",
                   "1000010" when x"D",
                   "0110000" when x"E",
                   "0111000" when x"F",
                   "1111111" when others;

    -- Dash = only segment G lit
    SSD_SEG <= "1111110" when show_dash = '1' else hex_pat;

end Behavioral;