library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
use std.textio.all;
use std.env.all;
use work.r5_probe_pkg.all;

-- R5 extension of the team's existing top_tb. Drives the real top-level button,
-- debouncer, memories, processing elements, ReLU, argmax and result handler.
entity top_tb is
    generic (
        NUM_IMAGES : positive := 256;
        DEBOUNCE_BITS : positive := 4;
        GOLDEN_DIR : string := "../../sim_1/golden";
        CORE_TIMEOUT : positive := 30000
    );
end top_tb;

architecture tb_arch of top_tb is
    constant CLK_PERIOD : time := 10 ns;
    constant BUTTON_CYCLES : positive := 4 * (2**DEBOUNCE_BITS) + 8;
    type integer_array is array (natural range <>) of integer;
    impure function load_values(name : string; n : positive) return integer_array is
        file f : text open read_mode is name;
        variable l : line;
        variable a : integer_array(0 to n-1);
        variable good : boolean;
    begin
        for i in a'range loop
            assert not endfile(f) report "Missing golden value in " & name severity failure;
            readline(f,l);
            read(l,a(i),good);
            assert good report "Invalid golden integer in " & name severity failure;
        end loop;
        assert endfile(f) report "Extra golden values in " & name severity failure;
        return a;
    end;
    constant GOLD_H : integer_array := load_values(GOLDEN_DIR & "/hidden.txt",256*64);
    constant GOLD_Z : integer_array := load_values(GOLDEN_DIR & "/logits.txt",256*10);
    constant GOLD_P : integer_array := load_values(GOLDEN_DIR & "/predictions.txt",256);
    constant LABELS : integer_array := load_values("../imports/sim_data/labels.mem",256);
    signal clock : std_logic := '0';
    signal reset, start : std_logic := '0';
    signal valid, match : std_logic;
    signal number : std_logic_vector(3 downto 0);
    signal img_addr : std_logic_vector(7 downto 0) := (others=>'0');
    signal hidden_count : natural := 0;
    signal logit_count : natural := 0;
    signal start_count : natural := 0;
    signal core_start_time : time := 0 ns;
begin
    assert NUM_IMAGES >= 16 and NUM_IMAGES <= 256
        report "R5 requires 16..256 images" severity failure;
    assert DEBOUNCE_BITS <= 20 report "Use debounce bits <= 20" severity failure;
    clock <= not clock after CLK_PERIOD/2;
    u0 : entity work.top(structural)
        generic map (DEBOUNCE_BITS => DEBOUNCE_BITS)
        port map (clock=>clock,reset=>reset,start=>start,img_addr=>img_addr,
                  number=>number,valid=>valid,match=>match);

    -- Sample BEFORE the rising-edge updates: these are the actual hidden-RAM
    -- write inputs and the logit consumed by arg_max at this clock edge.
    monitor : process(clock)
        variable image_index, index, got, expected : integer;
        variable active : boolean := false;
    begin
        if rising_edge(clock) then
            if reset='1' then
                hidden_count <= 0;
                logit_count <= 0;
                start_count <= 0;
                active := false;
            elsif core_start='1' then
                assert not active or (hidden_count=64 and logit_count=10)
                    report "Restart before previous inference completed" severity failure;
                assert not is_x(image_bits) report "Unknown bit in image ROM output" severity failure;
                hidden_count <= 0;
                logit_count <= 0;
                start_count <= start_count + 1;
                core_start_time <= now;
                active := true;
            elsif active then
                image_index := to_integer(unsigned(img_addr));
                if hidden_valid='1' then
                    assert not is_x(hidden_index & hidden_value)
                        report "Unknown hidden value/address" severity failure;
                    index := to_integer(unsigned(hidden_index));
                    assert hidden_count < 64 and index=hidden_count
                        report "Missing, duplicate or out-of-order hidden write" severity failure;
                    got := to_integer(unsigned(hidden_value));
                    expected := GOLD_H(image_index*64+index);
                    assert got=expected report "R5 hidden mismatch image=" & integer'image(image_index)
                        & " index=" & integer'image(index) & " got=" & integer'image(got)
                        & " expected=" & integer'image(expected) severity failure;
                    if image_index=0 then
                        report "R5 hidden[" & integer'image(index) & "] got=" & integer'image(got)
                            & " expected=" & integer'image(expected) & " PASS";
                    end if;
                    hidden_count <= hidden_count + 1;
                end if;
                if logit_valid='1' then
                    assert hidden_count=64 report "Logits before 64 hidden writes" severity failure;
                    assert not is_x(logit_index) report "Unknown logit address" severity failure;
                    index := to_integer(unsigned(logit_index));
                    assert logit_count < 10 and index=logit_count
                        report "Missing, duplicate or out-of-order logit" severity failure;
                    expected := GOLD_Z(image_index*10+index);
                    assert logit_value=expected report "R5 logit mismatch image=" & integer'image(image_index)
                        & " index=" & integer'image(index) & " got=" & integer'image(logit_value)
                        & " expected=" & integer'image(expected) severity failure;
                    if image_index=0 then
                        report "R5 logit[" & integer'image(index) & "] got=" & integer'image(logit_value)
                            & " expected=" & integer'image(expected) & " PASS";
                    end if;
                    logit_count <= logit_count + 1;
                end if;
            end if;
        end if;
    end process;

    stimulus : process
        variable predicted_digit, correct_labels, elapsed, latency : natural := 0;
        variable expected_match : std_logic;
        procedure tick is
        begin
            wait until rising_edge(clock);
            wait for 1 ns; -- registered top-level results have settled
        end;
    begin
        reset <= '1';
        for i in 1 to 5 loop tick; end loop;
        reset <= '0';
        tick;
        for image_index in 0 to NUM_IMAGES-1 loop
            img_addr <= std_logic_vector(to_unsigned(image_index,8));
            for i in 1 to 3 loop tick; end loop;
            assert valid='0' report "Stale valid result before start" severity failure;
            start <= '1';
            elapsed := 0;
            -- Wait for a fresh accepted start; bounded even if the button breaks.
            while start_count /= image_index+1 loop
                tick;
                elapsed := elapsed+1;
                assert elapsed <= BUTTON_CYCLES report "Start/debounce timeout" severity failure;
            end loop;
            start <= '0';
            elapsed := 0;
            while valid/='1' loop
                tick;
                elapsed := elapsed+1;
                assert elapsed <= CORE_TIMEOUT report "Inference timeout" severity failure;
            end loop;
            latency := (now - 1 ns - core_start_time)/CLK_PERIOD;
            assert hidden_count=64 and logit_count=10
                report "Incomplete intermediate-value coverage" severity failure;
            assert not is_x(number) report "Unknown prediction" severity failure;
            predicted_digit := to_integer(unsigned(number));
            assert predicted_digit=GOLD_P(image_index)
                report "R5 prediction mismatch image=" & integer'image(image_index)
                & " got=" & integer'image(predicted_digit)
                & " expected=" & integer'image(GOLD_P(image_index)) severity failure;
            expected_match := '0';
            if predicted_digit=LABELS(image_index) then
                correct_labels := correct_labels+1;
                expected_match := '1';
            end if;
            assert match=expected_match report "Incorrect label-match LED" severity failure;
            report "R5 image=" & integer'image(image_index) & " prediction=" & integer'image(predicted_digit)
                & " golden=" & integer'image(GOLD_P(image_index))
                & " hidden=64/64 logits=10/10 PASS latency_cycles=" & integer'image(latency);
            -- Release for the full real/shortened debounce duration before restart.
            for i in 1 to BUTTON_CYCLES loop tick; end loop;
        end loop;
        report "R5 PASS images=" & integer'image(NUM_IMAGES)
            & " hidden_checks=" & integer'image(NUM_IMAGES*64)
            & " logit_checks=" & integer'image(NUM_IMAGES*10)
            & " prediction_checks=" & integer'image(NUM_IMAGES)
            & " label_matches=" & integer'image(correct_labels);
        finish;
        wait;
    end process;
end tb_arch;
