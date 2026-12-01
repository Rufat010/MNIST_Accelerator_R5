----------------------------------------------------------------------------------
-- Company: 
-- Engineer: 
-- 
-- Create Date: 10/19/2026 08:38:50 PM
-- Design Name: 
-- Module Name: rom_sp - arch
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
use STD.TEXTIO.ALL;
use IEEE.STD_LOGIC_TEXTIO.ALL;

-- Uncomment the following library declaration if using
-- arithmetic functions with Signed or Unsigned values
--use IEEE.NUMERIC_STD.ALL;

-- Uncomment the following library declaration if instantiating
-- any Xilinx leaf cells in this code.
--library UNISIM;
--use UNISIM.VComponents.all;

entity rom_sp is
    generic (
        ADDR_WIDTH : integer := 6;
        DATA_WIDTH : integer := 32;
        DEPTH : integer := 64;
        READ_TYPE : string := "H";
        MEM_FILE : string := "../imports/fpga_export/b1.mem"
    );
    port (
        clock : in std_logic;
        ra : in std_logic_vector(ADDR_WIDTH-1 downto 0);
        rout : out std_logic_vector(DATA_WIDTH-1 downto 0)
    );
end rom_sp;

architecture arch of rom_sp is
    type rom_type is array (0 to DEPTH - 1) of
        std_logic_vector(DATA_WIDTH-1 downto 0);
        
    impure function init_rom(
        filename : string
    ) return rom_type is
    
        file rom_file : text is in filename;
        variable file_line : line;
        variable rom_data : rom_type;
        variable decimal_value : integer; 
    begin
        for i in rom_type'range loop
            readline(rom_file, file_line);
            if (READ_TYPE = "H") then
                hread(file_line, rom_data(i));
            elsif (READ_TYPE = "D") then
                read(file_line, decimal_value);
                rom_data(i) := std_logic_vector(to_unsigned(decimal_value, DATA_WIDTH));
            elsif (READ_TYPE = "B") then
                read(file_line, rom_data(i));
            end if;
        end loop;
        
        return rom_data;
    end function;
    
    signal rom : rom_type := init_rom(MEM_FILE);
    
    attribute rom_style : string;
    attribute rom_style of rom : signal is "block";
        
begin

    process(clock)
    begin
        if rising_edge(clock) then
            rout <= rom(to_integer(unsigned(ra)));
        end if;
    end process;


end arch;

architecture width_banked of rom_sp is
    constant PORT_WIDTH : integer := 32;
    constant NUM_BANKS : integer := (DATA_WIDTH + (PORT_WIDTH * 2) - 1) / (PORT_WIDTH * 2);
    
    type rom_type is array (0 to 2*DEPTH-1) of
        std_logic_vector(PORT_WIDTH-1 downto 0);
        
    type bank_output_type is array (0 to NUM_BANKS-1) of
        std_logic_vector(PORT_WIDTH-1 downto 0);
        
        
    impure function init_bank(
        filename : string;
        bank_index : integer
    ) return rom_type is
        file rom_file : text is in filename;
        variable file_line : line;
        variable line_data : std_logic_vector(DATA_WIDTH-1 downto 0);
        variable rom_data : rom_type := (others => (others => '0'));
        constant BASE_BIT : integer := bank_index * PORT_WIDTH * 2;
    begin
    
        for i in 0 to DEPTH-1 loop
            readline(rom_file, file_line);
            read(file_line, line_data);
            
            rom_data(2*i) := (others => '0');
            rom_data(2*i+1) := (others => '0');
            
            for j in 0 to PORT_WIDTH-1 loop
                if (j + BASE_BIT < DATA_WIDTH) then
                    rom_data(2*i)(j) := line_data(j + BASE_BIT);
                end if;
            end loop;
            
            for j in 0 to PORT_WIDTH-1 loop
                if (BASE_BIT + PORT_WIDTH + j < DATA_WIDTH) then
                    rom_data(2*i+1)(j) := line_data(j + PORT_WIDTH + BASE_BIT);
                end if;
            end loop;
        end loop;
        return rom_data;
    end function;
        
    signal banks_a, banks_b : bank_output_type;
begin

    banks : for B in 0 to NUM_BANKS-1 generate
        constant BASE_BIT : integer := B * PORT_WIDTH * 2;
        signal rom : rom_type := init_bank(MEM_FILE, B);
    begin
    
        process (clock)
            variable addr : integer;
        begin
            if rising_edge(clock) then
                addr := to_integer(unsigned(ra));
                
                banks_a(B) <= rom(2*addr);
                banks_b(B) <= rom(2*addr + 1);
            end if;
        end process;
        
        a_full : if BASE_BIT + PORT_WIDTH <= DATA_WIDTH generate
            rout(BASE_BIT+PORT_WIDTH-1 downto BASE_BIT) <= banks_a(B);
        end generate;
        
        -- Final bank may have fewer than 32 bits (784 mod 64 = 16).
        a_partial : if BASE_BIT < DATA_WIDTH and BASE_BIT + PORT_WIDTH > DATA_WIDTH generate
            rout(DATA_WIDTH-1 downto BASE_BIT) <= banks_a(B)(DATA_WIDTH-BASE_BIT-1 downto 0);
        end generate;

        b_full : if BASE_BIT + (PORT_WIDTH * 2) <= DATA_WIDTH generate
            rout(BASE_BIT+(PORT_WIDTH*2)-1 downto BASE_BIT+PORT_WIDTH) <= banks_b(B);
        end generate;
        
        b_partial : if BASE_BIT + (PORT_WIDTH * 2) > DATA_WIDTH and BASE_BIT + PORT_WIDTH <= DATA_WIDTH generate
            rout(DATA_WIDTH-1 downto BASE_BIT+PORT_WIDTH) <= banks_b(B)(DATA_WIDTH-BASE_BIT-PORT_WIDTH-1 downto 0);
        end generate; 
    
    end generate;

end width_banked;
