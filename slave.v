`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 23.11.2026 21:37:59
// Design Name: 
// Module Name: slave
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




module slave(
    input clk,
    input reset,
    input sclk,
    input mosi,
    input cs,
    input [3:0] data_in,

    output wire miso,
    output reg [3:0] received_data
);

reg sclk_prev;
reg cs_prev;

reg [3:0] rx_shift;
reg [3:0] tx_shift;
reg [2:0] bit_count;

reg miso_reg;

assign miso = (cs == 0) ? miso_reg : 1'bz;

always @(posedge clk or posedge reset)
begin
    if(reset)
    begin
        sclk_prev <= 0;
        cs_prev <= 1;

        rx_shift <= 0;
        tx_shift <= 0;
        bit_count <= 0;

        received_data <= 0;
        miso_reg <= 0;
    end

    else
    begin
        sclk_prev <= sclk;
        cs_prev <= cs;

        if(cs)
        begin
            bit_count <= 0;
            rx_shift <= 0;
            miso_reg <= 0;
        end

        else if(cs_prev)
        begin
            tx_shift <= data_in;
            rx_shift <= 0;
            bit_count <= 0;
            miso_reg <= data_in[3];
        end
        else
        begin
            // Rising edge: receive MOSI
            if(sclk && !sclk_prev)
            begin
                rx_shift <= {rx_shift[2:0], mosi};

                if(bit_count == 3)
                begin
                    received_data <= {rx_shift[2:0], mosi};
                    bit_count <= 0;
                end
                else
                    bit_count <= bit_count + 1;
            end

            // Falling edge: prepare next MISO bit
            if(!sclk && sclk_prev)
            begin
                tx_shift <= {tx_shift[2:0], 1'b0};
                miso_reg <= tx_shift[2];
            end
        end
    end
end

endmodule