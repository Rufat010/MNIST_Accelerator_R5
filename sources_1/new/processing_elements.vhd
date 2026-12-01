----------------------------------------------------------------------------------
-- Company: 
-- Engineer: 
-- 
-- Create Date: 10/13/2026 10:52:17 AM
-- Design Name: 
-- Module Name: processing_elements - behavioral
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

entity processing_elements is
    generic (
        W1_ADDR_WIDTH : integer := 16;
        B1_ADDR_WIDTH : integer := 6;
        W2_ADDR_WIDTH : integer := 10;
        B2_ADDR_WIDTH : integer := 4;
        IMG_DATA_WIDTH : integer := 784
    );
    port (
        clock : in std_logic;
        reset : in std_logic;
        start_pulse : in std_logic;
        w1_1, w1_2 : in integer range -128 to 127;
        b1 : in integer range -2147483648 to 2147483647;
        w2_1, w2_2 : in integer range -128 to 127;
        b2 : in integer range -2147483648 to 2147483647;
        img : in std_logic_vector(IMG_DATA_WIDTH-1 downto 0);
        hidden_feature1, hidden_feature2 : in std_logic_vector(15 downto 0);
        w1_addr1, w1_addr2 : out std_logic_vector(W1_ADDR_WIDTH-1 downto 0);
        b1_addr : out std_logic_vector(B1_ADDR_WIDTH-1 downto 0);
        w2_addr1, w2_addr2 : out std_logic_vector(W2_ADDR_WIDTH-1 downto 0);
        b2_addr : out std_logic_vector(B2_ADDR_WIDTH-1 downto 0);
        neuron_activation : out integer range -2147483648 to 2147483647;
        hidden_ram_a1, hidden_ram_a2 : out std_logic_vector(5 downto 0);
        valid_L1, valid_L2, res_valid : out std_logic
    );
        
end processing_elements;

architecture behavioral of processing_elements is
    type enum is (IDLE, L1_LOAD, L1, L1_WRITE, L2_LOAD, L2, L2_WRITE, DONE);
    signal state, state_next : enum;
    signal res_valid_i, valid_L1_next, valid_L2_next, res_valid_next : std_logic;
    signal neuron_activation_i, neuron_activation_i_next : integer range -2147483648 to 2147483647;
    signal weight_index, weight_index_next : unsigned(15 downto 0);
    signal feature_index, feature_index_next : unsigned(9 downto 0);
    signal bias_index, bias_index_next : unsigned(5 downto 0);
begin

    
            
    process (clock)
    begin
        if rising_edge(clock) then
            if reset='1' then
                state <= IDLE;
                weight_index <= to_unsigned(0, 16);
                feature_index <= to_unsigned(0, 10);
                bias_index <= to_unsigned(0, 6);
                neuron_activation_i <= 0;
                valid_L1 <= '0';
                valid_L2 <= '0';
                res_valid_i <= '0';
            else
                state <= state_next;
                weight_index <= weight_index_next;
                feature_index <= feature_index_next;
                bias_index <= bias_index_next;
                neuron_activation_i <= neuron_activation_i_next;
                valid_L1 <= valid_L1_next;
                valid_L2 <= valid_L2_next;
                res_valid_i <= res_valid_next;
            end if;
        end if;
    end process;
    
    process (
        state, 
        start_pulse,
        bias_index,
        feature_index,
        weight_index,
        neuron_activation_i,
        img,
        b1,
        w1_1,
        w1_2,
        b2,
        w2_1,
        w2_2,
        hidden_feature1,
        hidden_feature2,
        res_valid_i
   )
        variable neuron_activation_t : integer range -2147483648 to 2147483647;
    begin
        state_next <= state;
        neuron_activation_i_next <= neuron_activation_i;
        bias_index_next <= bias_index;
        feature_index_next <= feature_index;
        weight_index_next <= weight_index;
        valid_L1_next <= '0';
        valid_L2_next <= '0';
        res_valid_next <= res_valid_i;
        case (state) is
            when IDLE =>
                if (start_pulse='1') then
                    state_next <= L1_LOAD;
                    bias_index_next <= to_unsigned(0, 6);
                    feature_index_next <= to_unsigned(0, 10);
                    weight_index_next <= to_unsigned(0, 16);
                    res_valid_next <= '0';
                end if;
            when L1_LOAD =>
                neuron_activation_i_next <= 0;
                weight_index_next <= weight_index + 2;
                state_next <= L1;
            when L1 =>
                neuron_activation_t := neuron_activation_i;
                
                if (feature_index = to_unsigned(0, 10)) then
                    neuron_activation_t := b1;
                end if;
                
                if (img(to_integer(feature_index)) = '1') then
                    neuron_activation_t := neuron_activation_t + w1_1;
                end if;
                
                if (img(to_integer(feature_index+1)) = '1') then
                    neuron_activation_t := neuron_activation_t + w1_2;
                end if;
                
                neuron_activation_i_next <= neuron_activation_t;
                
                weight_index_next <= weight_index + 2;
                feature_index_next <= feature_index + 2;
                
                if (feature_index = to_unsigned(782, 10)) then
                    valid_L1_next <= '1';
                    weight_index_next <= weight_index;
                    state_next <= L1_WRITE;
                end if;
                
            when L1_WRITE =>
                feature_index_next <= to_unsigned(0, 10);
                
                if (bias_index=to_unsigned(63, 6)) then
                    bias_index_next <= to_unsigned(0, 6);
                    weight_index_next <= to_unsigned(0, 16);
                    state_next <= L2_LOAD;
                else
                    bias_index_next <= bias_index + 1;
                    state_next <= L1_LOAD;
                end if;
                
            when L2_LOAD =>
            
                neuron_activation_i_next <= 0;
                weight_index_next <= weight_index + 2;
                state_next <= L2;
                
            when L2 =>
                neuron_activation_t := neuron_activation_i;
                
                if (feature_index = to_unsigned(0, 10)) then
                    neuron_activation_t := b2;
                end if;
                
                neuron_activation_t := neuron_activation_t + (to_integer(unsigned(hidden_feature1)) * w2_1);
                neuron_activation_t := neuron_activation_t + (to_integer(unsigned(hidden_feature2)) * w2_2);
                
                neuron_activation_i_next <= neuron_activation_t;
                
                feature_index_next <= feature_index + 2;
                weight_index_next <= weight_index + 2;
                
                if (feature_index = to_unsigned(62, 10)) then
                    valid_L2_next <= '1';
                    weight_index_next <= weight_index;
                    state_next <= L2_WRITE;
                end if;
                
            when L2_WRITE =>
            
                feature_index_next <= to_unsigned(0, 10);
                
                if (bias_index = to_unsigned(9, 6)) then
                    res_valid_next <= '1';
                    weight_index_next <= to_unsigned(0, 16);
                    bias_index_next <= to_unsigned(0, 6);
                    state_next <= DONE;
                else
                    bias_index_next <= bias_index + 1;
                    state_next <= L2_LOAD;
                end if;
                
            when DONE =>
                state_next <= IDLE;
        end case;
    end process;
    
    neuron_activation <= neuron_activation_i;
    
    hidden_ram_a1 <= std_logic_vector(bias_index) when state=L1 or state=L1_WRITE else std_logic_vector(feature_index(5 downto 0));
    hidden_ram_a2 <= std_logic_vector(feature_index(5 downto 0) + 1);
    
    w1_addr1 <= std_logic_vector(weight_index) when (state=L1 or state=L1_LOAD) and weight_index /= to_unsigned(50176, 16) else (others => '0');
    w1_addr2 <= std_logic_vector(weight_index + 1) when (state=L1 or state=L1_LOAD) and weight_index /= to_unsigned(50176, 16) else (0 => '1', others => '0');
    b1_addr <= std_logic_vector(bias_index) when state=L1_WRITE or state=L1 or state=L1_LOAD else (others => '0');
    w2_addr1 <= std_logic_vector(weight_index(W2_ADDR_WIDTH-1 downto 0)) when (state=L2 or state=L2_LOAD) and weight_index /= to_unsigned(640, 16) else (others => '0');
    w2_addr2 <= std_logic_vector(weight_index(W2_ADDR_WIDTH-1 downto 0) + 1) when (state=L2 or state=L2_LOAD) and weight_index /= to_unsigned(640, 16) else (0 => '1', others => '0');
    b2_addr <= std_logic_vector(bias_index(B2_ADDR_WIDTH-1 downto 0)) when state=L2_WRITE or state=L2 or state=L2_LOAD else (others => '0');
    
    res_valid <= res_valid_i;
end behavioral;
