`timescale 1ns / 1ps

// One active dot product plus one pending command. All command encodings
// are valid: 00/01/10/11 consume 1/2/3/4 words from each input FIFO.
module control (
    input  wire       PCLK,
    input  wire       CLEAR_B,
    input  wire [1:0] command,
    input  wire       push_command,
    input  wire       a_fifo_empty,
    input  wire       w_fifo_empty,
    input  wire       result_fifo_full,
    output logic      clear_mac,
    output logic      push_mac,
    output logic      push_result_fifo,
    output logic      pop_a_fifo,
    output logic      pop_w_fifo,
    output logic      busy
);
    typedef enum logic [1:0] {IDLE, LOAD, COMPUTE, DONE} state_t;
    state_t state;
    logic [1:0] active_command;
    logic [1:0] pending_command;
    logic pending_valid;
    logic [2:0] words_remaining;

    always_comb begin
        clear_mac = 1'b0;
        push_mac = 1'b0;
        push_result_fifo = 1'b0;
        pop_a_fifo = 1'b0;
        pop_w_fifo = 1'b0;
        busy = 1'b0;
        if (CLEAR_B) begin
            case (state)
                LOAD: begin
                    clear_mac = 1'b1;
                    busy = 1'b1;
                end
                COMPUTE: begin
                    busy = 1'b1;
                    if (!a_fifo_empty && !w_fifo_empty) begin
                        push_mac = 1'b1;
                        pop_a_fifo = 1'b1;
                        pop_w_fifo = 1'b1;
                    end
                end
                DONE: push_result_fifo = !result_fifo_full;
                default: ;
            endcase
        end
    end

    always_ff @(posedge PCLK) begin
        if (!CLEAR_B) begin
            state <= IDLE;
            active_command <= 2'b00;
            pending_command <= 2'b00;
            pending_valid <= 1'b0;
            words_remaining <= 3'd0;
        end else begin
            // The specified buffer has one slot. Additional commands while
            // that slot is occupied are ignored; the bus has no ready signal.
            if (push_command && !pending_valid) begin
                pending_command <= command;
                pending_valid <= 1'b1;
            end

            case (state)
                IDLE: begin
                    if (pending_valid) begin
                        active_command <= pending_command;
                        state <= LOAD;
                        // Dequeue and refill can happen on the same edge.
                        pending_valid <= push_command;
                        if (push_command)
                            pending_command <= command;
                    end else if (push_command) begin
                        active_command <= command;
                        pending_valid <= 1'b0;
                        state <= LOAD;
                    end
                end
                LOAD: begin
                    words_remaining <= {1'b0, active_command} + 3'd1;
                    state <= COMPUTE;
                end
                COMPUTE: begin
                    if (push_mac) begin
                        words_remaining <= words_remaining - 3'd1;
                        if (words_remaining == 3'd1)
                            state <= DONE;
                    end
                end
                DONE: begin
                    // Retain the completed accumulator if the result FIFO
                    // is full. Never clear it until the result is stored.
                    if (!result_fifo_full) begin
                        if (pending_valid) begin
                            active_command <= pending_command;
                            pending_valid <= push_command;
                            if (push_command)
                                pending_command <= command;
                            state <= LOAD;
                        end else if (push_command) begin
                            active_command <= command;
                            pending_valid <= 1'b0;
                            state <= LOAD;
                        end else begin
                            state <= IDLE;
                        end
                    end
                end
                default: begin
                    state <= IDLE;
                    pending_valid <= 1'b0;
                    words_remaining <= 3'd0;
                end
            endcase
        end
    end
endmodule
