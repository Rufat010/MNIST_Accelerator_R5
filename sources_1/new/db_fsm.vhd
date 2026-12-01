----------------------------------------------------------------------------------
-- Company: 
-- Engineer: 
-- 
-- Create Date: 10/13/2026 11:35:44 AM
-- Design Name: 
-- Module Name: db_fsm - arch
-- Project Name: 
-- Target Devices: 
-- Tool Versions: 
-- Description: 
-- 
-- Dependencies: 
-- 
-- Revision:
-- Revision 0.01 - File Created
-- Additional Comments:
-- 
----------------------------------------------------------------------------------


library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.NUMERIC_STD.ALL;

-- Uncomment the following library declaration if using
-- arithmetic functions with Signed or Unsigned values
--use IEEE.NUMERIC_STD.ALL;

-- Uncomment the following library declaration if instantiating
-- any Xilinx leaf cells in this code.
--library UNISIM;
--use UNISIM.VComponents.all;

entity db_fsm is
    generic (COUNTER_BITS : positive := 20); -- Board default preserved.
    port (
        clock : in std_logic;
        reset : in std_logic;
        sw : in std_logic;
        db : out std_logic
    );
end db_fsm;

architecture arch of db_fsm is
    constant N : integer := COUNTER_BITS;
    type db_state_type is (ZERO, WAIT1_1, WAIT1_2, WAIT1_3, ONE, WAIT0_1, WAIT0_2, WAIT0_3);
    signal q, q_next : unsigned(N-1 downto 0);
    signal m_tick : std_logic;
    signal state, state_next : db_state_type;
begin

    process (clock)
    begin
        if rising_edge(clock) then
            if reset='1' then
                state <= ZERO;
                q <= to_unsigned(0, N);
            else 
                state <= state_next;
                q <= q_next;
            end if;
        end if;
    end process;
    
    q_next <= q + 1;
    m_tick <= '1' when q=0 else '0';
    
    process (state, sw, m_tick)
    begin
        db <= '0';
        state_next <= state;
        case (state) is
            when ZERO =>
                if sw='1' then
                    state_next <= WAIT1_1;
                end if;
            when WAIT1_1 =>
                if (sw = '0') then
                    state_next <= ZERO;
                elsif (m_tick='1') then
                    state_next <= WAIT1_2;
                end if;
            when WAIT1_2 =>
                if (sw = '0') then
                    state_next <= ZERO;
                elsif (m_tick='1') then
                    state_next <= WAIT1_3;
                end if;
            when WAIT1_3 =>
                if (sw = '0') then
                    state_next <= ZERO;
                elsif (m_tick='1') then
                    state_next <= ONE;
                end if;
            when ONE =>
                db <= '1';
                if (sw = '0') then
                    state_next <= WAIT0_1;
                end if;
            when WAIT0_1 => 
                db <= '1';
                if (sw = '1') then
                    state_next <= ONE;
                elsif (m_tick = '1') then
                    state_next <= WAIT0_2;
                end if;
            when WAIT0_2 => 
                db <= '1';
                if (sw = '1') then
                    state_next <= ONE;
                elsif (m_tick = '1') then
                    state_next <= WAIT0_3;
                end if;
            when WAIT0_3 => 
                db <= '1';
                if (sw = '1') then
                    state_next <= ONE;
                elsif (m_tick = '1') then
                    state_next <= ZERO;
                end if;
        end case;
    end process;
end arch;
