library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.NUMERIC_STD.ALL;

-- Scans the PmodKYPD 4x4 matrix:
--   FPGA drives COL one-cold (active low), reads ROW (active low).
--   PmodKYPD has no internal scanner -- pressing a key just shorts a row to a col.
--   So we cycle which column is low and check which row went low in response.
-- Key layout:
--      c0 c1 c2 c3
--   r0: 1  2  3  A
--   r1: 4  5  6  B
--   r2: 7  8  9  C
--   r3: 0  F  E  D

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

    -- One column step per ms (full sweep = 4 ms)
    constant SCAN_DIV  : integer := 100_000;
    signal   scan_cnt  : integer range 0 to SCAN_DIV-1 := 0;
    signal   scan_tick : std_logic := '0';

    signal col_idx : unsigned(1 downto 0) := "00";

    -- Debounce: same key must be seen on the same column 3 sweeps in a row
    -- (~12 ms) before we fire KEY_VALID. Cheaper than per-cycle sampling
    -- because we only check on scan_tick.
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

    -- Returns -1 if no row low (or multiple low). Used to detect "exactly one key".
    function row_index(r : std_logic_vector(3 downto 0)) return integer is
    begin
        case r is
            when "1110" => return 0;
            when "1101" => return 1;
            when "1011" => return 2;
            when "0111" => return 3;
            when others => return -1;
        end case;
    end function;

begin

    with col_idx select
        COL <= "1110" when "00",
               "1101" when "01",
               "1011" when "10",
               "0111" when others;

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
                    -- A valid single key is pressed on the column we're driving
                    if decode(to_integer(col_idx), r_idx) = cand_key
                       and col_idx = cand_col then
                        if stable_cnt < STABLE_N then
                            stable_cnt <= stable_cnt + 1;
                        end if;
                        -- Fire exactly once per held press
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

                -- Only treat "no key" as release when we're back on the candidate
                -- column. Other columns naturally read 1111 even while a key on
                -- a different column is held -- ignoring those keeps stable_cnt
                -- from being wiped every sweep.
                elsif col_idx = cand_col then
                    stable_cnt <= 0;
                    fired      <= '0';
                end if;

                col_idx <= col_idx + 1;
            end if;
        end if;
    end process;

end Behavioral;