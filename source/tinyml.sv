`timescale 1ns / 1ps

module tinyml (
    input  wire        CLEAR_B,
    input  wire        PCLK,
    input  wire        PSEL,
    input  wire        PWRITE,
    input  wire [25:0] PADDR,
    input  wire [31:0] PWDATA,
    output wire [31:0] PRDATA,
    output wire        tinyml_afull,
    output wire        tinyml_wfull
);
    wire [31:0] a_fifo_input, w_fifo_input;
    wire [31:0] a_fifo_output, w_fifo_output, result_fifo_output;
    wire signed [31:0] mac_accumulator;
    wire [31:0] mac_result;
    wire [1:0] command;
    wire push_a_fifo, push_w_fifo, push_command;
    wire pop_a_fifo, pop_w_fifo, pop_result_fifo, push_result_fifo;
    wire a_fifo_empty, w_fifo_empty, result_fifo_empty, result_fifo_full;
    wire clear_mac, push_mac, busy;

    assign mac_result = $unsigned(mac_accumulator);

    decode u_decode (
        .CLEAR_B(CLEAR_B), .PCLK(PCLK), .PSEL(PSEL), .PWRITE(PWRITE),
        .PADDR(PADDR), .PWDATA(PWDATA), .PRDATA(PRDATA),
        .a_fifo_input(a_fifo_input), .push_a_fifo(push_a_fifo),
        .w_fifo_input(w_fifo_input), .push_w_fifo(push_w_fifo),
        .ctrl_command(command), .push_command(push_command), .busy(busy),
        .result_fifo_empty(result_fifo_empty),
        .result_fifo_full(result_fifo_full),
        .result_fifo_output(result_fifo_output),
        .pop_result_fifo(pop_result_fifo)
    );

    fifo u_afifo (
        .clk(PCLK), .rst_n(CLEAR_B), .in(a_fifo_input), .out(a_fifo_output),
        .empty(a_fifo_empty), .full(tinyml_afull),
        .push(push_a_fifo), .pop(pop_a_fifo)
    );
    fifo u_wfifo (
        .clk(PCLK), .rst_n(CLEAR_B), .in(w_fifo_input), .out(w_fifo_output),
        .empty(w_fifo_empty), .full(tinyml_wfull),
        .push(push_w_fifo), .pop(pop_w_fifo)
    );
    fifo u_rfifo (
        .clk(PCLK), .rst_n(CLEAR_B), .in(mac_result), .out(result_fifo_output),
        .empty(result_fifo_empty), .full(result_fifo_full),
        .push(push_result_fifo), .pop(pop_result_fifo)
    );

    control u_control (
        .PCLK(PCLK), .CLEAR_B(CLEAR_B), .command(command),
        .push_command(push_command), .a_fifo_empty(a_fifo_empty),
        .w_fifo_empty(w_fifo_empty), .result_fifo_full(result_fifo_full),
        .clear_mac(clear_mac), .push_mac(push_mac),
        .push_result_fifo(push_result_fifo),
        .pop_a_fifo(pop_a_fifo), .pop_w_fifo(pop_w_fifo), .busy(busy)
    );
    mac u_mac (
        .clk(PCLK), .rst_n(CLEAR_B), .clear(clear_mac),
        .a(a_fifo_output), .w(w_fifo_output), .push(push_mac),
        .result(mac_accumulator)
    );
endmodule
