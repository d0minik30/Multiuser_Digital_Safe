library IEEE;
use IEEE.STD_LOGIC_1164.ALL;

entity tb_user_index_counter is
end tb_user_index_counter;

architecture sim of tb_user_index_counter is
    signal CLK, RST, INC, DEC, RES : std_logic := '0';
    signal IDX : std_logic_vector(2 downto 0);
begin
    -- 100 MHz clock
    CLK <= not CLK after 5 ns;

    uut : entity work.user_index_counter
        port map (
            CLK => CLK, RST => RST,
            INC_IDX => INC, DEC_IDX => DEC, RESET_IDX => RES,
            CURRENT_IDX => IDX
        );

    stimulus : process
    begin
        RST <= '1'; wait for 20 ns;
        RST <= '0'; wait for 20 ns;

        -- press INC 6 times: should go 0,1,2,3,4,0,1
        for i in 1 to 6 loop
            INC <= '1'; wait for 10 ns;
            INC <= '0'; wait for 30 ns;
        end loop;

        -- press DEC 3 times: should go 1,0,4,3
        for i in 1 to 3 loop
            DEC <= '1'; wait for 10 ns;
            DEC <= '0'; wait for 30 ns;
        end loop;

        -- reset_idx pulse
        RES <= '1'; wait for 10 ns;
        RES <= '0'; wait for 50 ns;

        wait;   -- end of test
    end process;
end sim;