----------------------------------------------------------------------------------
-- Company: 
-- Engineer: 
-- 
-- Create Date: 11/20/2026 01:28:18 PM
-- Design Name: 
-- Module Name: inference_handler - arch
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

entity inference_handler is
    port (
        clock : in std_logic;
        reset : in std_logic;
        start : in std_logic;
        image_addr : in std_logic_vector(7 downto 0);
        number_in : in std_logic_vector(3 downto 0);
        valid_in : in std_logic;
        number : out std_logic_vector(3 downto 0);
        valid : out std_logic
    );
end inference_handler;


architecture arch of inference_handler is

    type enum is (IDLE, LATCH);
    signal state, state_next : enum;
    signal number_i, number_next : std_logic_vector(3 downto 0);
    signal valid_i, valid_next : std_logic;
    signal valid_prev : std_logic;
    signal image_prev : std_logic_vector(7 downto 0);
    
begin

    process (clock)
    begin
        if rising_edge(clock) then
            if (reset='1') then
                state <= IDLE;
                number_i <= (others => '0');
                valid_i <= '0';
                valid_prev <= '0';
                image_prev <= (others => '0');
            else
                state <= state_next;
                number_i <= number_next;
                valid_i <= valid_next;
                valid_prev <= valid_in;
                image_prev <= image_addr;
            end if;
        end if;
    end process;
    
    process (image_addr, image_prev, valid_i, valid_prev, number_i, number_in, valid_in, start, state) 
    begin
        state_next <= state;
        number_next <= number_i;
        valid_next <= valid_i;
        
        case (state) is
        
        when IDLE =>
            if (valid_in='1' and valid_prev='0') then
                valid_next <= '1';
                number_next <= number_in;
                state_next <= LATCH;
            end if;
        when LATCH =>
            if (image_addr/=image_prev or start='1') then
                valid_next <= '0';
                number_next <= (others => '0');
                state_next <= IDLE;
             end if;
         end case;
    end process;
    
    number <= number_i;
    valid <= valid_i;


end arch;
