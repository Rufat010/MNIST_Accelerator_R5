----------------------------------------------------------------------------------
-- Company: 
-- Engineer: 
-- 
-- Create Date: 10/19/2026 07:23:46 PM
-- Design Name: 
-- Module Name: relu - Arch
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

entity relu is
    port (
        neuron_activation : in integer range -6909 to 6852;
        relu_neuron_activation : out std_logic_vector(15 downto 0)
    );
end relu;

architecture arch of relu is
begin
    process (neuron_activation)
    begin
        if (neuron_activation > 0) then
            relu_neuron_activation <= std_logic_vector(to_unsigned(neuron_activation, 16));
        else
            relu_neuron_activation <= (others => '0');
        end if;
    end process;


end arch;
