library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.NUMERIC_STD.ALL;

entity ssd_controller is
    Port (
        CLK_1kHz   : in  std_logic;
        RST        : in  std_logic;
        D_BUS      : in  std_logic_vector(15 downto 0);
        BLANK_MASK : in  std_logic_vector(3 downto 0);   -- 1=show hex, 0=show dash
        SSD_SEG    : out std_logic_vector(6 downto 0);
        SSD_AN     : out std_logic_vector(3 downto 0)
    );
end ssd_controller;

architecture Behavioral of ssd_controller is
    signal scan_pos  : unsigned(1 downto 0) := (others => '0');
    signal nibble    : std_logic_vector(3 downto 0);
    signal show_dash : std_logic;
    signal hex_pat   : std_logic_vector(6 downto 0);
begin

    process(CLK_1kHz, RST)
    begin
        if RST = '1' then
            scan_pos <= (others => '0');
        elsif rising_edge(CLK_1kHz) then
            scan_pos <= scan_pos + 1;
        end if;
    end process;

    -- Digit mux 4:1
    with scan_pos select
        nibble <= D_BUS( 3 downto  0) when "00",
                  D_BUS( 7 downto  4) when "01",
                  D_BUS(11 downto  8) when "10",
                  D_BUS(15 downto 12) when others;

    -- Anode decoder (active low)
    with scan_pos select
        SSD_AN <= "1110" when "00",
                  "1101" when "01",
                  "1011" when "10",
                  "0111" when others;

    -- Is the current digit position blank?
    show_dash <= '1' when BLANK_MASK(to_integer(scan_pos)) = '0' else '0';

    -- Hex pattern for the current nibble
    with nibble select
        hex_pat <= "1000000" when x"0",
                   "1111001" when x"1",
                   "0100100" when x"2",
                   "0110000" when x"3",
                   "0011001" when x"4",
                   "0010010" when x"5",
                   "0000010" when x"6",
                   "1111000" when x"7",
                   "0000000" when x"8",
                   "0010000" when x"9",
                   "0001000" when x"A",
                   "0000011" when x"B",
                   "1000110" when x"C",
                   "0100001" when x"D",
                   "0000110" when x"E",
                   "0001110" when x"F",
                   "1111111" when others;

    -- Output: dash if blank, else hex pattern
    SSD_SEG <= "0111111" when show_dash = '1' else hex_pat;

end Behavioral;