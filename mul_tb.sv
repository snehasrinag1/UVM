`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 08/09/2025 12:33:48 PM
// Design Name: 
// Module Name: mul_tb
// Project Name: 
// Target Devices: 
// Tool Versions: 
// Description: 
// 
// Dependencies: 
// 
// Revision:
// Revision 0.01 - File Created
// Additional Comments:
// 
//////////////////////////////////////////////////////////////////////////////////


module mul(
  input [3:0] a,b,
  output [7:0] y
);
   
assign y = a * b;
  
endmodule
 
 
///////////////////////////////////////////
 
interface mul_if;
  logic [3:0] a;
  logic [3:0] b;
  logic [7:0] y;
  
endinterface



`include "uvm_macros.svh"
import uvm_pkg::*;

class transaction extends uvm_sequence_item;
  `uvm_object_utils(transaction)
  
  rand bit [3:0]a;
  rand bit [3:0]b;
  bit [7:0]y;
  
  function new(input string path="transaction");
               super.new(path);
               endfunction
               
               endclass
               
               
class sequence1 extends uvm_sequence#(transaction);
 `uvm_object_utils(sequence1)
 transaction tr;
  
  function new(input string inst="seq1");
    super.new(inst);
  endfunction
  
  virtual task body();
    repeat(15)
      begin
        tr=transaction::type_id::create("tr");
        start_item(tr);
        tr.randomize();
        `uvm_info("SEQ", $sformatf("Data sent a:%0d, b:%0d, y:%0d",tr.a,tr.b,tr.y),UVM_NONE);
         finish_item(tr);
      end
  endtask
endclass
               
 class driver extends uvm_driver#(transaction);
   `uvm_component_utils(driver)
   
   transaction t; //data container for storing data from sequencer
   virtual interface mul_if mif;
   function new(input string path="drv",uvm_component parent=null);
     super.new(path,parent);
   endfunction
   
     virtual function void build_phase(uvm_phase phase);
       super.build_phase(phase);
       if(!uvm_config_db#(virtual mul_if)::get(this,"","mif",mif))
         `uvm_error("DRV","Unable to access Interface");
     endfunction
     
     virtual task run_phase(uvm_phase phase);
       t=transaction::type_id::create("t");
       forever begin
         seq_item_port.get_next_item(t);//sends grant to sequencer
         mif.a<=t.a;
         mif.b<=t.b;
         `uvm_info("DRV", $sformatf("a:%0d ,b:%0d , y:%0d",t.a,t.b,t.y),UVM_NONE);
         seq_item_port.item_done();//sending ack to sequencer
         #20;
       end
     endtask
     endclass
     
     class monitor extends uvm_monitor;
       `uvm_component_utils(monitor)
      
       function new(input string path="mon",uvm_component parent=null);
         super.new(path,parent);
       endfunction
       
       virtual mul_if mif;
       transaction tr;
       uvm_analysis_port#(transaction) send;
       
       virtual function void build_phase(uvm_phase phase);
         super.build_phase(phase);
         tr=transaction::type_id::create("tr");
         send=new("send",this);
         if(!uvm_config_db#(virtual mul_if)::get(this,"","mif",mif))
           `uvm_error("MON","Unable to get access to interface");
       endfunction
       
       virtual task run_phase(uvm_phase phase);
        forever begin
          #20;//wait for driver to send data to DUT
         tr.a=mif.a;
         tr.b=mif.b;
         tr.y=mif.y;
          `uvm_info("MON",$sformatf("Data a:%0d , b:%0d,y:%0d",tr.a,tr.b,tr.y),UVM_NONE);
          send.write(tr); //send data to scoreboard
        end
       endtask
     endclass
   
     class scoreboard extends uvm_scoreboard;
       `uvm_component_utils(scoreboard)
       
       uvm_analysis_imp#(transaction,scoreboard) rcv;
       
       function new(input string path="sco", uvm_component parent=null);
         super.new(path,parent);
       endfunction
       
       virtual function void build_phase(uvm_phase phase);
         super.build_phase(phase);
         rcv=new("rcv",this);
       endfunction
       
       virtual function void write(transaction t);
         if(t.y==(t.a*t.b))
           `uvm_info("SCO",$sformatf("Test Passed -> a:%0d , b:%0d, y:%0d",t.a,t.b,t.y),UVM_NONE)
         else
           `uvm_error("SCO",$sformatf("Test Failed ->a:%0d , b:%0d, y:%0d ",t.a,t.b,t.y));
       endfunction
     endclass
     
   
     
     class agent extends uvm_agent;
       `uvm_component_utils(agent);
      
     driver d;
     monitor m;
     uvm_sequencer#(transaction) seqr;
       
       function new(input string inst="agent",uvm_component parent=null);
         super.new(inst,parent);
       endfunction
       
       virtual function void build_phase(uvm_phase phase);
         super.build_phase(phase);
         d=driver::type_id::create("d",this);
         m=monitor::type_id::create("m",this);
         seqr =uvm_sequencer#(transaction)::type_id::create("seqr",this);
       endfunction
       
       virtual function void connect_phase(uvm_phase phase);
         super.connect_phase(phase);
         d.seq_item_port.connect(seqr.seq_item_export);
       endfunction
     endclass
     
     class env extends uvm_env;
       `uvm_component_utils(env)
       
    agent a;
    scoreboard s;
     
       function new(input string path="sco",uvm_component c);
         super.new(path,c);
       endfunction
       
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
       
       env e;
       sequence1 seq1;
       function new(input string inst="test",uvm_component c);
         super.new(inst,c);
       endfunction
       
       virtual function void build_phase(uvm_phase phase);
         super.build_phase(phase);
         e=env::type_id::create("e",this);
         seq1=sequence1::type_id::create("seq1");
       endfunction
       
       virtual task run_phase(uvm_phase phase);
         phase.raise_objection(this);
         seq1.start(e.a.seqr);
         #20;
         phase.drop_objection(this);
       endtask
     endclass
  
  module mul_tb;
   
    mul_if mif();
    
    mul dut(.a(mif.a),.b(mif.b),.y(mif.y));
    
    
    
    initial begin
      uvm_config_db#(virtual mul_if)::set(null,"*","mif",mif);
      run_test("test");
    end
    
  initial begin
      $dumpfile("dump.vcd");
      $dumpvars;
    end
  endmodule
     