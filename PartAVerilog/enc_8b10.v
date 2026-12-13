`timescale 1ns / 1ps
// enc_8b10b.v - Combinational 5b/6b & 3b/4b tables + registered RD state
module enc_8b10b (
    input  wire       clk,
    input  wire       rst_n,
    input  wire       en,       // Assert 1 cycle per symbol
    input  wire       k_in,     // 1 for control symbol (K.28.5), 0 for data
    input  wire [7:0] data_in,  // {H, G, F, E, D, C, B, A}
    output reg  [9:0] sym_out,  // {a, b, c, d, e, i, f, g, h, j} (a = MSB, sent first)
    output reg        rd_out    // 0 = RD -1, 1 = RD +1
);
    wire [4:0] edcba = data_in[4:0];
    wire [2:0] hgf   = data_in[7:5];

    reg  [5:0] enc6;
    reg  [3:0] enc4;
    wire [2:0] ones6;
    wire [2:0] ones4;
    wire       rd_mid;
    wire       rd_next;
    wire       use_alt7;

    // ---------------------------------------------------------
    // 5b/6b Combinational Block (Table from project brief)
    // Output order: a b c d e i (a is bit 5, transmitted first)
    // ---------------------------------------------------------
    always @(*) begin
        if (k_in && (edcba == 5'd28)) begin
            // K.28 control symbol
            enc6 = rd_out ? 6'b110000 : 6'b001111;
        end else begin
            case (edcba)
                5'd00: enc6 = rd_out ? 6'b011000 : 6'b100111; // D.00
                5'd01: enc6 = rd_out ? 6'b100010 : 6'b011101; // D.01
                5'd02: enc6 = rd_out ? 6'b010010 : 6'b101101; // D.02
                5'd03: enc6 = 6'b110001;                      // D.03 (neutral)
                5'd04: enc6 = rd_out ? 6'b001010 : 6'b110101; // D.04
                5'd05: enc6 = 6'b101001;                      // D.05 (neutral)
                5'd06: enc6 = 6'b011001;                      // D.06 (neutral)
                5'd07: enc6 = rd_out ? 6'b000111 : 6'b111000; // D.07 (neutral, 2 encodings)
                5'd08: enc6 = rd_out ? 6'b000110 : 6'b111001; // D.08
                5'd09: enc6 = 6'b100101;                      // D.09 (neutral)
                5'd10: enc6 = 6'b010101;                      // D.10 (neutral)
                5'd11: enc6 = 6'b110100;                      // D.11 (neutral)
                5'd12: enc6 = 6'b001101;                      // D.12 (neutral)
                5'd13: enc6 = 6'b101100;                      // D.13 (neutral)
                5'd14: enc6 = 6'b011100;                      // D.14 (neutral)
                5'd15: enc6 = rd_out ? 6'b101000 : 6'b010111; // D.15
                5'd16: enc6 = rd_out ? 6'b100100 : 6'b011011; // D.16
                5'd17: enc6 = 6'b100011;                      // D.17 (neutral)
                5'd18: enc6 = 6'b010011;                      // D.18 (neutral)
                5'd19: enc6 = 6'b110010;                      // D.19 (neutral)
                5'd20: enc6 = 6'b001011;                      // D.20 (neutral)
                5'd21: enc6 = 6'b101010;                      // D.21 (neutral)
                5'd22: enc6 = 6'b011010;                      // D.22 (neutral)
                5'd23: enc6 = rd_out ? 6'b000101 : 6'b111010; // D.23
                5'd24: enc6 = rd_out ? 6'b001100 : 6'b110011; // D.24
                5'd25: enc6 = 6'b100110;                      // D.25 (neutral)
                5'd26: enc6 = 6'b010110;                      // D.26 (neutral)
                5'd27: enc6 = rd_out ? 6'b001001 : 6'b110110; // D.27
                5'd28: enc6 = 6'b001110;                      // D.28 (neutral)
                5'd29: enc6 = rd_out ? 6'b010001 : 6'b101110; // D.29
                5'd30: enc6 = rd_out ? 6'b100001 : 6'b011110; // D.30
                5'd31: enc6 = rd_out ? 6'b010100 : 6'b101011; // D.31
                default: enc6 = 6'b000000;
            endcase
        end
    end

    // Intermediate RD after 5b/6b: flips only if ones != 3
    assign ones6  = enc6[5] + enc6[4] + enc6[3] + enc6[2] + enc6[1] + enc6[0];
    assign rd_mid = (ones6 == 3'd3) ? rd_out : ~rd_out;

    // D.x.A7 rule: RD = -1 & x in {17,18,20}, OR RD = +1 & x in {11,13,14}
    assign use_alt7 = (!rd_mid && (edcba == 5'd17 || edcba == 5'd18 || edcba == 5'd20)) ||
                      ( rd_mid && (edcba == 5'd11 || edcba == 5'd13 || edcba == 5'd14));

    // ---------------------------------------------------------
    // 3b/4b Combinational Block (Table from project brief)
    // Output order: f g h j (f is bit 3, transmitted first)
    // ---------------------------------------------------------
    always @(*) begin
        if (k_in && (edcba == 5'd28) && (hgf == 3'd5)) begin
            // K.28.5: 001111_1010 at RD -1 (rd_mid=1), 110000_0101 at RD +1 (rd_mid=0)
            enc4 = rd_mid ? 4'b1010 : 4'b0101;
        end else begin
            case (hgf)
                3'd0: enc4 = rd_mid ? 4'b0100 : 4'b1011; // D.x.0
                3'd1: enc4 = 4'b1001;                    // D.x.1 (neutral)
                3'd2: enc4 = 4'b0101;                    // D.x.2 (neutral)
                3'd3: enc4 = rd_mid ? 4'b0011 : 4'b1100; // D.x.3 (neutral, 2 encodings)
                3'd4: enc4 = rd_mid ? 4'b0010 : 4'b1101; // D.x.4
                3'd5: enc4 = 4'b1010;                    // D.x.5 (neutral)
                3'd6: enc4 = 4'b0110;                    // D.x.6 (neutral)
                3'd7: begin
                    if (use_alt7)
                        enc4 = rd_mid ? 4'b1000 : 4'b0111; // D.x.A7
                    else
                        enc4 = rd_mid ? 4'b0001 : 4'b1110; // D.x.P7
                end
                default: enc4 = 4'b0000;
            endcase
        end
    end

    // Final RD after 3b/4b: flips only if ones != 2
    assign ones4   = enc4[3] + enc4[2] + enc4[1] + enc4[0];
    assign rd_next = (ones4 == 3'd2) ? rd_mid : ~rd_mid;

    // Registered output and running disparity state
    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            sym_out <= 10'b0;
            rd_out  <= 1'b0; // Start state: RD = -1
        end else if (en) begin
            sym_out <= {enc6, enc4};
            rd_out  <= rd_next;
        end
    end
endmodule