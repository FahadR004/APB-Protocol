`timescale 1ns/1ps

module tb_top;

logic PCLK, PRESETn;

logic start_trans, write;
logic [7:0]  addr;
logic [31:0] write_data;
logic        done;
logic [31:0] read_data;

logic         PSEL, PENABLE, PWRITE;
logic [7:0]   PADDR;
logic [31:0]  PWDATA;
logic [31:0]  PRDATA;
logic         PREADY;

apb_master    u_master (.*);
apb_slave_mem u_slave  (.*);

initial begin
    PCLK = 1'b0;
    forever #5 PCLK = ~PCLK;
end

initial begin
    $dumpfile("tb_top.vcd");
    $dumpvars(0, tb_top);
end

task automatic do_transfer(
    input logic        wr,
    input logic [7:0]  a,
    input logic [31:0] wdata = '0
);
    @(posedge PCLK); #1;
    start_trans = 1'b1;
    write       = wr;
    addr        = a;
    write_data  = wdata;
    @(posedge PCLK); #1;
    start_trans = 1'b0;
    wait (done == 1'b1);
    @(posedge PCLK); #1;
endtask

initial begin
    PRESETn     = 1'b0;
    start_trans = 1'b0;
    write       = 1'b0;
    addr        = '0;
    write_data  = '0;

    @(posedge PCLK); #1;
    PRESETn = 1'b1;
    @(posedge PCLK); #1;

    // Write 0x0000_FFFF to address 0xAA
    do_transfer(1'b1, 8'hAA, 32'h0000_FFFF);

    // Read back address 0xAA and check
    do_transfer(1'b0, 8'hAA);
    if (read_data !== 32'h0000_FFFF)
        $display("FAIL: expected 0000FFFF, got %h", read_data);
    else
        $display("PASS: read_data = %h", read_data);

    #20;
    $finish;
end

endmodule