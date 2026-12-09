-- Progetto Reti Logiche A.A. 2023-2024 Gazzola Miglierina

library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
use std.textio.all;

entity project_reti_logiche is
    port (
            i_clk : in std_logic;
            i_rst : in std_logic;
            i_start : in std_logic;
            i_add : in std_logic_vector(15 downto 0);
            i_k   : in std_logic_vector(9 downto 0);
            
            o_done : out std_logic;
            
            o_mem_addr : out std_logic_vector(15 downto 0);
            i_mem_data : in  std_logic_vector(7 downto 0);
            o_mem_data : out std_logic_vector(7 downto 0);
            o_mem_we   : out std_logic;
            o_mem_en   : out std_logic
        );  
end project_reti_logiche;

architecture prl of project_reti_logiche is

    signal isZero, load_r0, load_r1, load_r2, load_r3, out_sel, r0_init_sel, r3_init_sel, counter_zero, newSeq : std_logic;
    signal cred_to_mux, val_to_mux : std_logic_vector(7 downto 0);
    signal cred_5 : std_logic_vector(4 downto 0);
    
    

    component add_counter is
            port(
                    i_addr : in std_logic_vector(15 downto 0);
                    r0_load, r0_init, i_clock : in std_logic := '0';
                    o_addr : out std_logic_vector(15 downto 0)
                );
    end component;
    component values is
            port(
                    i_mem_data: in std_logic_vector(7 downto 0);
                    io_outData: inout std_logic_vector(7 downto 0);
                    io_isZero: inout std_logic;
                    r1_load, i_newSeq ,i_clock: in std_logic := '0';
                   
                    start: in std_logic
                 );
    end component;
    component credibility is
    port(
                    i_zero : in std_logic;
                    r2_load, i_newSeq ,i_clock : in std_logic;
                    io_cred : inout std_logic_vector(4 downto 0)
        );
    end component;
    component mux_8 is
       port (
                   i_sel : in std_logic := '0';
                   i_data1, i_data2 : in std_logic_vector(7 downto 0);                  
                   o_data : out std_logic_vector(7 downto 0)
           );
    end component;
    component state_machine is
    port (
            i_strt, i_reset, i_clock, i_counter_zero: in std_logic;
            o_r0, o_r1, o_r2, o_r3, o_en, o_we, o_r0_init, o_r3_init, o_sel, o_done, o_newSeq: out std_logic
         );
    end component;
    component seq_counter is
    port (
            i_length : in std_logic_vector(9 downto 0);
            i_r3_load, i_clock, i_select : in std_logic;
            o_donesequence : out std_logic
        );
    end component;

    begin
    cred_to_mux <= "000" & cred_5;
    u0: add_counter port map ( i_addr => i_add, o_addr => o_mem_addr, r0_load => load_r0, r0_init => r0_init_sel, i_clock => i_clk);
    u1: values port map(start=> i_start, i_mem_data => i_mem_data, io_isZero => isZero, io_outData => val_to_mux, r1_load => load_r1, i_clock => i_clk, i_newSeq => newSeq);
    u2: credibility port map( i_zero => isZero, r2_load => load_r2, io_cred => cred_5, i_clock => i_clk, i_newSeq => newSeq);
    u3: mux_8 port map( i_sel => out_sel, i_data1 => val_to_mux, i_data2 => cred_to_mux, o_data => o_mem_data);
    u4: state_machine port map(i_strt => i_start, i_reset => i_rst, i_clock => i_clk, i_counter_zero => counter_zero, --i_length => i_k, 
                                o_r0 => load_r0, o_r1 => load_r1, o_r2 => load_r2, o_r3 => load_r3, o_en => o_mem_en, o_we => o_mem_we,
                                o_r0_init => r0_init_sel, o_r3_init => r3_init_sel, o_sel => out_sel, o_done => o_done, o_newSeq => newSeq);
    u5: seq_counter port map(i_length => i_k, i_r3_load => load_r3, i_clock => i_clk, i_select => r3_init_sel, o_donesequence => counter_zero);

end prl;

library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
use std.textio.all;

entity add_counter is
    port(
            i_addr : in std_logic_vector(15 downto 0);
            r0_load, r0_init, i_clock: in std_logic;
            o_addr : out std_logic_vector(15 downto 0)
        );
end add_counter;

architecture add_counter of add_counter is
    signal mux_to_reg, reg_to_add, add_to_mux : std_logic_vector(15 downto 0);
    
    begin
        r0: process(i_clock)
        begin
            if rising_edge(i_clock) then
                if r0_load = '1' then
                    reg_to_add <= mux_to_reg;
                    o_addr <= mux_to_reg;
                end if;
            end if;
        end process;
        
        plus1: process(i_clock,reg_to_add)
        begin
            add_to_mux <= STD_LOGIC_VECTOR(UNSIGNED(reg_to_add) + 1);
        end process;
        
        mux0: process(i_clock, i_addr, add_to_mux,r0_init)
        begin
                case r0_init is
                    when '0' =>
                        mux_to_reg <= i_addr;
                    when others =>
                        mux_to_reg <= add_to_mux;
                end case;
        end process;
      
end add_counter;

library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
use std.textio.all;

entity values is
    port(
            i_mem_data: in std_logic_vector(7 downto 0);
            io_outData: inout std_logic_vector(7 downto 0) := "00000000";
            io_isZero : inout std_logic;
            r1_load, i_newSeq ,i_clock: in std_logic;
            start: in std_logic
         );
end values;

architecture values of values is
    signal r1_to_mux: std_logic_vector(7 downto 0) := "00000000";
    begin
        
        r1: process(i_clock, io_outData)
        begin
            if rising_edge(i_clock) then
                if i_newSeq = '1' then
                    r1_to_mux <= "00000000";
                else    
                    if r1_load = '1' then
                        r1_to_mux <= io_outData;
                    end if;
                end if;
            end if;
        end process;
        
        mux1: process(i_clock, r1_to_mux, i_mem_data, io_isZero)
        begin
                case io_isZero is
                    when '0'=>
                        io_outData <= i_mem_data;
                    when others =>
                        io_outData <= r1_to_mux;
                end case;
        end process;
        
        equals0: process(i_clock, i_mem_data, start)
        begin
                if(i_mem_data="00000000" and start = '1') then
                    io_isZero <= '1';
                else
                    io_isZero <= '0';
                end if;
        end process;
    
end values;

library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
use std.textio.all;

entity credibility is
    port(
            i_zero : in std_logic;
            r2_load, i_newSeq ,i_clock : in std_logic;
            io_cred : inout std_logic_vector(4 downto 0) := "00000"
        );
end credibility;

architecture cred_arch of credibility is
    signal mux3_to_r2, minus1_to_mux4, r2_to_mux4_minus1: std_logic_vector(4 downto 0) := "00000";
   
    
    begin
        r2: process(i_clock)
        begin
            if rising_edge(i_clock) then
                if i_newSeq = '1' then
                    r2_to_mux4_minus1 <= "00000";
                else    
                    if r2_load = '1' then
                        r2_to_mux4_minus1 <= mux3_to_r2;
                    end if;
                end if;    
            end if;
        end process;
        
        mux2: process(i_clock, io_cred, i_zero)
        begin
                case i_zero is
                    when '0' =>
                        mux3_to_r2 <= std_logic_vector(to_unsigned(31, 5));
                    when others =>
                        mux3_to_r2 <= io_cred;
                        
                end case;
        end process;
        
        mux3: process(i_clock)
        begin
            if rising_edge(i_clock) then
                case i_zero is
                    when '0' =>
                        io_cred <= r2_to_mux4_minus1;
                    when others =>
                        io_cred <= minus1_to_mux4;
                end case;
            end if;
        end process;
    
        minus1: process(i_clock)
        begin
            if rising_edge(i_clock) then
                if unsigned(r2_to_mux4_minus1) = 0 then
                    minus1_to_mux4 <= "00000";
                else
                    minus1_to_mux4 <= std_logic_vector(unsigned(r2_to_mux4_minus1)-1);
                end if;
            end if;
        end process;

end cred_arch;

library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
use std.textio.all;

entity state_machine is
    port (
            i_strt, i_reset, i_clock, i_counter_zero: in std_logic;
            o_r0, o_r1, o_r2, o_r3, o_en, o_we, o_r0_init, o_r3_init, o_sel, o_done, o_newSeq: out std_logic
            
         );
end state_machine;

architecture fsm_arch of state_machine is
    type state_type is (s0, s1, s2, s3, s4, s5, s6, s7);
    signal CURRENT_STATE, NEXT_STATE: state_type;
  
    begin
        states: process(CURRENT_STATE, i_strt, i_counter_zero) is
        begin
            case CURRENT_STATE is
                when s0 => --init
                    o_r0 <= '0';
                    o_r1 <= '0';
                    o_r2 <= '0';
                    o_r3 <= '0';
                    o_r0_init <= '0';
                    o_r3_init <= '0';
                    o_sel <= '0';
                    o_done <= '0';
                    o_en <= '0';
                    o_we <= '0';
                    o_newSeq <= '1';
                    
                    if i_strt = '1' then
                        NEXT_STATE <= s1;
                    else
                        NEXT_STATE <= s0;
                    end if;
                    
                 when s1 => --initial address, initial value of k
                    o_r0 <= '1';
                    o_r1 <= '0';
                    o_r2 <= '0';
                    o_r3 <= '1';
                    o_r0_init <= '0';
                    o_r3_init <= '0';
                    o_sel <= '0';
                    o_done <= '0';
                    o_en <= '1';
                    o_we <= '0';
                    o_newSeq <= '0';
                    NEXT_STATE <= s2;
                    
                 when s2 => -- read val
                    o_r0 <= '0';
                    o_r1 <= '0';
                    o_r2 <= '0';
                    o_r3 <= '1';
                    o_r0_init <= '1';
                    o_r3_init <= '1';
                    o_sel <= '0';
                    o_done <= '0';
                    o_en <= '1';
                    o_we <= '0';
                    o_newSeq <= '0';
                    NEXT_STATE <= s3;
                    
                 when s3 => -- read val
                    o_r0 <= '0';
                    o_r1 <= '1';
                    o_r2 <= '1';
                    o_r3 <= '0';
                    o_r0_init <= '1';
                    o_r3_init <= '1';
                    o_sel <= '0';
                    o_done <= '0';
                    o_en <= '1';
                    o_we <= '0';
                    o_newSeq <= '0';
                    NEXT_STATE <= s4;
                    
                 when s4 => --write val
                    o_r0 <= '1';
                    o_r1 <= '0';
                    o_r2 <= '0';
                    o_r3 <= '0';
                    o_r0_init <= '1';
                    o_r3_init <= '1';
                    o_sel <= '0';
                    o_done <= '0';
                    o_en <= '1';
                    o_we <= '1';
                    o_newSeq <= '0';
                    NEXT_STATE <= s5;
                    
                 when s5 => --write cred
                    o_r0 <= '1';
                    o_r1 <= '0';
                    o_r2 <= '0';
                    o_r3 <= '0';
                    o_r0_init <= '1';
                    o_r3_init <= '1';
                    o_sel <= '1';
                    o_done <= '0';
                    o_en <= '1';
                    o_we <= '1';
                    o_newSeq <= '0';
                    NEXT_STATE <= s6;
                    
                 when s6 => --read address
                    o_r0 <= '0';
                    o_r1 <= '0';
                    o_r2 <= '0';
                    o_r3 <= '0';
                    o_r0_init <= '1';
                    o_r3_init <= '1';
                    o_sel <= '0';
                    o_done <= '0';
                    o_en <= '1';
                    o_we <= '0';
                    o_newSeq <= '0';
                    
                    if(i_counter_zero = '1') then
                        NEXT_STATE <= s7;
                    else
                        NEXT_STATE <= s2;    
                    end if;
                    
                 when s7 =>
                    o_r0 <= '0';
                    o_r1 <= '0';
                    o_r2 <= '0';
                    o_r3 <= '0';
                    o_r0_init <= '0';
                    o_r3_init <= '0';
                    o_sel <= '0';
                    o_en <= '0';
                    o_we <= '0';
                    o_done <= '1';
                    o_newSeq <= '0';
                    
                    if i_strt = '0' then
                        NEXT_STATE <= s0;
                    else
                        NEXT_STATE <= s7;    
                    end if;
                       
            end case;
        end process;
        
        transition: process(i_clock, i_reset) is
        begin
            if(rising_edge(i_clock)) then
                if(i_reset = '1') then
                        CURRENT_STATE <= S0;
                    else
                        CURRENT_STATE <= NEXT_STATE;
                    end if;              
            end if;
        end process;
        
end fsm_arch;

library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;   
use std.textio.all;

entity seq_counter is
    port (
            i_length : in std_logic_vector(9 downto 0);
            i_r3_load, i_clock, i_select : in std_logic;
            o_donesequence : out std_logic
        );
end seq_counter;

architecture seq_counter_arch of seq_counter is
    signal sub_to_mux, reg3_to_sub, mux_to_reg3 : std_logic_vector(9 downto 0);
    begin
        
        mux4: process(i_clock, i_select, sub_to_mux, i_length)
        begin
            case i_select is
            when '1' =>
                mux_to_reg3 <= sub_to_mux;
            when others =>
                mux_to_reg3 <= i_length;
            end case;
        end process;
                        
        r3: process(i_clock)
        begin
            if rising_edge(i_clock) then
                if i_r3_load = '1'then
                    reg3_to_sub <= mux_to_reg3;    
                end if;
                if reg3_to_sub = "0000000000" then
                    o_donesequence <= '1';
                else
                    o_donesequence <= '0';
                end if;
            end if;
        end process;
        
        minus1: process(i_clock, reg3_to_sub)
        begin
            if reg3_to_sub = "0000000000" then
                sub_to_mux <= reg3_to_sub;
            else
                sub_to_mux <= STD_LOGIC_VECTOR(UNSIGNED(reg3_to_sub) - 1);
            end if;      
        end process;
            
end seq_counter_arch;        

library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
use std.textio.all;

entity mux_8 is
    port (
            i_sel : in std_logic;
            i_data1, i_data2 : in std_logic_vector(7 downto 0);                  
            o_data : out std_logic_vector(7 downto 0)
    );
end mux_8; 

architecture mux of mux_8 is
    begin
        o_data <= i_data1 when (i_sel='0') else
                  i_data2 when (i_sel='1');
end mux;
