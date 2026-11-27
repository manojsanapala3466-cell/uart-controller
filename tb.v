module tb;

  reg        clk;
  reg        rst;
  reg        tx_start;
  reg  [7:0] tx_data;
  wire [7:0] rx_data;
  wire       rx_done;
  wire       frame_err;
  wire       busy;

  reg [7:0]  tests [0:3];
  integer    i;
  integer    pass_cnt;

  // DUT
  uart_top #(.CLKS_PER_BIT(16)) dut (
    .clk       (clk),
    .rst       (rst),
    .tx_start  (tx_start),
    .tx_data   (tx_data),
    .rx_data   (rx_data),
    .rx_done   (rx_done),
    .frame_err (frame_err),
    .busy      (busy)
  );

  // Clock: 20 ns period
  initial clk = 1'b0;
  always #10 clk = ~clk;

  initial begin
    // Waveform dump
    $dumpfile("dump.vcd");
    $dumpvars(0, tb);

    // Initial values
    rst      = 1'b1;
    tx_start = 1'b0;
    tx_data  = 8'd0;
    pass_cnt = 0;

    // Test data
    tests[0] = 8'h55;
    tests[1] = 8'hA3;
    tests[2] = 8'hFF;
    tests[3] = 8'h00;

    // Reset release
    #100;
    rst = 1'b0;
    #100;

    // Send each byte
    for (i = 0; i < 4; i = i + 1) begin
      @(posedge clk);
      tx_data  = tests[i];
      tx_start = 1'b1;
      @(posedge clk);
      tx_start = 1'b0;

      @(posedge rx_done);
      #1;

      if (rx_data === tests[i] && frame_err == 1'b0) begin
        $display("PASS: sent=%h received=%h", tests[i], rx_data);
        pass_cnt = pass_cnt + 1;
      end
      else begin
        $display("FAIL: sent=%h received=%h frame_err=%b", tests[i], rx_data, frame_err);
      end

      wait (!busy);
      repeat (20) @(posedge clk);
    end

    $display("RESULT: %0d / 4 passed", pass_cnt);
    $finish;
  end

endmodule
