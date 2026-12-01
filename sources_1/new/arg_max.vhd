----------------------------------------------------------------------------------
-- Company: 
-- Engineer: 
-- 
-- Create Date: 10/23/2026 05:35:57 PM
-- Design Name: 
-- Module Name: arg_max - arch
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

entity arg_max is
    port (
        clock : in std_logic;
        reset : in std_logic;
        valid : in std_logic;
        start_pulse : in std_logic;
        din : in integer range -2147483648 to 2147483647;
        num_in : in std_logic_vector(3 downto 0);
        max_num : out std_logic_vector(3 downto 0)
    );
end arg_max;

architecture arch of arg_max is
    signal max, max_next : integer range -2147483648 to 2147483647;
    signal max_num_i, max_num_i_next : std_logic_vector(3 downto 0);
begin

    process (clock)
    begin
        if (rising_edge(clock)) then
            if (reset='1' or start_pulse='1') then
                max <= -2147483648;
                max_num_i <= x"0";
            elsif (valid='1') then
                max <= max_next;
                max_num_i <= max_num_i_next;
            end if;
        end if;
    end process;
    
    max_next <= din when din > max else max;
    max_num_i_next <= num_in when din > max else max_num_i;
    max_num <= max_num_i;

end arch;
