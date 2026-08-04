// Code your testbench here
// or browse Examples
`timescale 1ns/1ps

module tb_master;

logic         PCLK;      // APB clock
logic         PRESETn;   // Active-low reset
logic         PSEL;      // Slave select
logic         PENABLE;   // Transfer enable (high during ACCESS)
logic         PWRITE;    // 1 = write; 0 = read
logic [7:0]   PADDR;     // Address bus (256 locations -> 8 bits)
logic [31:0]  PWDATA;    // Write data bus
logic [31:0]  PRDATA;    // Read data bus
logic         PREADY;

apb_slave_mem dut (.*);

initial begin 
    PCLK = 1'b0;
    forever #5 PCLK = ~PCLK;
end

initial begin
    $dumpfile("tb_master.vcd");
    $dumpvars(0, tb_master);
end


task automatic drive_slave(
    input logic PSEL_in,
    input logic PENABLE_in,
    input logic PWRITE_in,
    input logic [7:0] PADDR_in,
    input logic [31:0] PWDATA_in = '0
);
    PSEL    = PSEL_in;
    PENABLE = PENABLE_in;
    PWRITE  = PWRITE_in;
    PADDR   = PADDR_in;
    PWDATA  = PWDATA_in;    
endtask //automatic

initial begin 
    PRESETn = 1'b0;
    @ (posedge PCLK);
    #1;
    PRESETn = 1'b1; // When resetting, we get into IDLE State
    @ (posedge PCLK); #1;

    drive_slave(1'b1, 1'b0, 1'b1, 8'hAA, 32'h0000_FFFF); // Setup 
    @ (posedge PCLK); #1;

    drive_slave(1'b1, 1'b1, 1'b1, 8'hAA, 32'h0000_FFFF); // Access
    wait (PREADY == 1'b1);
    @ (posedge PCLK); #1;

    drive_slave(1'b1, 1'b0, 1'b0, 8'hAA); // Setup
    @(posedge PCLK); #1;

    drive_slave(1'b1, 1'b1, 1'b0, 8'hAA); // Access
    wait (PREADY == 1'b1); 
    @(posedge PCLK); #1;

    PRESETn = 1'b0;

    #20;
    $finish;
end

endmodule