-- =============================================================
-- keypad_scanner.vhd
-- Drives COL one-cold, reads ROW (active low).
-- PmodKYPD layout:
--   col0 col1 col2 col3
-- r0:  1   2   3   A
-- r1:  4   5   6   B
-- r2:  7   8   9   C
-- r3:  0   F   E   D
-- =============================================================

library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.NUMERIC_STD.ALL;

entity keypad_scanner is
    Port (
        CLK       : in  std_logic;
        RST       : in  std_logic;
        ROW       : in  std_logic_vector(3 downto 0);
        COL       : out std_logic_vector(3 downto 0);
        KEY_DATA  : out std_logic_vector(3 downto 0);
        KEY_VALID : out std_logic
    );
end keypad_scanner;

architecture Behavioral of keypad_scanner is
    -- 100 MHz / 100_000 = 1 kHz tick = 1 ms per column step
    constant SCAN_DIV  : integer := 100_000;
    signal   scan_cnt  : integer range 0 to SCAN_DIV-1 := 0;
    signal   scan_tick : std_logic := '0';

    signal col_idx : unsigned(1 downto 0) := "00";

    -- Debounce: need 3 consecutive matching samples = ~12 ms stable
    constant STABLE_N : integer := 3;
    signal stable_cnt : integer range 0 to STABLE_N := 0;
    signal cand_key   : std_logic_vector(3 downto 0) := (others => '0');
    signal cand_col   : unsigned(1 downto 0) := "00";
    signal fired      : std_logic := '0';

    function decode(col_i, row_i : integer) return std_logic_vector is
    begin
        case col_i is
            when 0 =>
                case row_i is
                    when 0 => return x"1"; when 1 => return x"4";
                    when 2 => return x"7"; when others => return x"0";
                end case;
            when 1 =>
                case row_i is
                    when 0 => return x"2"; when 1 => return x"5";
                    when 2 => return x"8"; when others => return x"F";
                end case;
            when 2 =>
                case row_i is
                    when 0 => return x"3"; when 1 => return x"6";
                    when 2 => return x"9"; when others => return x"E";
                end case;
            when others =>
                case row_i is
                    when 0 => return x"A"; when 1 => return x"B";
                    when 2 => return x"C"; when others => return x"D";
                end case;
        end case;
    end function;

    function row_index(r : std_logic_vector(3 downto 0)) return integer is
    begin
        case r is
            when "1110" => return 0;
            when "1101" => return 1;
            when "1011" => return 2;
            when "0111" => return 3;
            when others => return -1;  -- no key or multiple
        end case;
    end function;
begin

    -- Drive COL one-cold from col_idx
    with col_idx select
        COL <= "1110" when "00",
               "1101" when "01",
               "1011" when "10",
               "0111" when others;

    -- Slow scan tick
    process(CLK)
    begin
        if rising_edge(CLK) then
            if RST = '1' then
                scan_cnt  <= 0;
                scan_tick <= '0';
            elsif scan_cnt = SCAN_DIV - 1 then
                scan_cnt  <= 0;
                scan_tick <= '1';
            else
                scan_cnt  <= scan_cnt + 1;
                scan_tick <= '0';
            end if;
        end if;
    end process;

    -- Main scan + debounce
    process(CLK)
        variable r_idx : integer;
    begin
        if rising_edge(CLK) then
            KEY_VALID <= '0';

            if RST = '1' then
                col_idx    <= "00";
                stable_cnt <= 0;
                fired      <= '0';
                cand_key   <= (others => '0');

            elsif scan_tick = '1' then
                r_idx := row_index(ROW);

                if r_idx /= -1 then
                    -- A key is pressed on the currently driven column
                    if decode(to_integer(col_idx), r_idx) = cand_key
                       and col_idx = cand_col then
                        if stable_cnt < STABLE_N then
                            stable_cnt <= stable_cnt + 1;
                        end if;
                        if stable_cnt = STABLE_N - 1 and fired = '0' then
                            KEY_DATA  <= cand_key;
                            KEY_VALID <= '1';
                            fired     <= '1';
                        end if;
                    else
                        cand_key   <= decode(to_integer(col_idx), r_idx);
                        cand_col   <= col_idx;
                        stable_cnt <= 1;
                        fired      <= '0';
                    end if;
                elsif col_idx = cand_col then
                    -- We're back on the candidate column and key is gone → release
                    stable_cnt <= 0;
                    fired      <= '0';
                end if;

                -- Advance to next column for next scan tick
                col_idx <= col_idx + 1;
            end if;
        end if;
    end process;

end Behavioral;