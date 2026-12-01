-- Simulation-only observations of the original top-level datapath.
-- Analyze before top.vhd in simulation. Synthesis ignores the top-level hooks.
library ieee;
use ieee.std_logic_1164.all;
package r5_probe_pkg is
    signal core_start, hidden_valid, logit_valid : std_logic;
    signal hidden_index : std_logic_vector(5 downto 0);
    signal logit_index : std_logic_vector(3 downto 0);
    signal hidden_value : std_logic_vector(15 downto 0);
    signal logit_value : integer;
    signal image_bits : std_logic_vector(783 downto 0);
end package;
