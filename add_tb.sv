`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 08/09/2025 12:40:08 PM
// Design Name: 
// Module Name: add_tb
// Project Name: 
// Target Devices: 
// Tool Versions: 
// Description: UVM Verification of a combinational adder
// 
// Dependencies: 
// 
// Revision:
// Revision 0.01 - File Created
// Additional Comments:
// 
//////////////////////////////////////////////////////////////////////////////////



module add(
input [3:0] a,b,
output [4:0] y
    );
  
assign y = a + b;  
  
endmodule
 
////////////////////////////////////////////////////////////
interface add_if();
logic [3:0] a;
logic [3:0] b;
logic [4:0] y;
endinterface


`timescale 1ns/1ps

`include "uvm_macros.svh"
import uvm_pkg::*;

class transaction extends uvm_sequence_item;
  
  rand bit[3:0]a;
  rand bit[3:0]b;
  rand bit[4:0]y;
  
  function new(input string inst="transaction");
               super.new(inst);
               endfunction
               
  `uvm_object_utils_begin(transaction)
   `uvm_field_int(a,UVM_DEFAULT)
   `uvm_field_int(b,UVM_DEFAULT)           
   `uvm_field_int(y,UVM_DEFAULT)
   `uvm_object_utils_end
               
               endclass
               
 class sequence1 extends uvm_sequence#(transaction);
   `uvm_object_utils(sequence1)
     
     transaction t;
     function new(input string inst="seq1");
       super.new(inst);
     endfunction
     
     virtual task body();
       t=transaction::type_id::create("t");
       
       repeat(10)
       begin
         start_item(t);
         t.randomize();
         `uvm_info("SEQ1",$sformatf("Data sent to DRIVER a:%0d, b:%0d",t.a,t.b),UVM_NONE);
         finish_item(t);
       end
     endtask
     endclass
     
     class driver extends uvm_driver#(transaction);
       `uvm_component_utils(driver)
       
       function new(input string path="driver",uvm_component parent=null);
         super.new(path,parent);
       endfunction
       
     transaction dc; //container for the receiving transaction
      virtual add_if aif;
       
       virtual function void build_phase(uvm_phase phase);
         super.build_phase(phase);
         dc = transaction::type_id::create("dc");
      
         if(!uvm_config_db#(virtual add_if)::get(this,"","aif",aif))
           `uvm_error("DRV","Unable to get access to uvm_config_db"); //simulation exits if error is encountered
       endfunction
       
       virtual task run_phase(uvm_phase phase);
        forever begin
          seq_item_port.get_next_item(dc);
          aif.a<= dc.a; //using non-blocking so that data gets applied at correct edge of clock
          aif.b<= dc.b;
          `uvm_info ("DRV",$sformatf("Data applied to DUT a:%0d, b:%0d",dc.a,dc.b),UVM_NONE);
          seq_item_port.item_done();
          #10; //each new sequence applied after 10 ns
        end
       endtask
     endclass
     
   
     //Monitor will pick the response from the DUT and send it via an analysis port to scoreboard
     
     class monitor extends uvm_monitor;
       `uvm_component_utils(monitor)
       
       uvm_analysis_port#(transaction) send;
       function new(input string path="monitor",uvm_component parent=null);
         super.new(path,parent);
         send = new("send",this); // this here means that parent of the analysis port is monitor
       endfunction
       
     transaction t;
     virtual interface add_if aif;
       
       virtual function void build_phase(uvm_phase phase);
         super.build_phase(phase);
         t= transaction::type_id::create("t");
         if(!uvm_config_db#(virtual add_if)::get(this,"","aif",aif))
           `uvm_error("MON","Unable to get access of uvm_config_db");
       endfunction
       
       virtual task run_phase(uvm_phase phase);
        forever begin
         #10
         t.a=aif.a;
         t.b=aif.b;
         t.y=aif.y;
          `uvm_info("MON",$sformatf("Data send to scoreboard a:%0d, b:%0d,y:%0d",t.a,t.b,t.y),UVM_NONE);
          send.write(t); //sending this data to scoreboard
        end
       endtask
       endclass
       
       
       class scoreboard extends uvm_scoreboard;
         `uvm_component_utils(scoreboard)
         
         uvm_analysis_imp#(transaction,scoreboard) rcv;
         transaction t; //to store the data collected from DUT
         
         function new(input string path="sco",uvm_component parent =null);
           super.new(path,parent);
           rcv= new("rcv",this);
         endfunction
       
         virtual function void build_phase(uvm_phase phase);
           super.build_phase(phase);
           t=transaction::type_id::create("t");
         endfunction
         
         virtual function void write(transaction tr);
           t=tr;
           `uvm_info("SCO",$sformatf("Data received from Monitor a:%0d ,b:%0d and y:%0d",t.a,t.b,t.y),UVM_NONE);
           
           if (t.y == (t.a +t.b))
             `uvm_info("SCO","Test Passed", UVM_NONE)
           else 
             `uvm_info("SCO","Test Failed",UVM_NONE);
         endfunction
       endclass
       
       class agent extends uvm_agent;
         `uvm_component_utils(agent)
         
         function new(input string path="agent",uvm_component c);
           super.new(path,c);
         endfunction
         
         monitor m;
         driver d;
         uvm_sequencer#(transaction) seqr;
         
         virtual function void build_phase(uvm_phase phase);
           super.build_phase(phase);
           m= monitor::type_id::create("m",this);
           d= driver::type_id::create("d",this);
           seqr= uvm_sequencer#(transaction)::type_id::create("seqr",this);
         endfunction
         
         virtual function void connect_phase(uvm_phase phase);
           d.seq_item_port.connect(seqr.seq_item_export);
         endfunction
       endclass
       
       class env extends uvm_env;
         `uvm_component_utils(env)
         
         function new(input string path="env", uvm_component c);
           super.new(path,c);
         endfunction
         
      agent a;
      scoreboard s;
            
         virtual function void build_phase(uvm_phase phase);
           super.build_phase(phase);
           a=agent::type_id::create("a",this);
           s=scoreboard::type_id::create("s",this);
         endfunction
         
         virtual function void connect_phase(uvm_phase phase);
           super.connect_phase(phase);
           a.m.send.connect(s.rcv);
         endfunction
         
       endclass
       
       class test extends uvm_test;
         `uvm_component_utils(test)
         
         function new(input string path="test",uvm_component c);
           super.new(path,c);
         endfunction
      
         env e;
         sequence1 seq1;
         
         virtual function void build_phase(uvm_phase phase);
           super.build_phase(phase);
           e=env::type_id::create("e",this);
           seq1= sequence1::type_id::create("seq1");
         endfunction
         
         virtual task run_phase(uvm_phase phase);
           phase.raise_objection(this);
           seq1.start(e.a.seqr);
           #50;
           phase.drop_objection(this);
         endtask
       endclass
       
       module add_tb;
         
         add_if aif();
         
         add dut(.a(aif.a),.b(aif.b),.y(aif.y));
         
         initial begin
           $dumpfile("dump.vcd");
           $dumpvars;
         end
         
         initial begin
           uvm_config_db#(virtual add_if)::set(null,"uvm_test_top.e.a*","aif",aif);
           run_test("test");
         end
       endmodule
       
