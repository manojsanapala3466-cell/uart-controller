module uart_tx #(
  parameter CLKS_PER_BIT = 16
)(
  input            clk,
  input            rst,
  input            tx_start,
  input      [7:0] data,
  output reg       tx,
  output reg       busy
);

  // FSM states
  localparam IDLE  = 2'd0;
  localparam START = 2'd1;
  localparam DATA  = 2'd2;
  localparam STOP  = 2'd3;

  reg [1:0]  state;
  reg [15:0] cnt;      // clock counter
  reg [2:0]  bit_idx;  // 0 to 7
  reg [7:0]  shreg;    // data store

  always @(posedge clk or posedge rst) begin
    if (rst) begin
      state   <= IDLE;
      tx      <= 1'b1;
      busy    <= 1'b0;
      cnt     <= 16'd0;
      bit_idx <= 3'd0;
      shreg   <= 8'd0;
    end
    else begin
      case (state)

        IDLE: begin
          tx      <= 1'b1;
          busy    <= 1'b0;
          cnt     <= 16'd0;
          bit_idx <= 3'd0;
          if (tx_start) begin
            shreg <= data;
            busy  <= 1'b1;
            state <= START;
          end
        end

        START: begin
          tx <= 1'b0;                      // start bit
          if (cnt == CLKS_PER_BIT - 1) begin
            cnt   <= 16'd0;
            state <= DATA;
          end
          else begin
            cnt <= cnt + 1'b1;
          end
        end

        DATA: begin
          tx <= shreg[bit_idx];            // LSB first
          if (cnt == CLKS_PER_BIT - 1) begin
            cnt <= 16'd0;
            if (bit_idx == 3'd7) begin
              bit_idx <= 3'd0;
              state   <= STOP;
            end
            else begin
              bit_idx <= bit_idx + 1'b1;
            end
          end
          else begin
            cnt <= cnt + 1'b1;
          end
        end

        STOP: begin
          tx <= 1'b1;                      // stop bit
          if (cnt == CLKS_PER_BIT - 1) begin
            cnt   <= 16'd0;
            busy  <= 1'b0;
            state <= IDLE;
          end
          else begin
            cnt <= cnt + 1'b1;
          end
        end

      endcase
    end
  end

endmodule
module uart_rx #(
  parameter CLKS_PER_BIT = 16
)(
  input            clk,
  input            rst,
  input            rx,
  output reg [7:0] data,
  output reg       rx_done,
  output reg       frame_err
);

  // FSM states
  localparam IDLE  = 2'd0;
  localparam START = 2'd1;
  localparam DATA  = 2'd2;
  localparam STOP  = 2'd3;

  reg [1:0]  state;
  reg [15:0] cnt;
  reg [2:0]  bit_idx;
  reg        rx_s1;    // 2-flop synchronizer
  reg        rx_s2;

  always @(posedge clk or posedge rst) begin
    if (rst) begin
      state     <= IDLE;
      cnt       <= 16'd0;
      bit_idx   <= 3'd0;
      data      <= 8'd0;
      rx_done   <= 1'b0;
      frame_err <= 1'b0;
      rx_s1     <= 1'b1;
      rx_s2     <= 1'b1;
    end
    else begin
      rx_s1   <= rx;
      rx_s2   <= rx_s1;
      rx_done <= 1'b0;                     // default: pulse

      case (state)

        IDLE: begin
          cnt     <= 16'd0;
          bit_idx <= 3'd0;
          if (rx_s2 == 1'b0) begin         // start bit edge
            state <= START;
          end
        end

        START: begin                       // start bit middle check
          if (cnt == (CLKS_PER_BIT - 1) / 2) begin
            cnt <= 16'd0;
            if (rx_s2 == 1'b0) begin
              state <= DATA;
            end
            else begin
              state <= IDLE;               // glitch
            end
          end
          else begin
            cnt <= cnt + 1'b1;
          end
        end

        DATA: begin                        // sample each bit at the middle
          if (cnt == CLKS_PER_BIT - 1) begin
            cnt            <= 16'd0;
            data[bit_idx]  <= rx_s2;
            if (bit_idx == 3'd7) begin
              bit_idx <= 3'd0;
              state   <= STOP;
            end
            else begin
              bit_idx <= bit_idx + 1'b1;
            end
          end
          else begin
            cnt <= cnt + 1'b1;
          end
        end

        STOP: begin
          if (cnt == CLKS_PER_BIT - 1) begin
            cnt       <= 16'd0;
            rx_done   <= 1'b1;
            frame_err <= ~rx_s2;           // error if stop bit is not 1
            state     <= IDLE;
          end
          else begin
            cnt <= cnt + 1'b1;
          end
        end

      endcase
    end
  end

endmodule
module uart_top #(
  parameter CLKS_PER_BIT = 16
)(
  input        clk,
  input        rst,
  input        tx_start,
  input  [7:0] tx_data,
  output [7:0] rx_data,
  output       rx_done,
  output       frame_err,
  output       busy
);

  wire line;   // TX output = RX input

  uart_tx #(.CLKS_PER_BIT(CLKS_PER_BIT)) u_tx (
    .clk      (clk),
    .rst      (rst),
    .tx_start (tx_start),
    .data     (tx_data),
    .tx       (line),
    .busy     (busy)
  );

  uart_rx #(.CLKS_PER_BIT(CLKS_PER_BIT)) u_rx (
    .clk       (clk),
    .rst       (rst),
    .rx        (line),
    .data      (rx_data),
    .rx_done   (rx_done),
    .frame_err (frame_err)
  );

endmodule
