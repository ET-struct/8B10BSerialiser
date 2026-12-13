`timescale 1ns / 1ps

// dec_8b10b.v - Combinational 8B/10B decoder for round-trip verification
module dec_8b10b (
    input  wire [9:0] sym_in,   // {a, b, c, d, e, i, f, g, h, j}
    output reg  [7:0] data_out, // {H, G, F, E, D, C, B, A}
    output reg        k_out,
    output reg        err_out
);
    wire [5:0] dec6 = sym_in[9:4];
    wire [3:0] dec4 = sym_in[3:0];
    reg  [4:0] edcba;
    reg  [2:0] hgf;
    reg        err6, err4;

    always @(*) begin
        k_out = 1'b0;
        err6  = 1'b0;
        case (dec6)
            6'b100111, 6'b011000: edcba = 5'd00;
            6'b011101, 6'b100010: edcba = 5'd01;
            6'b101101, 6'b010010: edcba = 5'd02;
            6'b110001:            edcba = 5'd03;
            6'b110101, 6'b001010: edcba = 5'd04;
            6'b101001:            edcba = 5'd05;
            6'b011001:            edcba = 5'd06;
            6'b111000, 6'b000111: edcba = 5'd07;
            6'b111001, 6'b000110: edcba = 5'd08;
            6'b100101:            edcba = 5'd09;
            6'b010101:            edcba = 5'd10;
            6'b110100:            edcba = 5'd11;
            6'b001101:            edcba = 5'd12;
            6'b101100:            edcba = 5'd13;
            6'b011100:            edcba = 5'd14;
            6'b010111, 6'b101000: edcba = 5'd15;
            6'b011011, 6'b100100: edcba = 5'd16;
            6'b100011:            edcba = 5'd17;
            6'b010011:            edcba = 5'd18;
            6'b110010:            edcba = 5'd19;
            6'b001011:            edcba = 5'd20;
            6'b101010:            edcba = 5'd21;
            6'b011010:            edcba = 5'd22;
            6'b111010, 6'b000101: edcba = 5'd23;
            6'b110011, 6'b001100: edcba = 5'd24;
            6'b100110:            edcba = 5'd25;
            6'b010110:            edcba = 5'd26;
            6'b110110, 6'b001001: edcba = 5'd27;
            6'b001110:            edcba = 5'd28;
            6'b101110, 6'b010001: edcba = 5'd29;
            6'b011110, 6'b100001: edcba = 5'd30;
            6'b101011, 6'b010100: edcba = 5'd31;
            6'b001111, 6'b110000: begin edcba = 5'd28; k_out = 1'b1; end
            default:              begin edcba = 5'd00; err6  = 1'b1; end
        endcase

        err4 = 1'b0;
        case (dec4)
            4'b1011, 4'b0100: hgf = 3'd0;
            4'b1001:          hgf = 3'd1;
            4'b0101:          hgf = k_out ? 3'd5 : 3'd2; // K.28.5 at RD+1 uses 0101
            4'b1100, 4'b0011: hgf = 3'd3;
            4'b1101, 4'b0010: hgf = 3'd4;
            4'b1010:          hgf = 3'd5;
            4'b0110:          hgf = 3'd6;
            4'b1110, 4'b0001,
            4'b0111, 4'b1000: hgf = 3'd7;
            default:          begin hgf = 3'd0; err4 = 1'b1; end
        endcase

        data_out = {hgf, edcba};
        err_out  = err6 | err4;
    end
endmodule