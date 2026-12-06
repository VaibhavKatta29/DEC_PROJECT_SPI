`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 23.11.2026 22:50:19
// Design Name: 
// Module Name: SPI_top
// Project Name: 
// Target Devices: 
// Tool Versions: 
// Description: 
// 
// Dependencies: 
// 
// Revision:
// Revision 0.01 - File Created
// Additional Comments:
// 
//////////////////////////////////////////////////////////////////////////////////




module SPI_top(
    input wire clk,
    input wire reset,
    input wire start,
    input wire slave_select,
    output wire busy,

    input wire [11:0] in,
    output wire [11:0] out
);

wire sclk;
wire mosi;
wire miso;

wire cs0;
wire cs1;



wire [3:0] master_received;
wire [3:0] slave1_received;
wire [3:0] slave2_received;

reg start_prev;
reg start_pulse;

// Generate one-clock-cycle start pulse
always @(posedge clk or posedge reset)
begin
    if(reset)
    begin
        start_prev <= 0;
        start_pulse <= 0;
    end

    else
    begin
        start_pulse <= start && !start_prev;
        start_prev <= start;
    end
end

// SPI MASTER
master #(
    .HALF_PERIOD(50000000)
) MASTER (
    .clk(clk),
    .reset(reset),
    .start(start_pulse),
    .slave_select(slave_select),
    .data_in(in[3:0]),
    .miso(miso),
    .sclk(sclk),
    .mosi(mosi),
    .cs0(cs0),
    .cs1(cs1),
    .data_out(master_received),
    .busy(busy)
);

// SPI SLAVE 1
slave SLAVE1 (
    .clk(clk),
    .reset(reset),
    .sclk(sclk),
    .mosi(mosi),
    .cs(cs0),
    .data_in(in[7:4]),
    .miso(miso),
    .received_data(slave1_received)
);

// SPI SLAVE 2
slave SLAVE2 (
    .clk(clk),
    .reset(reset),
    .sclk(sclk),
    .mosi(mosi),
    .cs(cs1),
    .data_in(in[11:8]),
    .miso(miso),
    .received_data(slave2_received)
);

// LED OUTPUTS
assign out[3:0] = master_received;
assign out[7:4] = slave1_received;
assign out[11:8] = slave2_received;

endmodule