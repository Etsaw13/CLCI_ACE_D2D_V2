`timescale 1ns/1ps

// Digital testbench controller for a shared I2C bus. device_addr selects the
// target for each transaction; use a short SCL period for link simulation while
// still meeting the target's minimum number of sampling clocks per bit.
module ace_dv_i2c_controller (
  input wire clk, request, write_access,
  input wire [6:0] device_addr,
  input wire [11:0] address,
  input wire [31:0] write_data,
  output logic [31:0] read_data = 0,
  output logic done = 0, error = 0,
  output logic scl = 1,
  inout wire sda
);
  localparam int HALF_CYCLES = 10;
  logic sda_pull_low = 0;
  assign sda = sda_pull_low ? 1'b0 : 1'bz;

  task automatic half_period();
    repeat (HALF_CYCLES) @(negedge clk);
  endtask

  task automatic start();
    sda_pull_low=0; half_period();
    scl=1; half_period();
    sda_pull_low=1; half_period();
    scl=0;
  endtask

  task automatic stop();
    sda_pull_low=1; half_period();
    scl=1; half_period();
    sda_pull_low=0; half_period();
  endtask

  task automatic send(input logic [7:0] value, output bit ack);
    for (int i=7; i>=0; i--) begin
      sda_pull_low=!value[i]; half_period();
      scl=1; half_period(); scl=0;
    end
    half_period(); sda_pull_low=0; half_period();
    scl=1; half_period(); ack=(sda===1'b0); scl=0;
    half_period();
  endtask

  task automatic receive(output logic [7:0] value, input bit ack);
    sda_pull_low=0;
    for (int i=7; i>=0; i--) begin
      half_period(); scl=1; half_period(); value[i]=sda; scl=0;
    end
    half_period(); sda_pull_low=ack; half_period();
    scl=1; half_period(); scl=0;
    half_period(); sda_pull_low=0;
  endtask

  task automatic transfer(output logic [31:0] result, output logic failed);
    bit ack;
    logic [7:0] received_byte;
    result=0;
    start(); send({device_addr,1'b0},ack);
    if (ack) send({4'b0,address[11:8]},ack);
    if (ack) send(address[7:0],ack);
    if (write_access) begin
      for (int i=0; i<4 && ack; i++) send(write_data[i*8+:8],ack);
    end else if (ack) begin
      start(); send({device_addr,1'b1},ack);
      if (ack) for (int i=0; i<4; i++) begin
        receive(received_byte,i!=3);
        result[i*8+:8]=received_byte;
      end
    end
    stop();
    failed=!ack;
  endtask

  initial forever begin
    wait (request === 1'b1);
    transfer(read_data,error);
    done=1;
    wait (request !== 1'b1);
    done=0;
  end
endmodule
