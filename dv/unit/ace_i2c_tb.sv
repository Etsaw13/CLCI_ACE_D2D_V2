`timescale 1ns/1ps
module tb_ace_i2c;
  logic clk = 0, reset_n = 0, scl = 1, sda_low = 0;
  tri1 sda;
  assign sda = sda_low ? 1'b0 : 1'bz;
  always #5 clk = ~clk;
  module_a dut_a (
    .aclk(clk),
    .areset_n(reset_n), .awvalid(), .awready('0), .awid(), .awaddr(), .awlen(), .awsize(),
    .awburst(), .awregion(), .awlock(), .awcache(), .awprot(), .awqos(), .awsnoop(),
    .awdomain(), .awbar(), .awunique(), .wvalid(), .wready('0), .wdata(), .wstrb(), .wlast(),
    .bvalid('0), .bready(), .bid('0), .bresp('0), .arvalid(), .arready('0), .arid(),
    .araddr(), .arlen(), .arsize(), .arburst(), .arregion(), .arlock(), .arcache(), .arprot(),
    .arqos(), .arsnoop(), .ardomain(), .arbar(), .rvalid('0), .rready(), .rid('0), .rdata('0),
    .rresp('0), .rlast('0), .acvalid('0), .acready(), .acvid('0), .acaddr('0), .acsnoop('0),
    .acprot('0), .crvalid(), .crready('0), .crresp(), .cdvalid(), .cdready('0), .cddata(),
    .cdlast(), .rack(), .wack(),
    .i2c_scl(scl),
    .i2c_sda(sda), .ord_valid('0), .ord_ready(), .ord_write('0), .ord_arsnoop('0),
    .ord_awsnoop('0), .ord_awunique('0), .ord_addr('0),
    .cfg_ord_ext('0)
  );
  module_b dut_b (
    .aclk(clk),
    .areset_n(reset_n), .awvalid('0), .awready(), .awid('0), .awaddr('0), .awlen('0),
    .awsize('0), .awburst('0), .awregion('0), .awlock('0), .awcache('0), .awprot('0),
    .awqos('0), .awsnoop('0), .awdomain('0), .awbar('0), .awunique('0), .wvalid('0),
    .wready(), .wdata('0), .wstrb('0), .wlast('0), .bvalid(), .bready('0), .bid(), .bresp(),
    .arvalid('0), .arready(), .arid('0), .araddr('0), .arlen('0), .arsize('0), .arburst('0),
    .arregion('0), .arlock('0), .arcache('0), .arprot('0), .arqos('0), .arsnoop('0),
    .ardomain('0), .arbar('0), .rvalid(), .rready('0), .rid(), .rdata(), .rresp(), .rlast(),
    .acvalid(), .acready('0), .acvid(), .acaddr(), .acsnoop(), .acprot(), .crvalid('0),
    .crready(), .crresp('0), .cdvalid('0), .cdready(), .cddata('0), .cdlast('0), .rack('0),
    .wack('0),
    .i2c_scl(scl),
    .i2c_sda(sda)
  );
  task automatic start();
    sda_low=0; #120; scl=1; #120; sda_low=1; #120; scl=0; #120;
  endtask
  task automatic stop();
    sda_low=1; #120; scl=1; #120; sda_low=0; #120;
  endtask
  task automatic send(input logic [7:0] value, input bit ack=1);
    for (int i=7; i>=0; i--) begin
      sda_low=!value[i]; #120; scl=1; #120; scl=0;
    end
    #60; sda_low=0; #60; scl=1; #60;
    if (sda !== !ack) $fatal(1, "I2C byte %h ACK expected %b, SDA=%b", value, ack, sda);
    #60; scl=0; #120;
  endtask
  task automatic receive(output logic [7:0] value, input bit ack);
    sda_low=0;
    for (int i=7; i>=0; i--) begin
      #120; scl=1; #60; value[i]=sda; #60; scl=0;
    end
    #60; sda_low=ack; #60; scl=1; #120; scl=0; #60; sda_low=0; #60;
  endtask
  task automatic set_offset(input logic [6:0] addr, input logic [15:0] offset);
    start(); send({addr,1'b0}); send(offset[15:8]); send(offset[7:0]);
  endtask
  task automatic wr(input logic [6:0] addr, input logic [15:0] offset,
                    input logic [31:0] value, input bit ack=1);
    set_offset(addr,offset);
    for (int i=0; i<4; i++) send(value[i*8+:8], i==3 ? ack : 1'b1);
    stop();
  endtask
  task automatic expect_reg(input logic [6:0] addr, input logic [15:0] offset,
                            input logic [31:0] expected);
    logic [31:0] actual;
    logic [7:0] byte_value;
    set_offset(addr,offset); start(); send({addr,1'b1});
    for (int i=0; i<4; i++) begin
      receive(byte_value,i!=3);
      actual[i*8+:8]=byte_value;
    end
    stop();
    if (actual !== expected) $fatal(1, "I2C %h:%h expected %h got %h",addr,offset,expected,actual);
  endtask

  initial begin
    #100; reset_n=1;
    start(); send(8'h64,0); stop(); // No target at address 0x32.
    expect_reg(7'h30,16'h0004,32'h005a00a5);
    expect_reg(7'h31,16'h0004,32'h005a00a5);
    wr(7'h30,16'h0004,32'h03a50497);
    wr(7'h31,16'h0004,32'h00a50497);
    wr(7'h30,16'h0020,32'hff);
    expect_reg(7'h30,16'h0004,32'h03a50497);
    expect_reg(7'h31,16'h0004,32'h00a50497);
    expect_reg(7'h30,16'h0020,32'hff);
    set_offset(7'h30,16'h0004); send(8'h0); stop(); // Incomplete word.
    expect_reg(7'h30,16'h0004,32'h03a50497);
    wr(7'h31,16'h0ffc,32'h12345678,0);
    set_offset(7'h31,16'h0ffc); start(); send(8'h63,0); stop();
    expect_reg(7'h31,16'h0010,0);
    $display("ACE_I2C_PASS");
    $finish;
  end
  initial begin
    #500000; $fatal(1,"I2C watchdog");
  end
endmodule
