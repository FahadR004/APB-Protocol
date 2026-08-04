// APB Slave Memory
// 256 x 32-bit memory, accessed via the standard APB 3-phase handshake
// (IDLE -> SETUP -> ACCESS). Zero wait-state slave: PREADY asserts in the
// same cycle ACCESS is entered, so every transfer completes in exactly the
// protocol minimum of 2 clock cycles (1 SETUP + 1 ACCESS).
`timescale 1ns/1ps

module apb_slave_mem (
    input  wire         PCLK,      // APB clock
    input  wire         PRESETn,   // Active-low reset
    input  wire         PSEL,      // Slave select
    input  wire         PENABLE,   // Transfer enable (high during ACCESS)
    input  wire         PWRITE,    // 1 = write, 0 = read
    input  wire  [7:0]  PADDR,     // Address bus (256 locations -> 8 bits)
    input  wire  [31:0] PWDATA,    // Write data bus
    output logic [31:0] PRDATA,    // Read data bus
    output logic        PREADY     // Wait-state control / transfer complete
);

// 256 locations x 32 bits
logic [31:0] mem [0:255];

// APB protocol state (FSM)
typedef enum logic [1:0] {
    IDLE   = 2'b00,
    SETUP  = 2'b01,
    ACCESS = 2'b10
} apb_state;

apb_state state, next_state;

// State register
always_ff @(posedge PCLK or negedge PRESETn) begin
    if (!PRESETn)
        state <= IDLE;
    else
        state <= next_state;
end

// Next-state logic
always_comb begin
    next_state = state;
    case (state)
         IDLE:   // PSEL = 0, PENABLE = 0 // Default state
            next_state = (PSEL && !PENABLE) ? SETUP  : IDLE;
        SETUP:   // PSEL = 1, PENABLE = 0 // Only one clock cycle 
            next_state = (PSEL &&  PENABLE) ? ACCESS : SETUP; // PADDR, PWRITE and PDATA are all stable during this cycle
        ACCESS:  // PSEL = 1, PENABLE = 1
            next_state = PREADY
                            ? ((PSEL && !PENABLE) ? SETUP : IDLE)
                            : ACCESS;       
        default: next_state = IDLE;
    endcase
end

// Use the following for EDA playground
// always_comb begin
//     next_state = state;
//     case (state)
//         IDLE: begin
//             if (PSEL && !PENABLE)
//                 next_state = SETUP;
//             else
//                 next_state = IDLE;
//         end

//         SETUP: begin
//             if (PSEL && PENABLE)
//                 next_state = ACCESS;
//             else
//                 next_state = SETUP;
//         end

//         ACCESS: begin
//             if (PREADY) begin
//                 if (PSEL && !PENABLE)
//                     next_state = SETUP;
//                 else
//                     next_state = IDLE;
//             end else begin
//                 next_state = ACCESS;
//             end
//         end

//         default: next_state = IDLE;
//     endcase
// end

// Zero wait-state response: ready as soon as we're validly in ACCESS
assign PREADY = (state == ACCESS) && PSEL && PENABLE;

// Write path (synchronous)
integer i;
always_ff @(posedge PCLK or negedge PRESETn) begin
    if (!PRESETn) begin
        for (i = 0; i < 256; i = i + 1)
            mem[i] <= 32'h0;               // reset clears entire memory
    end else if (PSEL && PENABLE && PWRITE && PREADY) begin
        mem[PADDR] <= PWDATA;              // write on completed access
    end
end


// Read path (combinational, address is valid from SETUP onward)
always_comb begin
    if (PSEL && !PWRITE)
        PRDATA = mem[PADDR];
    else
        PRDATA = 32'h0;
end

endmodule