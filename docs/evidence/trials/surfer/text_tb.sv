// Bench top for the Surfer trial (#20). It has no logic.
// cocotb drives the pins and writes the Monitor text into mon_text as ASCII.
// Surfer shows mon_text with the ASCII format, in the same file as the pins.
`timescale 1ns / 1ps
module text_tb (
    input  logic                scl,
    input  logic                sda,
    input  logic [8*12-1:0]     mon_text  // 12 characters
);
endmodule
