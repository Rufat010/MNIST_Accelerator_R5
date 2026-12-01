----------------------------------------------------------------------------------
-- Company: 
-- Engineer: 
-- 
-- Create Date: 10/19/2026 07:30:59 PM
-- Design Name: 
-- Module Name: ram - arch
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

entity ram is
    generic (
        DATA_WIDTH : integer := 16;
        ADDR_WIDTH : integer := 6
    );
    port (
        clock : in std_logic;
        we1 : in std_logic;
        a1 : in std_logic_vector(ADDR_WIDTH-1 downto 0);
        din1 : in std_logic_vector(DATA_WIDTH-1 downto 0);
        dout1: out std_logic_vector(DATA_WIDTH-1 downto 0);
        a2 : in std_logic_vector(ADDR_WIDTH-1 downto 0);     
        dout2 : out std_logic_vector(DATA_WIDTH-1 downto 0)
    );     
end ram;

architecture arch of ram is
    type ram_type is array (2**ADDR_WIDTH-1 downto 0) of std_logic_vector(DATA_WIDTH-1 downto 0);
    signal ram : ram_type;

begin
    
    process (clock)
    begin
        if (rising_edge(clock)) then
            if (we1='1') then
                ram(to_integer(unsigned(a1))) <= din1;
            end if;
        end if;
    end process;
    
    dout1 <= ram(to_integer(unsigned(a1)));
    dout2 <= ram(to_integer(unsigned(a2)));

end arch;
