`timescale 1ns / 1ps
// ser_10to1.v - 10-bit MSB-first shift register (outputs a b c d e i f g h j)
module ser_10to1 (
    input  wire       clk_bit, // 10x symbol rate clock
    input  wire       rst_n,
    input  wire       load,    // Pulse high every 10th bit clock
    input  wire [9:0] sym_in,  // {a, b, c, d, e, i, f, g, h, j}
    output wire       tx_out
);
    reg [9:0] shift_reg;

    always @(posedge clk_bit or negedge rst_n) begin
        if (!rst_n)
            shift_reg <= 10'b0;
        else if (load)
            shift_reg <= sym_in;
        else
            shift_reg <= {shift_reg[8:0], 1'b0};
    end

    assign tx_out = shift_reg[9];
endmodule