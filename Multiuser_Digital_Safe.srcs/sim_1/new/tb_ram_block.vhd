library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use STD.ENV.ALL;

entity tb_ram_block is
end tb_ram_block;

architecture sim of tb_ram_block is
    signal CLK          : std_logic := '0';
    signal MASTER_RESET : std_logic := '0';
    signal CURRENT_IDX  : std_logic_vector(2 downto 0) := "000";
    signal D_BUS        : std_logic_vector(15 downto 0) := (others => '0');
    signal WE           : std_logic := '0';
    signal USER_MATCH   : std_logic;
    signal SLOT_EMPTY   : std_logic;

    signal sim_done : boolean := false;
begin

    -- 100 MHz clock that halts when sim_done is set
    CLK <= not CLK after 5 ns when not sim_done else '0';

    uut : entity work.ram_block
        port map (
            CLK          => CLK,
            MASTER_RESET => MASTER_RESET,
            CURRENT_IDX  => CURRENT_IDX,
            D_BUS        => D_BUS,
            WE           => WE,
            USER_MATCH   => USER_MATCH,
            SLOT_EMPTY   => SLOT_EMPTY
        );

    stimulus : process
    begin
        ----------------------------------------------------------
        -- Test 1: after master reset, user 0 slot should be empty
        ----------------------------------------------------------
        MASTER_RESET <= '1';
        wait for 20 ns;
        MASTER_RESET <= '0';
        wait for 20 ns;
        -- expect: SLOT_EMPTY=1, USER_MATCH=0

        ----------------------------------------------------------
        -- Test 2: write x"1234" to user 0
        ----------------------------------------------------------
        CURRENT_IDX <= "000";
        D_BUS       <= x"1234";
        WE          <= '1';
        wait for 10 ns;
        WE          <= '0';
        wait for 20 ns;
        -- expect: USER_MATCH=1, SLOT_EMPTY=0

        ----------------------------------------------------------
        -- Test 3: wrong password for user 0
        ----------------------------------------------------------
        D_BUS <= x"9999";
        wait for 20 ns;
        -- expect: USER_MATCH=0, SLOT_EMPTY=0

        ----------------------------------------------------------
        -- Test 4: switch to user 1, still empty
        ----------------------------------------------------------
        CURRENT_IDX <= "001";
        wait for 20 ns;
        -- expect: SLOT_EMPTY=1, USER_MATCH=0

        ----------------------------------------------------------
        -- Test 5: write x"5678" to user 1
        ----------------------------------------------------------
        D_BUS <= x"5678";
        WE    <= '1';
        wait for 10 ns;
        WE    <= '0';
        wait for 20 ns;
        -- expect: USER_MATCH=1 (with x"5678"), SLOT_EMPTY=0

        ----------------------------------------------------------
        -- Test 6: switch back to user 0, must still match x"1234"
        ----------------------------------------------------------
        CURRENT_IDX <= "000";
        D_BUS       <= x"1234";
        wait for 20 ns;
        -- expect: USER_MATCH=1

        ----------------------------------------------------------
        -- Test 7: user 0 with user 1's password should not match
        ----------------------------------------------------------
        D_BUS <= x"5678";
        wait for 20 ns;
        -- expect: USER_MATCH=0

        ----------------------------------------------------------
        -- Test 8: master reset wipes both slots
        ----------------------------------------------------------
        MASTER_RESET <= '1';
        wait for 10 ns;
        MASTER_RESET <= '0';
        wait for 20 ns;
        CURRENT_IDX <= "000";
        D_BUS       <= x"1234";
        wait for 20 ns;
        -- expect: SLOT_EMPTY=1, USER_MATCH=0 (old data hidden)

        CURRENT_IDX <= "001";
        D_BUS       <= x"5678";
        wait for 20 ns;
        -- expect: SLOT_EMPTY=1, USER_MATCH=0

        -- End cleanly
        report "Test complete" severity note;
        sim_done <= true;
        wait for 10 ns;
        std.env.finish;
        wait;
    end process;

end sim;