----------------------------------------------------------------------------------
-- Company: 
-- Engineer: 
-- 
-- Create Date: 10/23/2026 01:55:58 PM
-- Design Name: 
-- Module Name: rising_edge_detector - arch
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

-- Uncomment the following library declaration if using
-- arithmetic functions with Signed or Unsigned values
--use IEEE.NUMERIC_STD.ALL;

-- Uncomment the following library declaration if instantiating
-- any Xilinx leaf cells in this code.
--library UNISIM;
--use UNISIM.VComponents.all;

entity rising_edge_detector is
    port (
        clock : in std_logic;
        reset : in std_logic;
        sig_in : in std_logic;
        sig_rising_edge: out std_logic
    );
end rising_edge_detector;

architecture arch of rising_edge_detector is
    signal d1, d2 : std_logic;
begin

    process (clock)
    begin
        if (rising_edge(clock)) then
            if (reset = '1') then
                d1 <= '0';
                d2 <= '0';
            else
                d1 <= sig_in;
                d2 <= d1;
            end if;
        end if;
    end process;
    
    sig_rising_edge <= '1' when (d1='1' and d2='0') else '0';


end arch;
