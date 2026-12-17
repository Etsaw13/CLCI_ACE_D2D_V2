`timescale 1ns/1ps
`default_nettype none

// One 32-bit register per transaction. 16-bit offset MSB first, data LSB first.
// Sample in clk; each SCL high/low phase must span at least eight clk cycles.
module ace_i2c_target #(parameter logic [6:0] I2C_ADDR = 7'h30) (
  input wire clk, reset_n, scl, sda,
  output wire sda_pull_low,
  output logic cfg_valid, cfg_write,
  output logic [11:0] cfg_addr,
  output logic [31:0] cfg_wdata,
  input wire [31:0] cfg_rdata,
  input wire cfg_error
);
  typedef enum logic [3:0] {
    IDLE, RX, ACK_SETUP, ACK_HIGH, ACK_END, TX, TX_ACK, TX_NEXT
  } state_t;
  typedef enum logic [1:0] {MORE, SEND, DONE} action_t;
  state_t state;
  action_t action;

  (* ASYNC_REG = "TRUE" *) logic [1:0] scl_sync, sda_sync;
  logic scl_prev, sda_prev, drive_low;
  logic [2:0] bit_index, rx_index;
  logic [1:0] tx_index;
  logic [7:0] shifter;
  logic [23:0] write_bytes;
  logic [31:0] read_bytes, tx_shift;
  logic [11:0] pointer;
  logic pointer_valid, offset_high_valid, ack_ok, read_ack;

  wire scl_rise = scl_sync[1] && !scl_prev;
  wire scl_fall = !scl_sync[1] && scl_prev;
  wire start = scl_sync[1] && scl_prev && sda_prev && !sda_sync[1];
  wire stop = scl_sync[1] && scl_prev && !sda_prev && sda_sync[1];
  wire [7:0] received = {shifter[6:0], sda_sync[1]};
  assign sda_pull_low = drive_low;

  always_ff @(posedge clk or negedge reset_n) begin
    if (!reset_n) begin
      scl_sync <= '1; sda_sync <= '1; scl_prev <= 1; sda_prev <= 1;
    end else begin
      scl_sync <= {scl_sync[0], scl};
      sda_sync <= {sda_sync[0], sda};
      scl_prev <= scl_sync[1];
      sda_prev <= sda_sync[1];
    end
  end

  always_ff @(posedge clk or negedge reset_n) begin
    if (!reset_n) begin
      state <= IDLE; action <= DONE; drive_low <= 0;
      bit_index <= 0; rx_index <= 0; tx_index <= 0; shifter <= 0;
      pointer <= 0; pointer_valid <= 0; offset_high_valid <= 0;
      ack_ok <= 0; read_ack <= 0;
      write_bytes <= 0; read_bytes <= 0; tx_shift <= 0;
      cfg_valid <= 0; cfg_write <= 0; cfg_addr <= 0; cfg_wdata <= 0;
    end else begin
      cfg_valid <= 0;
      if (cfg_valid) begin
        ack_ok <= !cfg_error;
        if (!cfg_write) read_bytes <= cfg_rdata;
      end
      if (start || stop) begin
        state <= start ? RX : IDLE;
        drive_low <= 0;
        bit_index <= 0;
        rx_index <= 0;
      end else case (state)
        IDLE: drive_low <= 0;
        RX: if (scl_rise) begin
          shifter <= received;
          bit_index <= bit_index + 1'b1;
          if (bit_index == 7) begin
            state <= ACK_SETUP;
            ack_ok <= 1;
            action <= MORE;
            rx_index <= rx_index + 1'b1;
            case (rx_index)
              0: begin
                if (received[7:1] != I2C_ADDR) begin
                  ack_ok <= 0; action <= DONE;
                end else if (received[0]) begin
                  ack_ok <= 0;
                  action <= pointer_valid ? SEND : DONE;
                  if (pointer_valid) begin
                    cfg_addr <= pointer; cfg_write <= 0; cfg_valid <= 1;
                  end
                end else pointer_valid <= 0;
              end
              1: begin
                offset_high_valid <= received[7:4] == 0;
                pointer[11:8] <= received[3:0];
                ack_ok <= received[7:4] == 0;
              end
              2: begin
                pointer[7:0] <= received;
                pointer_valid <= offset_high_valid && received[1:0] == 0;
                ack_ok <= offset_high_valid && received[1:0] == 0;
              end
              3: write_bytes[7:0] <= received;
              4: write_bytes[15:8] <= received;
              5: write_bytes[23:16] <= received;
              6: begin
                action <= DONE; ack_ok <= 0;
                if (pointer_valid) begin
                  cfg_addr <= pointer; cfg_wdata <= {received, write_bytes[23:0]};
                  cfg_write <= 1; cfg_valid <= 1;
                end
              end
              default: begin ack_ok <= 0; action <= DONE; end
            endcase
          end
        end
        ACK_SETUP: if (scl_fall) begin drive_low <= ack_ok; state <= ACK_HIGH; end
        ACK_HIGH: if (scl_rise) state <= ACK_END;
        ACK_END: if (scl_fall) begin
          drive_low <= 0;
          if (!ack_ok || action == DONE) state <= IDLE;
          else if (action == SEND) begin
            tx_shift <= read_bytes; tx_index <= 0; bit_index <= 7;
            drive_low <= !read_bytes[7]; state <= TX;
          end else state <= RX;
        end
        TX: if (scl_fall) begin
          if (bit_index == 0) begin
            drive_low <= 0;
            state <= TX_ACK;
          end else begin
            bit_index <= bit_index - 1'b1;
            drive_low <= !tx_shift[bit_index-1'b1];
          end
        end
        TX_ACK: if (scl_rise) begin read_ack <= !sda_sync[1]; state <= TX_NEXT; end
        TX_NEXT: if (scl_fall) begin
          if (!read_ack || tx_index == 3) state <= IDLE;
          else begin
            drive_low <= !tx_shift[15]; tx_shift <= tx_shift >> 8;
            tx_index <= tx_index + 1'b1; bit_index <= 7; state <= TX;
          end
        end
        default: state <= IDLE;
      endcase
    end
  end
endmodule
`default_nettype wire
