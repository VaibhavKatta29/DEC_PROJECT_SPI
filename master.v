`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 23.11.2026 21:37:59
// Design Name: 
// Module Name: master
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







`timescale 1ns/1ps

    module master #(
    parameter HALF_PERIOD = 50000000
)(
    input clk,
    input reset,
    input start,
    input slave_select,
    input [3:0] data_in,
    input miso,

    output reg sclk,
    output reg mosi,
    output reg cs0,
    output reg cs1,
    output reg [3:0] data_out,
    output reg busy
);

reg [3:0] tx_shift, rx_shift;
reg [2:0] bit_count;
reg [25:0] clk_count;

reg state;

parameter IDLE = 1'b0, TRANSFER = 1'b1;

always @(posedge clk or posedge reset)
begin
    if(reset)
    begin
        sclk <= 0;
        mosi <= 0;
        cs0 <= 1;
        cs1 <= 1;
        data_out <= 0;
        busy <= 0;

        tx_shift <= 0;
        rx_shift <= 0;
        bit_count <= 0;
        clk_count <= 0;
        state <= IDLE;
    end

    else
    begin

        case(state)

            IDLE:
            begin
                sclk <= 0;
                cs0 <= 1;
                cs1 <= 1;
                busy <= 0;

                if(start)
                begin
                    tx_shift <= data_in;
                    rx_shift <= 0;
                    bit_count <= 0;
                    clk_count <= 0;

                    mosi <= data_in[3];

                    if(slave_select == 0)
                    begin
                        cs0 <= 0;
                        cs1 <= 1;
                    end
                    else
                    begin
                        cs0 <= 1;
                        cs1 <= 0;
                    end

                    busy <= 1;
                    state <= TRANSFER;
                end
            end

            TRANSFER:
            begin
                if(clk_count == HALF_PERIOD-1)
                begin
                    clk_count <= 0;

                    if(sclk == 0)
                    begin
                        sclk <= 1;
                        rx_shift <= {rx_shift[2:0], miso};
                    end

                    else
                    begin
                        sclk <= 0;

                        if(bit_count == 3)
                        begin
                            data_out <= rx_shift;

                            cs0 <= 1;
                            cs1 <= 1;

                            busy <= 0;
                            state <= IDLE;
                        end

                        else
                        begin
                            bit_count <= bit_count + 1;
                            tx_shift <= {tx_shift[2:0], 1'b0};
                            mosi <= tx_shift[2];
                        end
                    end
                end

                else
                    clk_count <= clk_count + 1;
            end

        endcase
    end
end

endmodule