`timescale 1ns/1ps

// Behavioural simulation stub for SCL CP8D DELY00 (~20 ns delay cell)
// Used for standalone open-source RTL simulation when the SCL cp8d.v PDK library is not mounted.
module DELY00 (
    input  wire IN1,
    output wire OUT1
);
    assign #20.0 OUT1 = IN1;
endmodule
