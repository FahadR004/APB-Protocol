// Code your testbench here
// or browse Examples
`timescale 1ns/1ps

module tb_apb_master;

logic        PCLK;
logic        PRESETn;

logic        start_trans;
logic        write;
logic [7:0]  addr;
logic [31:0] write_data;
logic        done;
logic [31:0] read_data;

logic        PSEL;
logic        PENABLE;
logic        PWRITE;
logic [7:0]  PADDR;
logic [31:0] PWDATA;
logic [31:0] PRDATA;
logic        PREADY;

apb_master dut (.*);

initial begin 
    PCLK = 1'b0;
    forever #5 PCLK = ~PCLK;
end

initial begin
    $dumpfile("tb_apb_master.vcd");
    $dumpvars(0, tb_apb_master);
end

task automatic drive_master_trans(
    input logic        write_in,
    input logic [7:0]  addr_in,
    input logic [31:0] data_in = '0
);
    start_trans <= 1'b1;
    write       <= write_in;
    addr        <= addr_in;
    write_data  <= data_in;

    @(posedge PCLK); #1;
    start_trans <= 1'b0;

    wait (done == 1'b1);
    @(posedge PCLK); #1;
endtask

// Simple Slave Response Simulation 
always_ff @(posedge PCLK or negedge PRESETn) begin
    if (!PRESETn) begin
        PREADY <= 1'b1;
        PRDATA <= 32'h0;
    end else begin
        if (PSEL && PENABLE) begin
            PREADY <= 1'b1; 
            if (!PWRITE) begin
                PRDATA <= 32'hDEAD_BEEF; // Mock read payload from slave
            end
        end
    end
end

initial begin 
    start_trans = 1'b0;
    write       = 1'b0;
    addr        = 8'h00;
    write_data  = 32'h0;

    PRESETn     = 1'b0;
    @(posedge PCLK); #1;
    PRESETn     = 1'b1; 
    @(posedge PCLK); #1;

    drive_master_trans(1'b1, 8'hAA, 32'h0000_FFFF);
  @ (posedge PCLK); #1;

  drive_master_trans(1'b0, 8'hAA); 
  @ (posedge PCLK); #1;

    PRESETn     = 1'b0;

    #20;
    $finish;
end

endmodule