`timescale 1ns / 1ps
module tb_serialiser;
    reg        clk_bit = 0;
    reg        rst_n   = 0;
    reg        enc_en  = 0;
    reg        ser_ld  = 0;
    reg        k_in    = 0;
    reg  [7:0] data_in = 8'h00;

    wire [9:0] sym_out;
    wire       rd_out;
    wire       tx_out;

    // Decoder wires for round-trip check
    reg  [9:0] rx_shift;
    wire [7:0] dec_data;
    wire       dec_k;
    wire       dec_err;

    enc_8b10b u_enc (
        .clk     (clk_bit),
        .rst_n   (rst_n),
        .en      (enc_en),
        .k_in    (k_in),
        .data_in (data_in),
        .sym_out (sym_out),
        .rd_out  (rd_out)
    );

    ser_10to1 u_ser (
        .clk_bit (clk_bit),
        .rst_n   (rst_n),
        .load    (ser_ld),
        .sym_in  (sym_out),
        .tx_out  (tx_out)
    );

    dec_8b10b u_dec (
        .sym_in   (rx_shift),
        .data_out (dec_data),
        .k_out    (dec_k),
        .err_out  (dec_err)
    );

    always #5 clk_bit = ~clk_bit; // 100 MHz bit clock

    integer i, b;
    integer run_len;
    integer max_run_len;
    integer cum_disp;       // Starts at -1 (RD = -1)
    integer max_abs_disp;
    integer comma_hits;
    integer fd;
    reg     prev_bit;
    reg     first_bit;
    reg     exp_k;
    reg [7:0] exp_byte;
    reg       rd_before;

    task send_and_check_symbol;
        input       is_k;
        input [7:0] byte_val;
        begin
            rd_before = rd_out;
            k_in      = is_k;
            data_in   = byte_val;
            exp_k     = is_k;
            exp_byte  = byte_val;

            // 1. Encode symbol on posedge
            enc_en = 1'b1;
            @(posedge clk_bit);
            #1;
            enc_en = 1'b0;

            // 2. Load serialiser on next posedge
            ser_ld = 1'b1;
            @(posedge clk_bit);
            #1;
            ser_ld = 1'b0;

            // 3. Shift out 10 bits and check run length + running disparity
            rx_shift = 10'b0;
            for (b = 0; b < 10; b = b + 1) begin
                rx_shift = {rx_shift[8:0], tx_out};

                // Export first 500 bits for LTspice PWL generation
                if (i < 50) $fwrite(fd, "%0d\n", tx_out);

                // Run-length check across symbol boundaries
                if (first_bit) begin
                    prev_bit  = tx_out;
                    run_len   = 1;
                    first_bit = 1'b0;
                end else if (tx_out == prev_bit) begin
                    run_len = run_len + 1;
                end else begin
                    prev_bit = tx_out;
                    run_len  = 1;
                end

                if (run_len > max_run_len) max_run_len = run_len;
                if (run_len > 5) begin
                    $display("FAIL: Run length %0d > 5 at symbol %0d (byte 0x%02h)", run_len, i, exp_byte);
                    $fclose(fd);
                    $finish;
                end

                // Instantaneous RD check at every bit (mid-symbol bound in 8B/10B is [-3, +3])
                cum_disp = cum_disp + (tx_out ? 1 : -1);
                if (cum_disp > 3 || cum_disp < -3) begin
                    $display("FAIL: Instantaneous RD %0d out of [-3,+3] at symbol %0d bit %0d", cum_disp, i, b);
                    $fclose(fd);
                    $finish;
                end
                if ((cum_disp < 0 ? -cum_disp : cum_disp) > max_abs_disp)
                    max_abs_disp = (cum_disp < 0 ? -cum_disp : cum_disp);

                // 5b/6b sub-block boundary RD check (must be +/- 1)
                if (b == 5 && cum_disp != 1 && cum_disp != -1) begin
                    $display("FAIL: 5b/6b boundary RD = %0d (expected +/-1) at symbol %0d", cum_disp, i);
                    $fclose(fd);
                    $finish;
                end

                // Advance shift register for next bit (DO NOT DELETE)
                if (b < 9) begin
                    @(posedge clk_bit);
                    #1;
                end
            end

            // 4. Symbol-boundary RD check (must be exactly +/- 1)
            if (cum_disp != 1 && cum_disp != -1) begin
                $display("FAIL: Boundary RD = %0d (expected +/-1) at symbol %0d", cum_disp, i);
                $fclose(fd);
                $finish;
            end

            // 5. Comma K.28.5 pattern check
            if (exp_k && exp_byte == 8'hBC) begin
                if ((!rd_before && rx_shift !== 10'b001111_1010) ||
                    ( rd_before && rx_shift !== 10'b110000_0101)) begin
                    $display("FAIL: K.28.5 mismatch! rd_before=%0d got=%b", rd_before, rx_shift);
                    $fclose(fd);
                    $finish;
                end
                comma_hits = comma_hits + 1;
            end

            // 6. Round-trip decoder check
            #1;
            if (dec_err || dec_k !== exp_k || dec_data !== exp_byte) begin
                $display("FAIL: Round-trip mismatch at symbol %0d: exp=(k=%b,0x%02h) got=(k=%b,0x%02h) sym=%b",
                         i, exp_k, exp_byte, dec_k, dec_data, rx_shift);
                $fclose(fd);
                $finish;
            end
        end
    endtask

    initial begin
        fd           = $fopen("bitstream_bits.txt", "w");
        run_len      = 0;
        max_run_len  = 0;
        cum_disp     = -1; // Initial RD = -1
        max_abs_disp = 1;
        comma_hits   = 0;
        first_bit    = 1'b1;

        // Reset
        rst_n = 1'b0;
        repeat (3) @(posedge clk_bit);
        rst_n = 1'b1;
        @(posedge clk_bit);
        #1;

        // Inject K.28.5 at RD = -1 and RD = +1
        i = 0; send_and_check_symbol(1'b1, 8'hBC);
        i = 1; send_and_check_symbol(1'b1, 8'hBC);

        // Drive 10,000 random bytes + periodic K.28.5 commas
        for (i = 2; i < 10002; i = i + 1) begin
            if (i % 2000 == 0)
                send_and_check_symbol(1'b1, 8'hBC);
            else
                send_and_check_symbol(1'b0, $random & 8'hFF);
        end

        $fclose(fd);
        $display("=============================================");
        $display("PASS: All 10,002 symbols verified!");
        $display("  Max run length observed : %0d (limit: 5)", max_run_len);
        $display("  Max |instant. RD|       : %0d (mid-symbol limit: 3; all boundaries +/-1)", max_abs_disp);
        $display("  Final boundary RD       : %0d", cum_disp);
        $display("  K.28.5 commas verified  : %0d", comma_hits);
        $display("  Round-trip errors       : 0");
        $display("=============================================");
        $finish;
    end
endmodule