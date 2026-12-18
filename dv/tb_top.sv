`timescale 1ns/1ps
`default_nettype none
module tb_ace_clci_2die_smoke;
  import ace_pkg::*;
  import ace_dv_model_pkg::*;
  import ace_dv_checker_pkg::*;
  import ace_dv_runtime_cov_pkg::*;
  M2_clci_ucie_s die0();
  M2_clci_ucie_s die1();
reg pclk;
reg presetn;
reg top_pll_800mhz;
reg soc_i_pclk;
reg soc_i_presetn;
reg reset_n;
reg ref_clk;

reg axi_5_clk;
reg axi_5_rst_n;
reg ace_clk;
reg ace_rst_n;

reg mcu_trst_n;



  logic [1:0] cfg_sel,cfg_access,cfg_write;
  logic [11:0] cfg_addr[2];
  logic [31:0] cfg_wdata[2];
  wire [31:0] cfg_rdata[2];
  wire [1:0] cfg_ready,cfg_error;
  wire [9:0] src_valid,src_ready,dst_valid,dst_ready;
  wire [255:0] src_payload[10],dst_payload[10];
  dv_checker checks;
  bit checking=0,done=0,reports_saved=0,main_enabled=0,home_enabled=0;
  string test_name="smoke",direction="write",stage="boot",report_dir=".";
  string code_backend="off";
  int data_mode=0,burst_beats=4,tx_target=64,direction_number=0;
  int link_timeout_us=1000,run_timeout_us=500,global_timeout_us=3000;
  int drain_timeout_cycles=50000,progress_us=10,snoop_gap=10;
  int prbs_code=165,xcode=90;
  logic [63:0] base_argument=64'h20000000;
  logic [31:0] status_a,status_b,value;
  realtime traffic_start;

`ifdef ACE_DV_I2C
wire i2c_scl;
tri1 i2c_sda;
  localparam logic [6:0] I2C_ADDR_A = 7'h30;
  localparam logic [6:0] I2C_ADDR_B = 7'h31;
  wire i2c_req_0, i2c_req_1;
  wire i2c_select_1;
  wire i2c_request;
  wire i2c_write;
  wire [6:0] i2c_device_addr;
  wire [11:0] i2c_addr;
  wire [31:0] i2c_wdata;
  wire [31:0] i2c_rdata;
  wire i2c_done, i2c_error;
  assign i2c_req_0 = cfg_sel[0] && cfg_access[0];
  assign i2c_req_1 = cfg_sel[1] && cfg_access[1];
  assign i2c_select_1 = i2c_req_1 && !i2c_req_0;
  assign i2c_request = i2c_req_0 || i2c_req_1;
  assign i2c_device_addr = i2c_select_1 ? I2C_ADDR_B : I2C_ADDR_A;
  assign i2c_write = i2c_select_1 ? cfg_write[1] : cfg_write[0];
  assign i2c_addr = i2c_select_1 ? cfg_addr[1] : cfg_addr[0];
  assign i2c_wdata = i2c_select_1 ? cfg_wdata[1] : cfg_wdata[0];
  localparam int CONFIG_TIMEOUT_CYCLES = 4096;
  localparam string CONFIG_TRANSPORT = "I2C";
`else
  localparam int CONFIG_TIMEOUT_CYCLES = 16;
  localparam string CONFIG_TRANSPORT = "CFG_TEST_PORT";
`endif

module_a u_master (
    .aclk(ace_clk), .areset_n(ace_rst_n),
    .awvalid(die0.ace_slv2_awvalid), .awready(die0.ace_slv2_awready),
    .awid(die0.ace_slv2_awid), .awaddr(die0.ace_slv2_awaddr),
    .awlen(die0.ace_slv2_awlen), .awsize(die0.ace_slv2_awsize),
    .awburst(die0.ace_slv2_awburst), .awregion(die0.ace_slv2_awregion),
    .awlock(die0.ace_slv2_awlock), .awcache(die0.ace_slv2_awcache),
    .awprot(die0.ace_slv2_awprot), .awqos(die0.ace_slv2_awqos),
    .awsnoop(die0.ace_slv2_awsnoop), .awdomain(die0.ace_slv2_awdomain),
    .awbar(die0.ace_slv2_awbar), .awunique(die0.ace_slv2_awunique),
    .wvalid(die0.ace_slv2_wvalid), .wready(die0.ace_slv2_wready),
    .wdata(die0.ace_slv2_wdata), .wstrb(die0.ace_slv2_wstrb),
    .wlast(die0.ace_slv2_wlast),
    .bvalid(die0.ace_slv2_bvalid), .bready(die0.ace_slv2_bready),
    .bid(die0.ace_slv2_bid), .bresp(die0.ace_slv2_bresp),
    .arvalid(die0.ace_slv2_arvalid), .arready(die0.ace_slv2_arready),
    .arid(die0.ace_slv2_arid), .araddr(die0.ace_slv2_araddr),
    .arlen(die0.ace_slv2_arlen), .arsize(die0.ace_slv2_arsize),
    .arburst(die0.ace_slv2_arburst), .arregion(die0.ace_slv2_arregion),
    .arlock(die0.ace_slv2_arlock), .arcache(die0.ace_slv2_arcache),
    .arprot(die0.ace_slv2_arprot), .arqos(die0.ace_slv2_arqos),
    .arsnoop(die0.ace_slv2_arsnoop), .ardomain(die0.ace_slv2_ardomain),
    .arbar(die0.ace_slv2_arbar),
    .rvalid(die0.ace_slv2_rvalid), .rready(die0.ace_slv2_rready),
    .rid(die0.ace_slv2_rid), .rdata(die0.ace_slv2_rdata),
    .rresp(die0.ace_slv2_rresp), .rlast(die0.ace_slv2_rlast),
    .acvalid(die0.ace_slv2_acvalid), .acready(die0.ace_slv2_acready), .acvid(die0.ace_slv2_acvid),
    .acaddr(die0.ace_slv2_acaddr), .acsnoop(die0.ace_slv2_acsnoop), .acprot(die0.ace_slv2_acprot),
    .crvalid(die0.ace_slv2_crvalid), .crready(die0.ace_slv2_crready), .crresp(die0.ace_slv2_crresp),
    .cdvalid(die0.ace_slv2_cdvalid), .cdready(die0.ace_slv2_cdready),
    .cddata(die0.ace_slv2_cddata), .cdlast(die0.ace_slv2_cdlast),
    .rack(die0.ace_slv2_rack), .wack(die0.ace_slv2_wack),
`ifdef ACE_DV_I2C
    .i2c_scl(i2c_scl), .i2c_sda(i2c_sda),
`else
    .cfg_valid(cfg_sel[0] && cfg_access[0]), .cfg_write(cfg_write[0]),
    .cfg_addr(cfg_addr[0]), .cfg_wdata(cfg_wdata[0]),
    .cfg_rdata(cfg_rdata[0]), .cfg_error(cfg_error[0]),
`endif
    .ord_valid(1'b0), .ord_ready(),
    .ord_write(1'b0), .ord_arsnoop(4'b0), .ord_awsnoop(3'b0),
    .ord_awunique(1'b0), .ord_addr({ADDR_W{1'b0}}), .cfg_ord_ext(1'b0)
);
module_b u_slave (
    .aclk(ace_clk), .areset_n(ace_rst_n),
    .awvalid(die1.ace_mst2_awvalid), .awready(die1.ace_mst2_awready),
    .awid(die1.ace_mst2_awid), .awaddr(die1.ace_mst2_awaddr),
    .awlen(die1.ace_mst2_awlen), .awsize(die1.ace_mst2_awsize),
    .awburst(die1.ace_mst2_awburst), .awregion(die1.ace_mst2_awregion),
    .awlock(die1.ace_mst2_awlock), .awcache(die1.ace_mst2_awcache),
    .awprot(die1.ace_mst2_awprot), .awqos(die1.ace_mst2_awqos),
    .awsnoop(die1.ace_mst2_awsnoop), .awdomain(die1.ace_mst2_awdomain),
    .awbar(die1.ace_mst2_awbar), .awunique(die1.ace_mst2_awunique),
    .wvalid(die1.ace_mst2_wvalid), .wready(die1.ace_mst2_wready),
    .wdata(die1.ace_mst2_wdata), .wstrb(die1.ace_mst2_wstrb),
    .wlast(die1.ace_mst2_wlast),
    .bvalid(die1.ace_mst2_bvalid), .bready(die1.ace_mst2_bready),
    .bid(die1.ace_mst2_bid), .bresp(die1.ace_mst2_bresp),
    .arvalid(die1.ace_mst2_arvalid), .arready(die1.ace_mst2_arready),
    .arid(die1.ace_mst2_arid), .araddr(die1.ace_mst2_araddr),
    .arlen(die1.ace_mst2_arlen), .arsize(die1.ace_mst2_arsize),
    .arburst(die1.ace_mst2_arburst), .arregion(die1.ace_mst2_arregion),
    .arlock(die1.ace_mst2_arlock), .arcache(die1.ace_mst2_arcache),
    .arprot(die1.ace_mst2_arprot), .arqos(die1.ace_mst2_arqos),
    .arsnoop(die1.ace_mst2_arsnoop), .ardomain(die1.ace_mst2_ardomain),
    .arbar(die1.ace_mst2_arbar),
    .rvalid(die1.ace_mst2_rvalid), .rready(die1.ace_mst2_rready),
    .rid(die1.ace_mst2_rid), .rdata(die1.ace_mst2_rdata),
    .rresp(die1.ace_mst2_rresp), .rlast(die1.ace_mst2_rlast),
    .acvalid(die1.ace_mst2_acvalid), .acready(die1.ace_mst2_acready), .acvid(die1.ace_mst2_acvid),
    .acaddr(die1.ace_mst2_acaddr), .acsnoop(die1.ace_mst2_acsnoop), .acprot(die1.ace_mst2_acprot),
    .crvalid(die1.ace_mst2_crvalid), .crready(die1.ace_mst2_crready), .crresp(die1.ace_mst2_crresp),
    .cdvalid(die1.ace_mst2_cdvalid), .cdready(die1.ace_mst2_cdready),
    .cddata(die1.ace_mst2_cddata), .cdlast(die1.ace_mst2_cdlast),
    .rack(die1.ace_mst2_rack), .wack(die1.ace_mst2_wack),
`ifdef ACE_DV_I2C
    .i2c_scl(i2c_scl), .i2c_sda(i2c_sda)
`else
    .cfg_valid(cfg_sel[1] && cfg_access[1]), .cfg_write(cfg_write[1]),
    .cfg_addr(cfg_addr[1]), .cfg_wdata(cfg_wdata[1]),
    .cfg_rdata(cfg_rdata[1]), .cfg_error(cfg_error[1])
`endif
);
`ifdef ACE_DV_I2C
ace_dv_i2c_controller config_controller (
    .clk(ace_clk), .request(i2c_request),
    .write_access(i2c_write), .device_addr(i2c_device_addr),
    .address(i2c_addr), .write_data(i2c_wdata),
    .read_data(i2c_rdata), .done(i2c_done), .error(i2c_error),
    .scl(i2c_scl), .sda(i2c_sda)
);
assign cfg_rdata[0] = i2c_rdata;
assign cfg_rdata[1] = i2c_rdata;
assign cfg_error[0] = i2c_error;
assign cfg_error[1] = i2c_error;
assign cfg_ready[0] = i2c_done && !i2c_select_1;
assign cfg_ready[1] = i2c_done && i2c_select_1;
`else
assign cfg_ready[0] = 1'b1;
assign cfg_ready[1] = 1'b1;
`endif

initial begin
    pclk = 1'b0;
    top_pll_800mhz = 1'b0;
    soc_i_pclk = 1'b0;
    ref_clk = 1'b0;
    axi_5_clk = 1'b0;
    ace_clk  = 1'b0;

    presetn = 1'b0;
    soc_i_presetn = 1'b0;
    reset_n = 1'b0;
    axi_5_rst_n = 1'b0;
    ace_rst_n = 1'b0;

    mcu_trst_n = 1'b0;

    #50ns;
    mcu_trst_n = 1'b1;
    
    #100ns;

    presetn = 1'b1;
    soc_i_presetn = 1'b1;
    reset_n = 1'b1;
    axi_5_rst_n = 1'b1;
    ace_rst_n = 1'b1;

end

always begin #2.5ns pclk = ~pclk; end                   // 200MHz
always begin #2.5ns soc_i_pclk = ~soc_i_pclk; end       // 200MHz
always begin #20ns ref_clk = ~ref_clk; end              // 25MHz
always begin #0.5ns axi_5_clk = ~axi_5_clk; end          // 1GHz
always begin #0.5ns ace_clk = ~ace_clk; end            // 1GHz ACE/APB clock


assign die0.pclk = pclk;         
assign die0.presetn = presetn;
assign die0.top_pll_800mhz = 'b0; 
assign die0.clci_mode_sel = 'b0;  
assign die0.boot_sel = 'b0;       
assign die0.strapping_mode = 4'b0001; // software sideband, ref_clk, mainband auto-link 
assign die0.gpio_in_sideband = 'b0;     
assign die0.chiplet_id = 'b0;
assign die0.i2c_id_vld = 'b0;     
assign die0.i2c_id = 'b0;         
assign die0.mcu_wdt_sim_speed = 'b0;
assign die0.mcu_id = 'b0;               
assign die0.mcu_jtag_id = 'b0;          
assign die0.mcu_tck = 'b0;
assign die0.mcu_tms = 'b0;
assign die0.mcu_tdi = 'b0;
assign die0.mcu_trst_n = mcu_trst_n;
assign die0.mcu_uart_rx0 = 1'b1;
assign die0.mcu_uart_rx1 = 1'b1;
assign die0.mcu_scl_in = 'b1;
assign die0.mcu_sda_in = 'b1;
assign die0.soc_i_pclk = soc_i_pclk;
assign die0.soc_i_presetn = soc_i_presetn;
assign die0.soc_i_psel = 'b0;
assign die0.soc_i_penable = 'b0;
assign die0.soc_i_pwrite = 'b0;
assign die0.soc_i_paddr = 'b0;
assign die0.soc_i_pwdata = 'b0;
assign die0.ace_2_rst_n = ace_rst_n;
assign die0.ace_2_clk = ace_clk;
assign die0.ace_mst2_bvalid = 'b0;
assign die0.ace_mst2_bid = 'b0;
assign die0.ace_mst2_bresp = 'b0;
assign die0.ace_mst2_acvalid = 'b0;
assign die0.ace_mst2_acvid = 'b0;
assign die0.ace_mst2_acaddr = 'b0;
assign die0.ace_mst2_acsnoop = 'b0;
assign die0.ace_mst2_acprot = 'b0;
assign die0.ace_mst2_rvalid = 'b0;
assign die0.ace_mst2_rid = 'b0;
assign die0.ace_mst2_rdata = 'b0;
assign die0.ace_mst2_rresp = 'b0;
assign die0.ace_mst2_rlast = 'b0;
assign die0.ace_mst2_awready = 1'b1;
assign die0.ace_mst2_arready = 1'b1;
assign die0.ace_mst2_crready = 1'b1;
assign die0.ace_mst2_wready = 1'b1;
assign die0.ace_mst2_cdready = 1'b1;
assign die0.sideband_dat = 'b0;
assign die0.reset_n = reset_n;  
assign die0.test_mode = 'b0;
assign die0.scan_en = 'b0;
assign die0.scan_clk_20 = 'b0;
assign die0.scan_clk_20_tx = 'b0;
assign die0.scan_clk_20_rx = 'b0;
assign die0.scan_clk_80 = 'b0;
assign die0.ref_clk = ref_clk;
assign die0.syn_pll_in = 'b0;
assign die0.vmon_clci_phy_avdd_st_0     = 'b1;
assign die0.vmon_clci_phy_avdd_st_ck_0  = 'b1;
assign die0.vmon_clci_phy_avss_st_0     = 'b0;
assign die0.vmon_clci_phy_avss_st_ck_0  = 'b0;
assign die0.vmon_clci_phy_avdd_st_1     = 'b1;
assign die0.vmon_clci_phy_avdd_st_ck_1  = 'b1;
assign die0.vmon_clci_phy_avss_st_1     = 'b0;
assign die0.vmon_clci_phy_avss_st_ck_1  = 'b0;
assign die0.EXT_CLK_P = 'b0;
assign die0.EXT_CLK_N = 'b0;


assign die1.pclk = pclk;         
assign die1.presetn = presetn;
assign die1.top_pll_800mhz = 'b0; 
assign die1.clci_mode_sel = 'b0;  
assign die1.boot_sel = 'b0;       
assign die1.strapping_mode = 4'b0001; // software sideband, ref_clk, mainband auto-link 
assign die1.gpio_in_sideband = 'b0;     
assign die1.chiplet_id = 'b0;
assign die1.i2c_id_vld = 'b0;     
assign die1.i2c_id = 'b0;         
assign die1.mcu_wdt_sim_speed = 'b0;
assign die1.mcu_id = 'b0;               
assign die1.mcu_jtag_id = 'b0;          
assign die1.mcu_tck = 'b0;
assign die1.mcu_tms = 'b0;
assign die1.mcu_tdi = 'b0;
assign die1.mcu_trst_n = mcu_trst_n;
assign die1.mcu_uart_rx0 = 1'b1;
assign die1.mcu_uart_rx1 = 1'b1;
assign die1.mcu_scl_in = 'b1;
assign die1.mcu_sda_in = 'b1;
assign die1.soc_i_pclk = soc_i_pclk;
assign die1.soc_i_presetn = soc_i_presetn;
assign die1.soc_i_psel = 'b0;
assign die1.soc_i_penable = 'b0;
assign die1.soc_i_pwrite = 'b0;
assign die1.soc_i_paddr = 'b0;
assign die1.soc_i_pwdata = 'b0;
assign die1.ace_2_rst_n = ace_rst_n;
assign die1.ace_2_clk = ace_clk;
assign die1.ace_slv2_awvalid = 'b0;
assign die1.ace_slv2_awid = 'b0;
assign die1.ace_slv2_awaddr = 'b0;
assign die1.ace_slv2_awlen = 'b0;
assign die1.ace_slv2_awsize = 'b0;
assign die1.ace_slv2_awburst = 'b0;
assign die1.ace_slv2_awregion = 'b0;
assign die1.ace_slv2_awlock = 'b0;
assign die1.ace_slv2_awcache = 'b0;
assign die1.ace_slv2_awprot = 'b0;
assign die1.ace_slv2_awqos = 'b0;
assign die1.ace_slv2_awsnoop = 'b0;
assign die1.ace_slv2_awdomain = 'b0;
assign die1.ace_slv2_awbar = 'b0;
assign die1.ace_slv2_awunique = 'b0;
assign die1.ace_slv2_arvalid = 'b0;
assign die1.ace_slv2_arid = 'b0;
assign die1.ace_slv2_araddr = 'b0;
assign die1.ace_slv2_arlen = 'b0;
assign die1.ace_slv2_arsize = 'b0;
assign die1.ace_slv2_arburst = 'b0;
assign die1.ace_slv2_arregion = 'b0;
assign die1.ace_slv2_arlock = 'b0;
assign die1.ace_slv2_arcache = 'b0;
assign die1.ace_slv2_arprot = 'b0;
assign die1.ace_slv2_arqos = 'b0;
assign die1.ace_slv2_arsnoop = 'b0;
assign die1.ace_slv2_ardomain = 'b0;
assign die1.ace_slv2_arbar = 'b0;
assign die1.ace_slv2_crvalid = 'b0;
assign die1.ace_slv2_crresp = 'b0;
assign die1.ace_slv2_wvalid = 'b0;
assign die1.ace_slv2_wdata = 'b0;
assign die1.ace_slv2_wstrb = 'b0;
assign die1.ace_slv2_wlast = 'b0;
assign die1.ace_slv2_cdvalid = 'b0;
assign die1.ace_slv2_cddata = 'b0;
assign die1.ace_slv2_cdlast = 'b0;
assign die1.ace_slv2_wack = 'b0;
assign die1.ace_slv2_rack = 'b0;
assign die1.ace_slv2_bready = 'b0;
assign die1.ace_slv2_acready = 'b0;
assign die1.ace_slv2_rready = 'b0;
assign die1.sideband_dat = 'b0;
assign die1.reset_n = reset_n;  
assign die1.test_mode = 'b0;
assign die1.scan_en = 'b0;
assign die1.scan_clk_20 = 'b0;
assign die1.scan_clk_20_tx = 'b0;
assign die1.scan_clk_20_rx = 'b0;
assign die1.scan_clk_80 = 'b0;
assign die1.ref_clk = ref_clk;
assign die1.syn_pll_in = 'b0;
assign die1.vmon_clci_phy_avdd_st_0     = 'b1;
assign die1.vmon_clci_phy_avdd_st_ck_0  = 'b1;
assign die1.vmon_clci_phy_avss_st_0     = 'b0;
assign die1.vmon_clci_phy_avss_st_ck_0  = 'b0;
assign die1.vmon_clci_phy_avdd_st_1     = 'b1;
assign die1.vmon_clci_phy_avdd_st_ck_1  = 'b1;
assign die1.vmon_clci_phy_avss_st_1     = 'b0;
assign die1.vmon_clci_phy_avss_st_ck_1  = 'b0;
assign die1.EXT_CLK_P = 'b0;
assign die1.EXT_CLK_N = 'b0;


assign die0.RXCKSB      = die1.TXCKSB  ;
assign die0.RXDATASB    = die1.TXDATASB;
assign die0.RX_D        = die1.TX_D    ;
assign die0.RX_VLD      = die1.TX_VLD  ;
assign die0.RX_TRK      = die1.TX_TRK  ;
assign die0.RX_CLK_P    = die1.TX_CLK_P;
assign die0.RX_CLK_N    = die1.TX_CLK_N;

assign die1.RXCKSB      = die0.TXCKSB  ;
assign die1.RXDATASB    = die0.TXDATASB;
assign die1.RX_D        = die0.TX_D    ;
assign die1.RX_VLD      = die0.TX_VLD  ;
assign die1.RX_TRK      = die0.TX_TRK  ;
assign die1.RX_CLK_P    = die0.TX_CLK_P;
assign die1.RX_CLK_N    = die0.TX_CLK_N;


  `include "observe.svh"

  function automatic bit link_ready();
    return ace_rst_n===1'b1 &&
      die0.u_st_s_reg_inst0.rx_link_status===2'b11 &&
      die1.u_st_s_reg_inst0.rx_link_status===2'b11 &&
      die0.u_st_s_reg_inst0.pcs_rx_cmd_rx_link_ok===1'b1 &&
      die1.u_st_s_reg_inst0.pcs_rx_cmd_rx_link_ok===1'b1 &&
      die0.u_st_s_reg_inst0.pcs_mac_tx_ready_enable===1'b1 &&
      die1.u_st_s_reg_inst0.pcs_mac_tx_ready_enable===1'b1;
  endfunction
  function automatic bit quiet();
    return link_ready() && src_valid===10'b0 && dst_valid===10'b0 && checks.empty() &&
      u_master.st==u_master.M_IDLE && u_master.sn==u_master.S_IDLE &&
      u_slave.st==u_slave.B_IDLE && (u_slave.hs==u_slave.H_IDLE || u_slave.hs==u_slave.H_GAP) &&
      u_slave.aw_pend===1'b0 && u_slave.ar_pend===1'b0 && u_slave.scan_hit===1'b0;
  endfunction
  task automatic fail_test(input string reason);
    $display("DV_FAIL t=%0t stage=%s: %s",$time,stage,reason);
    $display("DV_FAIL_STATE A=%0d sn=%0d B=%0d home=%0d source(v/r)=%b/%b destination(v/r)=%b/%b requests=%0d",
      u_master.st,u_master.sn,u_slave.st,u_slave.hs,src_valid,src_ready,dst_valid,dst_ready,checks.requests);
    $fatal(1,"DV_FAIL: %s",reason);
  endtask
  task automatic transfer(input int side,input bit write_access,input logic [11:0] address,
      input logic [31:0] write_data,output logic [31:0] read_data,input bit expect_error=0);
    int waited;
    @(negedge ace_clk);
    cfg_sel[side]=1;cfg_access[side]=0;cfg_write[side]=write_access;
    cfg_addr[side]=address;cfg_wdata[side]=write_data;
    @(negedge ace_clk);cfg_access[side]=1;
    waited=0;
    do begin
      @(posedge ace_clk);#1ps;waited++;
      if(waited>CONFIG_TIMEOUT_CYCLES) fail_test("Configuration response timeout");
      if($isunknown(cfg_ready[side])) fail_test("Unknown configuration completion");
    end while(!cfg_ready[side]);
    read_data=cfg_rdata[side];
    if(cfg_error[side]!==expect_error)
      fail_test($sformatf("Configuration response side=%0d addr=%h expected=%b actual=%b",side,address,expect_error,cfg_error[side]));
    if($test$plusargs("APB_TRACE"))
      $display("CFG side=%0d write=%b addr=%03h wdata=%08h rdata=%08h error=%b",side,write_access,address,write_data,read_data,cfg_error[side]);
    @(negedge ace_clk);
    cfg_sel[side]=0;cfg_access[side]=0;cfg_write[side]=0;
  endtask
  task automatic write_reg(input int side,input logic [11:0] address,input logic [31:0] data);
    logic [31:0] ignored;
    transfer(side,1,address,data,ignored);
  endtask
  task automatic read_expect(input int side,input logic [11:0] address,input logic [31:0] expected);
    logic [31:0] actual;
    transfer(side,0,address,0,actual);
    if(actual!==expected) fail_test($sformatf("APB readback side=%0d addr=%h expected=%h actual=%h",side,address,expected,actual));
  endtask
  task automatic set_enable(input int side,input bit enable_value);
    write_reg(side,12'h000,{31'b0,enable_value});
    if(side==0) main_enabled=enable_value;else home_enabled=enable_value;
  endtask
  task automatic configure_agents(input int scenario);
    logic [31:0] a_data,b_data;
    a_data={4'b0,4'(scenario),8'(xcode),5'b0,3'(data_mode),8'(prbs_code)};
    b_data={8'b0,8'(xcode),5'b0,3'(data_mode),8'(prbs_code)};
    write_reg(0,12'h004,a_data);read_expect(0,12'h004,a_data);
    write_reg(0,12'h008,base_argument[31:0]);read_expect(0,12'h008,base_argument[31:0]);
    write_reg(0,12'h00c,{20'b0,base_argument[43:32]});read_expect(0,12'h00c,{20'b0,base_argument[43:32]});
    write_reg(0,12'h020,32'(burst_beats-1));read_expect(0,12'h020,32'(burst_beats-1));
    write_reg(1,12'h004,b_data);read_expect(1,12'h004,b_data);
    write_reg(1,12'h008,32'(snoop_gap));read_expect(1,12'h008,32'(snoop_gap));
    checks.mode=3'(data_mode);checks.code=8'(prbs_code);checks.fixed_byte=8'(xcode);
    checks.generator.base=base_argument[43:0];checks.generator.burst_len=8'(burst_beats-1);
    checks.generator.test_type=scenario;
  endtask
  task automatic apb_case();
    logic [31:0] ignored;
    stage="APB reset/readback";
    read_expect(0,12'h000,0);read_expect(1,12'h000,0);
    read_expect(0,12'h004,32'h005a00a5);read_expect(1,12'h004,32'h005a00a5);
    read_expect(0,12'h008,32'h20000000);read_expect(0,12'h00c,0);
    read_expect(0,12'h020,3);read_expect(1,12'h008,10);
    read_expect(0,12'h010,0);read_expect(1,12'h010,0);
    write_reg(0,12'h004,32'h045a05a7);read_expect(0,12'h004,32'h045a05a7);
    write_reg(1,12'h004,32'h00a60337);read_expect(1,12'h004,32'h00a60337);
    write_reg(0,12'h008,32'h12345670);read_expect(0,12'h008,32'h12345670);
    write_reg(0,12'h00c,32'hffffffff);read_expect(0,12'h00c,32'h00000fff);
    write_reg(0,12'h020,255);read_expect(0,12'h020,255);
    write_reg(1,12'h008,32'h000003ff);read_expect(1,12'h008,32'h000003ff);
    write_reg(0,12'h014,32'hdeadbeef);read_expect(0,12'h014,0);
    write_reg(1,12'h014,32'hdeadbeef);read_expect(1,12'h014,0);
    transfer(0,0,12'hffc,0,ignored,1);transfer(1,1,12'hffc,32'hffffffff,ignored,1);
    read_expect(1,12'h004,32'h00a60337);
    write_reg(0,12'h000,2);read_expect(0,12'h000,0);
    write_reg(1,12'h000,3);read_expect(1,12'h000,1);set_enable(1,0);
    if(checks.requests!=0 || !quiet()) fail_test("APB-only case unexpectedly generated ACE traffic");
    $display("APB_CHECK_PASS reset/config/RO/undefined-address/clear-pulse");
  endtask
  task automatic drain();
    int stable;
    stable=0;stage="drain";
    for(int n=0;n<drain_timeout_cycles;n++) begin
      @(negedge ace_clk);
      if(quiet() && u_master.o_cnt_tx===32'(checks.requests) &&
         u_slave.o_cnt_wr===32'(checks.writes) && u_slave.o_cnt_rd===32'(checks.reads)) stable++;
      else stable=0;
      if(stable==16) return;
    end
    fail_test("DRAIN_TIMEOUT: queues/ACKs/Home directory did not close");
  endtask
  // Read-only phase closure: a valid Home directory entry is allowed here.
  function automatic bit phase_quiet();
    return link_ready() && src_valid===10'b0 && dst_valid===10'b0 && checks.empty() &&
      u_master.st==u_master.M_IDLE && u_master.sn==u_master.S_IDLE &&
      u_slave.st==u_slave.B_IDLE && (u_slave.hs==u_slave.H_IDLE || u_slave.hs==u_slave.H_GAP) &&
      u_slave.aw_pend===1'b0 && u_slave.ar_pend===1'b0 &&
      u_master.o_cnt_tx===32'(checks.requests) &&
      u_slave.o_cnt_wr===32'(checks.writes) && u_slave.o_cnt_rd===32'(checks.reads);
  endfunction
  task automatic settle_phase();
    int stable;
    stable=0;
    for(int n=0;n<drain_timeout_cycles;n++) begin
      @(negedge ace_clk);
      if(phase_quiet()) stable++;else stable=0;
      if(stable==16) return;
    end
    fail_test("DIRECTED_PHASE_TIMEOUT: main responses/ACKs or snoop did not close");
  endtask
  task automatic expect_line(input logic [1:0] expected_state,input string label_text);
    int slot;
    logic [127:0] expected;
    slot=int'(base_argument[5:4]);
    expected=expected_data(base_argument[43:0],3'(data_mode),8'(prbs_code),8'(xcode));
    if(u_master.c_valid[slot]!==1'b1 || u_master.c_tag[slot]!==base_argument[43:4] ||
       u_master.c_state[slot]!==expected_state || u_master.c_data[slot]!==expected ||
       u_slave.dir_valid[slot]!==1'b1 || u_slave.dir_tag[slot]!==base_argument[43:4] ||
       u_slave.dir_state[slot]!==expected_state || u_slave.mem_written[slot]!==1'b1 ||
       u_slave.mem_tag[slot]!==base_argument[43:4] || u_slave.mem[slot]!==expected)
      fail_test({"DIRECTED_STATE_DATA: ",label_text});
    for(int n=0;n<4;n++)
      if(n!=slot && (u_master.c_valid[n]!==1'b0 || u_slave.dir_valid[n]!==1'b0))
        fail_test("DIRECTED_STATE: unexpected second valid line");
    $display("DV_DIRECTED_EVIDENCE phase=%s addr=%h state=%0d data=%032h requests=%0d WACK=%0d CR=%0d rotation=%0d",
      label_text,base_argument[43:0],expected_state,expected,checks.requests,checks.nd[WACK],checks.nd[CR],u_slave.h_rot);
  endtask
  task automatic expect_invalid(input string label_text);
    int slot;
    logic [127:0] expected;
    slot=int'(base_argument[5:4]);
    expected=expected_data(base_argument[43:0],3'(data_mode),8'(prbs_code),8'(xcode));
    if(u_master.c_data[slot]!==expected || u_slave.mem[slot]!==expected ||
       u_slave.mem_written[slot]!==1'b1 || u_slave.mem_tag[slot]!==base_argument[43:4])
      fail_test({"DIRECTED_INVALID_DATA: ",label_text});
    if(u_master.c_valid[slot]!==1'b0 || u_slave.dir_valid[slot]!==1'b0)
      fail_test({"DIRECTED_INVALID: ",label_text});
    $display("DV_DIRECTED_EVIDENCE phase=%s addr=%h cache_valid=0 directory_valid=0 CR=%0d rotation=%0d",
      label_text,base_argument[43:0],checks.nd[CR],u_slave.h_rot);
  endtask
  task automatic establish_uc();
    longint unsigned first_request;
    realtime limit_time;
    int minimum_new,slot;
    slot=int'(base_argument[5:4]);minimum_new=2;
    stage="directed WU/WLU setup";
    if(home_enabled) fail_test("DIRECTED_SETUP: Home must be disabled");
    // APB disable can take effect after an additional accepted request.
    // Check every real transaction, then retry if that last WU left no UC.
    for(int attempt=0;attempt<8;attempt++) begin
      first_request=checks.requests;
      set_enable(0,1);limit_time=$realtime+run_timeout_us*1us;
      while(checks.requests<first_request+minimum_new) begin
        @(negedge ace_clk);
        if($realtime>=limit_time) fail_test("DIRECTED_SETUP_TIMEOUT");
      end
      set_enable(0,0);settle_phase();
      if(checks.reads!=0 || checks.writes!=checks.requests)
        fail_test("DIRECTED_SETUP: unexpected read traffic");
      if(u_master.c_valid[slot] && u_master.c_state[slot]===ST_UC) begin
        expect_line(ST_UC,"UC established after WU/WLU and all ACKs");
        return;
      end
      if(u_master.c_valid[slot]!==1'b0 || u_slave.dir_valid[slot]!==1'b0)
        fail_test("DIRECTED_SETUP: unexpected state after a closed single-write phase");
      minimum_new=1;
    end
    fail_test("DIRECTED_SETUP: could not stop on WLU/UC within eight APB phases");
  endtask
  task automatic wait_home_cr(input longint unsigned required);
    realtime limit_time;
    limit_time=$realtime+run_timeout_us*1us;
    while(checks.nd[CR]<required) begin
      @(negedge ace_clk);
      if($realtime>=limit_time) fail_test("DIRECTED_HOME_TIMEOUT");
    end
  endtask
  task automatic directed_cache_case();
    longint unsigned previous_goal,first_read_request;
    realtime limit_time;
    int slot;
    slot=int'(base_argument[5:4]);
    // The long gap reserves a control window to disable Home through APB.
    // Snoop types still come entirely from the unmodified Home rotation.
    snoop_gap=255;
    stage="directed configuration";configure_agents(1);
    establish_uc();
    if(test_name=="cr_shared") begin
      // The directory already owns UC. A normal ReadShared therefore gets
      // R.IsShared and registers SC before Home is allowed to issue anything.
      stage="directed SC setup via ReadShared";configure_agents(2);
      first_read_request=checks.requests;
      set_enable(0,1);limit_time=$realtime+run_timeout_us*1us;
      while(checks.requests<first_read_request+1) begin
        @(negedge ace_clk);
        if($realtime>=limit_time) fail_test("DIRECTED_SHARED_SETUP_TIMEOUT");
      end
      set_enable(0,0);settle_phase();
      // An accepted same-line supplemental RS also leaves the line SC.
      // Advancing to the later RU/address is outside this controlled setup.
      if(!(checks.reads inside {1,2}) || checks.categories[1]!=checks.reads ||
         checks.hits[1][2]!=checks.reads || checks.hits[6][2]!=checks.reads ||
         checks.hits[8][3]!=checks.reads)
        fail_test("DIRECTED_SHARED_SETUP: expected one or two fully checked same-line ReadShared transactions");
      expect_line(ST_SC,"ReadShared R.IsShared established SC before Home");
    end
    if(u_slave.h_rot!==2'd0) fail_test("DIRECTED_SETUP: initial Home rotation is not RS");
    previous_goal=checks.hits[8][4];
    stage="directed Home ReadShared";set_enable(1,1);
    wait_home_cr(1);settle_phase();
    expect_line(ST_SC,"Home ReadShared retained correct data as SC");
    if(test_name=="cr_shared") begin
      if(checks.hits[5][1]!=1 || checks.hits[8][4]!=previous_goal ||
         checks.cache_observer.attempted[4]!=0)
        fail_test("DIRECTED_COVERAGE: SC ReadShared requires CR8 and must not claim UC_RS_SC");
    end else if(checks.hits[8][4]!=previous_goal+1 || checks.hits[5][3]!=1 ||
       checks.cache_observer.attempted[4]!=1 || checks.cache_observer.conflict[4]!=0 ||
       checks.cache_observer.not_matched(4)!=0)
      fail_test("DIRECTED_COVERAGE: UC_RS_SC requires CR24, one matched transition and zero conflicts");
    // Let the following MakeInvalid remove the line before refilling it.
    stage="directed SC MakeInvalid";wait_home_cr(2);set_enable(1,0);settle_phase();
    expect_invalid("SC MakeInvalid completed");
    if(u_slave.h_rot!==2'd2 || checks.nd[CR]!=2 || checks.hits[4][0]!=1 || checks.hits[4][1]!=1 || checks.hits[5][0]!=1)
      fail_test("DIRECTED_ROTATION: expected RS then MI");
    if(test_name=="cr_unique") begin
      establish_uc();
      stage="directed UC CleanInvalid";set_enable(1,1);wait_home_cr(3);
      set_enable(1,0);settle_phase();expect_invalid("UC CleanInvalid completed");
      if(u_slave.h_rot!==2'd3 || checks.nd[CR]!=3 || checks.hits[4][2]!=1 || checks.hits[5][0]!=2)
        fail_test("DIRECTED_ROTATION: expected CI before RO");
      establish_uc();
      stage="directed UC ReadOnce";set_enable(1,1);wait_home_cr(4);
      set_enable(1,0);settle_phase();expect_invalid("UC ReadOnce completed");
      if(checks.hits[5][2]!=1 || checks.hits[4][3]!=1 || checks.nd[CR]!=4 || u_slave.h_rot!==2'd0)
        fail_test("DIRECTED_COVERAGE: UC ReadOnce must deliver exactly one CR16");
    end
    if(checks.ns[CD]!=0 || checks.nd[CD]!=0) fail_test("DIRECTED_CLEAN: clean line unexpectedly returned CD");
    tx_target=(test_name=="cr_unique")?6:((test_name=="cr_shared")?3:2);
    if(checks.requests<tx_target) fail_test("DIRECTED_COUNT: insufficient completed setup requests");
    drain();
    $display("DV_DIRECTED_PASS test=%s UC_RS_SC=%0d CR16=%0d CR8=%0d conflicts=%0d completed=%0d",
      test_name,checks.hits[8][4],checks.hits[5][2],checks.hits[5][1],checks.cache_observer.conflict[4],checks.requests);
  endtask
  task automatic wait_requests(input longint unsigned required);
    realtime deadline;
    deadline=$realtime+run_timeout_us*1us;
    while(checks.requests<required) begin
      @(negedge ace_clk);
      if($realtime>=deadline) fail_test("DIRECTED_REQUEST_TIMEOUT");
    end
  endtask
  task automatic dirty_readonce_case();
    logic [43:0] dirty_address;
    logic [127:0] expected;
    longint unsigned prior_reads;
    int slot;
    dirty_address=base_argument[43:0]+44'd16;
    slot=int'(dirty_address[5:4]);
    expected=expected_data(dirty_address,3'(data_mode),8'(prbs_code),8'(xcode));
    stage="dirty ReadOnce: establish UD";
    configure_agents(2);
    set_enable(0,1);
    wait_requests(3); // RS, supplemental RS, RU at BASE+16
    set_enable(0,0);settle_phase();
    if(checks.reads!=3 || checks.hits[1][3]!=1 ||
       u_master.c_valid[slot]!==1'b1 || u_master.c_tag[slot]!==dirty_address[43:4] ||
       u_master.c_state[slot]!==ST_UD || u_master.c_data[slot]!==expected ||
       u_slave.dir_valid[slot]!==1'b1 || u_slave.dir_state[slot]!==ST_UD)
      fail_test("DIRTY_READONCE_SETUP: expected a matching dirty line after RU");

    stage="dirty ReadOnce: walk four burst starts";
    configure_agents(4);
    prior_reads=checks.reads;
    set_enable(0,1);
    wait_requests(prior_reads+4); // L2, L3, L0, L1
    set_enable(0,0);settle_phase();
    if(checks.categories[3]<4 || u_master.c_valid[slot]!==1'b1 ||
       u_master.c_tag[slot]!==dirty_address[43:4] ||
       u_master.c_state[slot]!==ST_UD || u_master.c_data[slot]!==expected)
      fail_test("DIRTY_READONCE_FAIL: nonallocating reads changed the dirty line");

    stage="dirty ReadOnce: return the original data";
    set_enable(1,1);drain();set_enable(1,0);
    if(checks.nd[CD]!=1 || u_slave.mem_written[slot]!==1'b1 ||
       u_slave.mem_tag[slot]!==dirty_address[43:4] || u_slave.mem[slot]!==expected)
      fail_test("DIRTY_READONCE_FAIL: CD did not return the original line");
    tx_target=7;
    $display("DV_DIRTY_READONCE_PASS addr=%h data=%h",dirty_address,expected);
  endtask
  task automatic data_alias_case();
    logic [43:0] target_address;
    logic [127:0] expected;
    int slot;
    target_address=base_argument[43:0]+44'd16;
    slot=int'(target_address[5:4]);
    expected=expected_data(target_address,3'(data_mode),8'(prbs_code),8'(xcode));
    stage="data alias: burst write";
    configure_agents(3);
    set_enable(0,1);wait_requests(1);
    set_enable(0,0);settle_phase();
    if(checks.categories[2]==0 || u_slave.mem_written[slot]!==1'b1 ||
       u_slave.mem_tag[slot]!==target_address[43:4] || u_slave.mem[slot]!==expected)
      fail_test("DATA_ALIAS_SETUP: burst beat 1 missing from memory");

    stage="data alias: single read at the stored address";
    base_argument=64'(target_address);
    configure_agents(2);
    set_enable(0,1);wait_requests(checks.requests+1);
    set_enable(0,0);settle_phase();
    if(checks.reads==0 || checks.categories[1]==0 ||
       u_master.c_valid[slot]!==1'b1 || u_master.c_tag[slot]!==target_address[43:4] ||
       u_master.c_data[slot]!==expected)
      fail_test("DATA_ALIAS_FAIL: single read disagreed with the stored burst beat");
    set_enable(1,1);drain();set_enable(1,0);
    tx_target=2;
    $display("DV_DATA_ALIAS_PASS addr=%h data=%h",target_address,expected);
  endtask
  task automatic check_status_results();
    transfer(0,0,12'h010,0,status_a);transfer(1,0,12'h010,0,status_b);
    if(status_a!==0 || status_b!==0) fail_test("Nonzero configuration/status error");
    read_expect(0,12'h014,32'(checks.requests));read_expect(0,12'h018,32'(checks.ns[AC]));
    read_expect(1,12'h014,32'(checks.writes));read_expect(1,12'h018,32'(checks.reads));
    read_expect(1,12'h01c,32'(checks.ns[AC]));
  endtask
  function automatic void save_reports(input bit complete);
    int fd;
    runtime_cov_count_t master_count,slave_count;
    if(reports_saved || checks==null) return;reports_saved=1;
    checks.save_coverage({report_dir,"/functional_coverage.txt"},complete);
    if(code_backend=="runtime") begin
      fd=$fopen({report_dir,"/runtime_code_coverage.txt"},"w");
      if(fd==0) $fatal(1,"Cannot create runtime code coverage report");
      $fdisplay(fd,"ACE_V2_RUNTIME version=1 completion=%s",complete?"FINAL":"PARTIAL");
      $fdisplay(fd,"SCOPE master=tb_ace_clci_2die_smoke.u_master slave=tb_ace_clci_2die_smoke.u_slave");
      for(int m=0;m<RUNTIME_METRICS;m++) begin
        master_count=runtime_sample(m,"tb_ace_clci_2die_smoke.u_master");
        slave_count=runtime_sample(m,"tb_ace_clci_2die_smoke.u_slave");
        $fdisplay(fd,"%s",runtime_row("master",m,master_count));
        $fdisplay(fd,"%s",runtime_row("slave",m,slave_count));
        $fdisplay(fd,"%s",runtime_pair_row(m,master_count,slave_count));
      end
      $fclose(fd);
    end
  endfunction
  initial begin : run_case
    int stable,scenario;
    realtime deadline;
    checks=new();
    cfg_sel=0;cfg_access=0;cfg_write=0;
    foreach(cfg_addr[i]) begin cfg_addr[i]=0;cfg_wdata[i]=0;end
    void'($value$plusargs("TEST=%s",test_name));void'($value$plusargs("DATA_MODE=%d",data_mode));
    void'($value$plusargs("BURST_BEATS=%d",burst_beats));void'($value$plusargs("TX_TARGET=%d",tx_target));
    void'($value$plusargs("DIRECTION=%s",direction));void'($value$plusargs("REPORT_DIR=%s",report_dir));
    void'($value$plusargs("CODE_COV=%s",code_backend));void'($value$plusargs("BASE_ADDR=%h",base_argument));
    void'($value$plusargs("PRBS_CODE=%d",prbs_code));void'($value$plusargs("XCODE=%d",xcode));
    void'($value$plusargs("SNOOP_GAP=%d",snoop_gap));void'($value$plusargs("LINK_TIMEOUT_US=%d",link_timeout_us));
    void'($value$plusargs("RUN_TIMEOUT_US=%d",run_timeout_us));void'($value$plusargs("GLOBAL_TIMEOUT_US=%d",global_timeout_us));
    void'($value$plusargs("DRAIN_TIMEOUT_CYC=%d",drain_timeout_cycles));void'($value$plusargs("PROGRESS_US=%d",progress_us));
    if(!(test_name inside {"apb","smoke","i2c_smoke","burst_boundary","uc_rs_sc","cr_unique","cr_shared",
                          "dirty_readonce","data_alias"}) || data_mode<0 || data_mode>5 ||
       burst_beats<2 || burst_beats>256 || tx_target<1 || tx_target>100000 ||
       !(direction inside {"write","read"}) || base_argument[63:44]!=0 || base_argument[3:0]!=0 ||
       prbs_code<0 || prbs_code>255 || xcode<0 || xcode>255 || snoop_gap<0 || snoop_gap>255 ||
       link_timeout_us<1 || run_timeout_us<1 || global_timeout_us<1 ||
       drain_timeout_cycles<16 || progress_us<0 || progress_us>1000)
      fail_test("Invalid simulation parameters");
    if(test_name=="burst_boundary" && tx_target!=1) fail_test("Boundary case uses TX_TARGET=1; run separate direction/length cases");
    if ((test_name=="i2c_smoke") != (CONFIG_TRANSPORT=="I2C"))
      fail_test("Test requires a matching configuration transport; use dv/sim/run.sh");
    $display("DV_CONFIG_TRANSPORT=%s",CONFIG_TRANSPORT);
    direction_number=(direction=="read");
    if(test_name=="burst_boundary" && int'(base_argument[11:0])+burst_beats*16>4096)
      fail_test("Boundary case start address/length crosses 4KB");
    if(test_name inside {"dirty_readonce","data_alias"})
      if(burst_beats!=4 || int'(base_argument[11:0])+112>4096 ||
         base_argument[43:0]>44'hfffffffff90)
        fail_test("Fix regression requires four beats and room for seven lines");
    deadline=$realtime+link_timeout_us*1us;stable=0;
    while(stable<8) begin
      @(negedge ace_clk);
      if(link_ready()) stable++;else stable=0;
      if($realtime>=deadline) fail_test("LINK_TIMEOUT");
    end
    $display("DV_LINK_READY t=%0t complete links stable for eight ACE cycles",$time);
    checking=1;
    if(test_name=="apb") begin apb_case();tx_target=0;end
    else if(test_name inside {"uc_rs_sc","cr_unique","cr_shared"}) directed_cache_case();
    else if(test_name=="dirty_readonce") dirty_readonce_case();
    else if(test_name=="data_alias") data_alias_case();
    else begin
      scenario=(test_name inside {"smoke","i2c_smoke"})?0:((direction_number==0)?3:4);
      stage="Configuration";configure_agents(scenario);
      set_enable(1,1);set_enable(0,1); // Both run concurrently for the entire traffic phase.
      stage="parallel traffic";traffic_start=$realtime;deadline=$realtime+run_timeout_us*1us;
      while(checks.requests<tx_target) begin
        @(negedge ace_clk);if($realtime>=deadline) fail_test("RUN_TIMEOUT");
      end
      $display("DV_STOP requested_minimum=%0d issued=%0d t=%0t",tx_target,checks.requests,$time);
      set_enable(0,0); // Accepted work may still issue; the model continues until closure.
      $display("DV_STOP_APPLIED issued=%0d t=%0t",checks.requests,$time);
      drain();set_enable(1,0);
    end
    stage="final observation";
    repeat(32) begin @(negedge ace_clk);if(!quiet()) fail_test("Activity after final drain");end
    checks.close(tx_target,(test_name=="i2c_smoke")?"smoke":test_name,direction_number);check_status_results();
    done=1;stage="complete";save_reports(1);
    $display("DV_SUMMARY test=%s mode=%0d burst=%0d target_min=%0d completed=%0d writes=%0d reads=%0d CD=%0d",
      test_name,data_mode,burst_beats,tx_target,checks.requests,checks.writes,checks.reads,checks.ns[CD]);
    if (test_name=="i2c_smoke") $display("I2C_CLCI_SMOKE_PASS");
    $display("ACE_V2_DV_PASS");$finish;
  end
  initial begin : global_guard
    #1ps;
    #(global_timeout_us*1us);
    if(!done) fail_test("GLOBAL_TIMEOUT");
  end
  initial begin : heartbeat
    #2ps;
    if(progress_us>0) forever begin
      #(progress_us*1us);
      if(!done) $display("DV_PROGRESS t=%0.3f us stage=%s ready=%b A/Home=%b/%b requests=%0d completed=%0d",
        $realtime/1us,stage,link_ready(),main_enabled,home_enabled,checks.requests,u_master.o_cnt_tx);
    end
  end
  final begin
    if(!reports_saved && checks!=null) save_reports(0);
  end
endmodule
`default_nettype wire
