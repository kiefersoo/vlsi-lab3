`timescale 1ns / 1ps

// Four combinational signed 8x8 lanes feed a signed 32-bit accumulator.
// The controller clears the accumulator in LOAD and enables it once per word.
module mac (
    input  wire               clk,
    input  wire               rst_n,
    input  wire               clear,
    input  wire [31:0]        a,
    input  wire [31:0]        w,
    input  wire               push,
    output logic signed [31:0] result
);
    wire signed [15:0] products [0:3];
    wire signed [31:0] extended [0:3];
    wire signed [31:0] word_sum;

    for (genvar lane = 0; lane < 4; lane = lane + 1) begin : lanes
        assign products[lane] = $signed(a[8*lane +: 8])
                              * $signed(w[8*lane +: 8]);
        assign extended[lane] = $signed({{16{products[lane][15]}}, products[lane]});
    end
    assign word_sum = extended[0] + extended[1] + extended[2] + extended[3];

    always_ff @(posedge clk) begin
        if (!rst_n)
            result <= 32'sd0;
        else if (clear)
            result <= 32'sd0;
        else if (push)
            result <= result + word_sum;
    end
endmodule
