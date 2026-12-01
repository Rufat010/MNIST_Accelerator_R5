----------------------------------------------------------------------------------
-- Company: 
-- Engineer: 
-- 
-- Create Date: 10/12/2026 04:37:25 PM
-- Design Name: 
-- Module Name: rom - arch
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

entity rom is
    generic (
        ADDR_WIDTH : integer := 16;
        DATA_WIDTH : integer := 8;
        DEPTH : integer := 50176;
        BRAM_DEPTH : integer := 4096;
        MEM_FILE : string := "../imports/fpga_export/w1.mem"
    );
    port (
        clock : in std_logic;
        r1_addr : in std_logic_vector(ADDR_WIDTH-1 downto 0);
        r2_addr : in std_logic_vector(ADDR_WIDTH-1 downto 0);
        r1 : out std_logic_vector(DATA_WIDTH-1 downto 0);
        r2 : out std_logic_vector(DATA_WIDTH-1 downto 0)
    );
end rom;

architecture arch of rom is
    type rom_type is array (0 to DEPTH - 1) of
        std_logic_vector(DATA_WIDTH-1 downto 0);
        
    impure function init_rom(
        filename : string
    ) return rom_type is
    
        file rom_file : text is in filename;
        variable file_line : line;
        variable rom_data : rom_type;  
    begin
        for i in rom_type'range loop
            readline(rom_file, file_line);
            hread(file_line, rom_data(i));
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
            r1 <= rom(to_integer(unsigned(r1_addr)));
            r2 <= rom(to_integer(unsigned(r2_addr)));
        end if;
    end process;


end arch;

architecture depth_banked of rom is
    constant NUM_BANKS : integer := (DEPTH + BRAM_DEPTH - 1) / BRAM_DEPTH;
    
    type rom_type is array (0 to BRAM_DEPTH-1) of
        std_logic_vector(DATA_WIDTH-1 downto 0);
    
    type bank_output_type is array (0 to NUM_BANKS - 1) of
        std_logic_vector(DATA_WIDTH-1 downto 0);
        
    impure function init_bank(
        filename : string;
        bank_index : integer
    ) return rom_type is
        file rom_file : text is in filename;
        variable file_line : line;
        variable rom_data : rom_type := (others => (others => '0'));
        constant BASE_ADDR : integer := bank_index * BRAM_DEPTH;
    begin
        for i in 0 to DEPTH-1 loop
            readline(rom_file, file_line);
            
            if ((i >= BASE_ADDR) and (i < (BASE_ADDR + BRAM_DEPTH))) then
                hread(file_line, rom_data(i - BASE_ADDR));
            end if;
        end loop;
        return rom_data;
    end function;
    
    signal r1_banks, r2_banks : bank_output_type;
    signal r1_bank_sel, r2_bank_sel : integer range 0 to NUM_BANKS-1;
    
begin
    
    banks : for B in 0 to NUM_BANKS-1 generate
        constant BASE_ADDR : integer := B * BRAM_DEPTH;
        signal rom : rom_type := init_bank(MEM_FILE, B);
        signal r1_reg, r2_reg : std_logic_vector(DATA_WIDTH-1 downto 0) := (others => '0');
    begin
        process(clock)
            variable addr1, addr2 : integer;
        begin
            if rising_edge(clock) then
                addr1 := to_integer(unsigned(r1_addr));
                addr2 := to_integer(unsigned(r2_addr));
                
                if (addr1 >= BASE_ADDR and addr1 < BASE_ADDR + BRAM_DEPTH) then
                    r1_reg <= rom(addr1 - BASE_ADDR);
                end if;
                if (addr2 >= BASE_ADDR and addr2 < BASE_ADDR + BRAM_DEPTH) then
                    r2_reg <= rom(addr2 - BASE_ADDR);
                end if;
            end if;
        end process;
        
        r1_banks(B) <= r1_reg;
        r2_banks(B) <= r2_reg;
    end generate;
    
    process (clock)
        variable addr1, addr2 : integer;
    begin
        -- Select the bank on the same edge that registers its read data.
        -- Updating on the falling edge selected the next address too early.
        if rising_edge(clock) then
            addr1 := to_integer(unsigned(r1_addr));
            addr2 := to_integer(unsigned(r2_addr));
            r1_bank_sel <= addr1 / BRAM_DEPTH;
            r2_bank_sel <= addr2 / BRAM_DEPTH;
        end if;
    end process;
    
    
    r1 <= r1_banks(r1_bank_sel);
    r2 <= r2_banks(r2_bank_sel); 
                

end depth_banked;
