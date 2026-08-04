// Code your design here
`timescale 1ns/1ps
module apb_master (
    input logic PCLK,
    input logic PRESETn,
    // From manager
    input logic start_trans,
    input logic write,
    input logic [7:0] addr,
    input logic [31:0] write_data,
    output logic done, 
    output logic [31:0] read_data,
    // To the slave
    output logic         PSEL,      // Slave select
    output logic         PENABLE,   // Transfer enable (high during ACCESS)
    output logic         PWRITE,    // 1 = write, 0 = read
    output logic [7:0]   PADDR,     // Address bus (256 locations -> 8 bits)
    output logic [31:0]  PWDATA,    // Write data bus
    // From the slave
    input logic [31:0]  PRDATA,    // Read data bus
    input logic PREADY
);

typedef enum logic [1:0] { 
    IDLE = 2'b00,
    SETUP = 2'b01,
    ACCESS = 2'b10
} reg_state;

reg_state curr_state, next_state;

logic write_reg;
logic [7:0] addr_reg;
logic [31:0] write_data_reg;

always_ff @(posedge PCLK or negedge PRESETn) begin : state_register
    if (!PRESETn) begin
        curr_state <= IDLE;
    end else begin
        curr_state <= next_state;
        // Latch initial values of addr, write_data, and write given by manager at the start 
        if (curr_state == IDLE && start_trans) begin
            addr_reg  <= addr;
            write_data_reg  <= write_data;
            write_reg <= write;
        end
        // Similarly, latch the read data from the slave
        if (curr_state == ACCESS && PREADY && !write_reg) begin
            read_data <= PRDATA;
        end
    end
end

// always_comb begin : next_state_logic
//     next_state = curr_state;
//     case (curr_state)
//         IDLE: begin
//             next_state = start_trans ? SETUP : IDLE;
//         end
//         SETUP: begin
//             next_state = ACCESS;
//         end
//         ACCESS: begin
//             next_state = PREADY ? IDLE : ACCESS;
//         end
//         default: next_state = IDLE;
//     endcase
// end

// For EDA Playground
  always_comb begin : next_state_logic
    next_state = curr_state;
    case (curr_state)
        IDLE: begin
            if (start_trans)
                next_state = SETUP;
            else
                next_state = IDLE;
        end

        SETUP: begin
            next_state = ACCESS;
        end

        ACCESS: begin
            if (PREADY)
                next_state = IDLE;
            else
                next_state = ACCESS;
        end

        default: next_state = IDLE;
    endcase
end
  
always_comb begin : output_logic
    if (!PRESETn) begin
        PSEL = 1'b0;
        PENABLE = 1'b0;
        PWRITE = 1'b0;
        PADDR = 8'b0;
        PWDATA = 32'b0;
        done = 1'b0;  
    end else begin 
        case (curr_state)
            IDLE: begin
                PSEL = 1'b0;
                PENABLE = 1'b0;
                PWRITE = 1'b0;
                PADDR = 8'b0;
                PWDATA = 32'b0;
                done = 1'b0;  
            end 
            SETUP: begin
                PSEL = 1'b1;
                PENABLE = 1'b0;
                PWRITE = write_reg;
                PADDR = addr_reg;
                PWDATA = write_data_reg;
                done = 1'b0;  
            end 
            ACCESS: begin
                PSEL = 1'b1;
                PENABLE = 1'b1;
                PWRITE = write_reg;
                PADDR = addr_reg;
                PWDATA = write_data_reg;
                done = 1'b0;  
            end 
            default: begin
                PSEL = 1'b0;
                PENABLE = 1'b0;
                PWRITE = 1'b0;
                PADDR = 8'b0;
                PWDATA = 32'b0;
                done = 1'b0;  
            end
        endcase
        done = (curr_state == ACCESS && PREADY) ? 1'b1 : 1'b0;
    end
end

endmodule