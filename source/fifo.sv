`timescale 1ns / 1ps

// Four-word, 32-bit FIFO. Both storage and reset are synchronous.
// Writes while full and reads while empty are ignored independently.
module fifo (
    input  wire        clk,
    input  wire        rst_n,
    input  wire [31:0] in,
    output wire [31:0] out,
    output wire        empty,
    output wire        full,
    input  wire        push,
    input  wire        pop
);
    logic [31:0] data [0:3];
    logic [2:0] size;
    wire do_push = push && !full;
    wire do_pop  = pop && !empty;

    assign empty = (size == 3'd0);
    assign full  = (size == 3'd4);
    assign out   = data[0];

    always_ff @(posedge clk) begin
        if (!rst_n) begin
            size <= 3'd0;
            for (int i = 0; i < 4; i = i + 1)
                data[i] <= 32'd0;
        end else begin
            // A consumer samples the old head on this same clock edge.
            if (do_pop) begin
                for (int i = 0; i < 3; i = i + 1)
                    data[i] <= data[i + 1];
            end

            // When both operations succeed, append after removing the head.
            if (do_push) begin
                if (do_pop)
                    data[size - 3'd1] <= in;
                else
                    data[size] <= in;
            end

            case ({do_push, do_pop})
                2'b10: size <= size + 3'd1;
                2'b01: size <= size - 3'd1;
                default: ;
            endcase
        end
    end
endmodule
