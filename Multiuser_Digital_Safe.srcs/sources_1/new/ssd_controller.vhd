library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.NUMERIC_STD.ALL;

-- Display layout for ENTRY mode ("000"):
--
--   Physical board positions (left to right): 8  7  6  5  4  3  2  1
--   Anode index:                              [7][6][5][4][3][2][1][0]
--   Used by design:                           off off off [4][3][2][1][0]
--
--   User  (4 digits, IS_ADMIN_SLOT='0'):
--     D1 → AN[3] (pos 4)   D2 → AN[2] (pos 3)
--     D3 → AN[1] (pos 2)   D4 → AN[0] (pos 1)   AN[4] = blank
--
--   Admin (5 digits, IS_ADMIN_SLOT='1'):
--     D1 → AN[4] (pos 5)   D2 → AN[3] (pos 4)
--     D3 → AN[2] (pos 3)   D4 → AN[1] (pos 2)   D5 → AN[0] (pos 1)
--
--   Both cases: first digit typed appears leftmost, fills right.
--   Untyped positions show a dash; typed positions show the hex digit.

entity ssd_controller is
    Port (
        CLK_1kHz    : in  std_logic;
        RST         : in  std_logic;
        CURRENT_IDX : in  std_logic_vector(2 downto 0);
        DISP_MODE   : in  std_logic_vector(2 downto 0);
        D_BUS       : in  std_logic_vector(19 downto 0);
        BLANK_MASK  : in  std_logic_vector(4 downto 0);
        IS_ADMIN_SLOT : in std_logic;
        SSD_SEG     : out std_logic_vector(6 downto 0);
        SSD_AN      : out std_logic_vector(4 downto 0)
    );
end ssd_controller;

architecture Behavioral of ssd_controller is

    -- Segment patterns: ABCDEFG active-low ('0' = segment lit)
    constant SEG_DASH  : std_logic_vector(6 downto 0) := "1111110";
    constant SEG_BLANK : std_logic_vector(6 downto 0) := "1111111";
    constant SEG_O     : std_logic_vector(6 downto 0) := "0000001";
    constant SEG_P     : std_logic_vector(6 downto 0) := "0011000";
    constant SEG_E     : std_logic_vector(6 downto 0) := "0110000";
    constant SEG_n     : std_logic_vector(6 downto 0) := "1101010";
    constant SEG_r     : std_logic_vector(6 downto 0) := "1111010";
    constant SEG_A     : std_logic_vector(6 downto 0) := "0001000";
    constant SEG_d     : std_logic_vector(6 downto 0) := "1000010";
    constant SEG_U     : std_logic_vector(6 downto 0) := "1000001";
    constant SEG_S     : std_logic_vector(6 downto 0) := "0100100";
    constant SEG_t     : std_logic_vector(6 downto 0) := "1110000";
    constant SEG_C     : std_logic_vector(6 downto 0) := "0110001";
    constant SEG_H     : std_logic_vector(6 downto 0) := "1001000";
    constant SEG_G_CHR : std_logic_vector(6 downto 0) := "0100000";

    signal scan_pos : unsigned(2 downto 0) := (others => '0');

    -- nibble selected for hex display (depends on mode and admin/user)
    signal nibble   : std_logic_vector(3 downto 0);
    signal hex_pat  : std_logic_vector(6 downto 0);

begin

    -- ----------------------------------------------------------------
    -- Scan counter: cycles 0..4 (5 positions)
    -- ----------------------------------------------------------------
    process(CLK_1kHz)
    begin
        if rising_edge(CLK_1kHz) then
            if RST = '1' then
                scan_pos <= (others => '0');
            elsif scan_pos = "100" then
                scan_pos <= "000";
            else
                scan_pos <= scan_pos + 1;
            end if;
        end if;
    end process;

    -- ----------------------------------------------------------------
    -- Anode select: unchanged from original.
    -- scan_pos=0 → AN[0] (rightmost), scan_pos=4 → AN[4] (leftmost)
    -- ----------------------------------------------------------------
    with scan_pos select
        SSD_AN <= "11110" when "000",   -- AN[0] lit
                  "11101" when "001",   -- AN[1] lit
                  "11011" when "010",   -- AN[2] lit
                  "10111" when "011",   -- AN[3] lit
                  "01111" when others;  -- AN[4] lit

    -- ----------------------------------------------------------------
    -- Nibble mux for ENTRY mode:
    --
    -- User mode  (IS_ADMIN_SLOT='0'): 4 digits, leftmost = AN[3]
    --   scan_pos: 0→AN[0]=D4  1→AN[1]=D3  2→AN[2]=D2  3→AN[3]=D1
    --             4→AN[4]=blank (no 5th digit for users)
    --
    -- Admin mode (IS_ADMIN_SLOT='1'): 5 digits, leftmost = AN[4]
    --   scan_pos: 0→AN[0]=D5  1→AN[1]=D4  2→AN[2]=D3
    --             3→AN[3]=D2  4→AN[4]=D1
    --
    -- D_BUS layout: D5[19:16] D4[15:12] D3[11:8] D2[7:4] D1[3:0]
    -- ----------------------------------------------------------------
    process(scan_pos, IS_ADMIN_SLOT, D_BUS)
    begin
        if IS_ADMIN_SLOT = '1' then
            -- Admin: scan_pos 0=D5, 1=D4, 2=D3, 3=D2, 4=D1
            case scan_pos is
                when "000"  => nibble <= D_BUS(19 downto 16); -- D5
                when "001"  => nibble <= D_BUS(15 downto 12); -- D4
                when "010"  => nibble <= D_BUS(11 downto  8); -- D3
                when "011"  => nibble <= D_BUS( 7 downto  4); -- D2
                when others => nibble <= D_BUS( 3 downto  0); -- D1
            end case;
        else
            -- User: scan_pos 0=D4, 1=D3, 2=D2, 3=D1, 4=unused
            case scan_pos is
                when "000"  => nibble <= D_BUS(15 downto 12); -- D4
                when "001"  => nibble <= D_BUS(11 downto  8); -- D3
                when "010"  => nibble <= D_BUS( 7 downto  4); -- D2
                when "011"  => nibble <= D_BUS( 3 downto  0); -- D1
                when others => nibble <= x"0";                -- blank pos
            end case;
        end if;
    end process;

    -- ----------------------------------------------------------------
    -- Hex digit decoder
    -- ----------------------------------------------------------------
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

    -- ----------------------------------------------------------------
    -- Segment output
    -- ----------------------------------------------------------------
    process(DISP_MODE, scan_pos, hex_pat, BLANK_MASK, CURRENT_IDX,
            IS_ADMIN_SLOT)
        variable idx_pat : std_logic_vector(6 downto 0);

        -- BLANK_MASK index for ENTRY mode.
        -- In user mode:  digit N is at scan_pos (3-N), mask bit = N
        --   scan_pos=3 → D1 → BLANK_MASK(0)
        --   scan_pos=2 → D2 → BLANK_MASK(1)
        --   scan_pos=1 → D3 → BLANK_MASK(2)
        --   scan_pos=0 → D4 → BLANK_MASK(3)
        --   scan_pos=4 → always blank (no 5th user digit)
        -- In admin mode: digit N is at scan_pos (4-N), mask bit = N
        --   scan_pos=4 → D1 → BLANK_MASK(0)
        --   scan_pos=3 → D2 → BLANK_MASK(1)
        --   scan_pos=2 → D3 → BLANK_MASK(2)
        --   scan_pos=1 → D4 → BLANK_MASK(3)
        --   scan_pos=0 → D5 → BLANK_MASK(4)
        variable mask_idx : integer range 0 to 4;
        variable is_blank_pos : boolean;
    begin
        -- Build idx_pat from CURRENT_IDX
        case CURRENT_IDX is
            when "000"  => idx_pat := "0000001"; -- 0
            when "001"  => idx_pat := "1001111"; -- 1
            when "010"  => idx_pat := "0010010"; -- 2
            when "011"  => idx_pat := "0000110"; -- 3
            when "100"  => idx_pat := "1001100"; -- 4
            when others => idx_pat := SEG_A;     -- 5 -> 'A' (admin)
        end case;

        case DISP_MODE is

            -- --------------------------------------------------------
            -- "000" ENTRY: digit echo with dash for untyped positions
            -- --------------------------------------------------------
            when "000" =>
                if IS_ADMIN_SLOT = '0' then
                    -- User mode: scan_pos=4 is always blank (no 5th digit)
                    if scan_pos = "100" then
                        SSD_SEG <= SEG_BLANK;
                    else
                        -- mask_idx: scan_pos 3→0, 2→1, 1→2, 0→3
                        mask_idx := 3 - to_integer(scan_pos);
                        if BLANK_MASK(mask_idx) = '0' then
                            SSD_SEG <= SEG_DASH;
                        else
                            SSD_SEG <= hex_pat;
                        end if;
                    end if;
                else
                    -- Admin mode: scan_pos 4→0, 3→1, 2→2, 1→3, 0→4
                    mask_idx := 4 - to_integer(scan_pos);
                    if BLANK_MASK(mask_idx) = '0' then
                        SSD_SEG <= SEG_DASH;
                    else
                        SSD_SEG <= hex_pat;
                    end if;
                end if;

            -- --------------------------------------------------------
            -- "001" USE n: slot selection
            --   AN[4]=U  AN[3]=S  AN[2]=E  AN[1]=blank  AN[0]=index
            -- --------------------------------------------------------
            when "001" =>
                case scan_pos is
                    when "000"  => SSD_SEG <= idx_pat;
                    when "001"  => SSD_SEG <= SEG_BLANK;
                    when "010"  => SSD_SEG <= SEG_E;
                    when "011"  => SSD_SEG <= SEG_S;
                    when others => SSD_SEG <= SEG_U;
                end case;

            -- --------------------------------------------------------
            -- "010" OPEN: oPEn
            --   AN[4]=blank AN[3]=O AN[2]=P AN[1]=E AN[0]=n
            -- --------------------------------------------------------
            when "010" =>
                case scan_pos is
                    when "000"  => SSD_SEG <= SEG_n;
                    when "001"  => SSD_SEG <= SEG_E;
                    when "010"  => SSD_SEG <= SEG_P;
                    when "011"  => SSD_SEG <= SEG_O;
                    when others => SSD_SEG <= SEG_BLANK;
                end case;

            -- --------------------------------------------------------
            -- "011" ERR: error / alarm
            --   AN[4]=blank AN[3]=blank AN[2]=E AN[1]=r AN[0]=r
            -- --------------------------------------------------------
            when "011" =>
                case scan_pos is
                    when "000"  => SSD_SEG <= SEG_r;
                    when "001"  => SSD_SEG <= SEG_r;
                    when "010"  => SSD_SEG <= SEG_E;
                    when others => SSD_SEG <= SEG_BLANK;
                end case;

            -- --------------------------------------------------------
            -- "100" PASS n: password entry prompt
            --   AN[4]=P AN[3]=A AN[2]=S AN[1]=S AN[0]=index
            -- --------------------------------------------------------
            when "100" =>
                case scan_pos is
                    when "000"  => SSD_SEG <= idx_pat;
                    when "001"  => SSD_SEG <= SEG_S;
                    when "010"  => SSD_SEG <= SEG_S;
                    when "011"  => SSD_SEG <= SEG_A;
                    when others => SSD_SEG <= SEG_P;
                end case;

            -- --------------------------------------------------------
            -- "101" rESEt: factory reset
            --   AN[4]=r AN[3]=E AN[2]=S AN[1]=E AN[0]=t
            -- --------------------------------------------------------
            when "101" =>
                case scan_pos is
                    when "000"  => SSD_SEG <= SEG_t;
                    when "001"  => SSD_SEG <= SEG_E;
                    when "010"  => SSD_SEG <= SEG_S;
                    when "011"  => SSD_SEG <= SEG_E;
                    when others => SSD_SEG <= SEG_r;
                end case;

            -- --------------------------------------------------------
            -- "110" CHG P: change password
            --   AN[4]=C AN[3]=H AN[2]=G AN[1]=blank AN[0]=P
            -- --------------------------------------------------------
            when "110" =>
                case scan_pos is
                    when "000"  => SSD_SEG <= SEG_P;
                    when "001"  => SSD_SEG <= SEG_BLANK;
                    when "010"  => SSD_SEG <= SEG_G_CHR;
                    when "011"  => SSD_SEG <= SEG_H;
                    when others => SSD_SEG <= SEG_C;
                end case;

            -- --------------------------------------------------------
            -- "111" and others: all blank
            -- --------------------------------------------------------
            when others =>
                SSD_SEG <= SEG_BLANK;

        end case;
    end process;

end Behavioral;