`include "parameters.sv"
`include "SC_APB_T.sv"
`include "selector.sv"

`include "SMU_CSR.sv"
`include "SMU_FSM1.sv"
`include "d-mux.sv"
`include "mux.sv"
`include "sm_fsm1.sv"

`include "interrupt_generator.sv"

`include "master_top.sv"
`include "axi_to_apb_bridge.sv"

`include "axi_target_arbiter.sv"

`include "routing_sram.sv"
`include "routing_SMU_Routing_FSM.sv"
`include "routing_AGU.sv"

module SMU_top(clk,
               rstn,

               arbiter_selx,

               P_selx_slave,
               P_enable_slave,
               P_write_slave,
               P_addr_slave,
               P_wdata_slave,
               P_rdata_slave,
               P_ready_slave,
               P_slverr_slave,

               PADDR_master,
               PSELx_master,
               PENABLE_master,
               PWRITE_master,

               PWDATA_master,
               PRDATA_master,
               PSTRB_master,
               PREADY_master,
               PSLVERR_master,

               AWID,
               AWADDR,
               AWLEN,
               AWSIZE,
               AWBURST,
               AWVALID,
               AWREADY,

               WDATA,
               WSTRB,
               WLAST,
               WVALID,
               WREADY,
               WID, // optional for multi-ID systems

               BID,
               BRESP,
               BVALID,
               BREADY,

               ARID,
               ARADDR,
               ARLEN,
               ARSIZE,
               ARBURST,
               ARVALID,
               ARREADY,

               RID,
               RDATA,
               RRESP,
               RLAST,
               RVALID,
               RREADY,

               interrupt_out
              );

  input wire clk ;
  input wire rstn ;
  input wire arbiter_selx ;

  //.APB slave inteface

  input wire P_selx_slave ;
  input wire P_enable_slave ;
  input wire P_write_slave ;
  input wire [APB_ADDR_WIDTH-1:0] P_addr_slave ;
  input wire [APB_DATA_WIDTH-1:0] P_wdata_slave ;
  output reg [APB_DATA_WIDTH-1:0] P_rdata_slave ;
  output reg P_ready_slave ;
  output reg P_slverr_slave ;

  //.... axi master interface.

  output logic [AXI_ID_WIDTH-1:0] AWID;
  output logic [AXI_ADDR_WIDTH-1:0] AWADDR;
  output logic [AXI_LEN_WIDTH-1:0] AWLEN;
  output logic [AXI_SIZE_WIDTH-1:0] AWSIZE;
  output logic [1:0] AWBURST;
  output logic AWVALID;
  input logic AWREADY;

  output logic [AXI_DATA_WIDTH-1:0] WDATA;
  output logic [(AXI_DATA_WIDTH/8) -1:0] WSTRB;
  output logic WLAST;
  output logic WVALID;
  input logic WREADY;
  output logic [AXI_ID_WIDTH-1:0] WID; // optional for multi-ID systems

  input logic [AXI_ID_WIDTH-1:0] BID;
  input logic [1:0] BRESP;
  input logic BVALID;
  output logic BREADY;

  output logic [AXI_ID_WIDTH-1:0] ARID;
  output logic [AXI_ADDR_WIDTH-1:0] ARADDR;
  output logic [AXI_LEN_WIDTH-1:0] ARLEN;
  output logic [AXI_SIZE_WIDTH-1:0] ARSIZE;
  output logic [1:0] ARBURST;
  output logic ARVALID;
  input logic ARREADY;

  input logic [AXI_ID_WIDTH-1:0] RID;
  input logic [AXI_DATA_WIDTH-1:0] RDATA;
  input logic [1:0] RRESP;
  input logic RLAST;
  input logic RVALID;
  output logic RREADY;

  output [4:0] interrupt_out;

  //.APB master inteface

  output [PADDR_WIDTH-1:0] PADDR_master;
  output [no_of_apb_slave-1:0] PSELx_master;
  output PENABLE_master;
  output PWRITE_master;
  output [PDATA_WIDTH-1:0] PWDATA_master;
  //input [PDATA_WIDTH-1:0] PRDATA1_master;
  //input [PDATA_WIDTH-1:0] PRDATA2_master;
  input [PDATA_WIDTH-1:0] PRDATA_master;
  output [APB_STROBE_WIDTH-1:0] PSTRB_master;
  input PREADY_master;
  input PSLVERR_master;
  //output [PROT_WIDTH-1:0] PPROT_master;

  //.interrupts


  //.apbto csr

  wire [APB_ADDR_WIDTH-1:0] apb2sc_address;
  wire [APB_DATA_WIDTH-1:0] apb2sc_data;
  wire [APB_DATA_WIDTH-1:0] sc2apb_er_data;

  //.. csr to FSM1.
  wire [DATA_OUT_WIDTH-1:0] csr_data_out;
  wire csr_data_out_valid;
  wire [DATA_IN_WIDTH-1:0] csr_data_in;
  wire csr_data_in_valid;
  wire [ADDRESS_WIDTH-1:0] csr_address_in;
  wire csr_address_valid;
  wire fsm2csr_wr_en;
  wire start_wl;
  wire single_sm_sr_ack;

  wire [$clog2(NO_SMU_SMs) -1:0] sm_sel_line;
  wire fsm2sm_req;
  wire sm2fsm_ack;
  wire [DATA_OUT_WIDTH-1:0] fsm2sm_data[0:NO_REG-1];
  wire fsm2sm_data_vld;
  wire config_ack;
  wire smu_config_done , smu_er_report_done;

  //. DMUX TO SM.
  wire mux2sm_req[0:NO_SMU_SMs-1];
  wire sm2mux_ack[0:NO_SMU_SMs-1];
  wire [DATA_IN_WIDTH-1:0] mux2sm_data [0:NO_SMU_SMs-1] [0:NO_REG-1];
  // wire [DATA_IN_WIDTH-1:0] mux2sm_data[0:NO_REG-1][0:NO_SMU_SMs-1];
  wire mux2sm_data_vld[0:NO_SMU_SMs-1];
  wire sm2mux_config_ack[0:NO_SMU_SMs-1];

  //.SM TO MUX ..
  wire sm2mux_req[0:NO_SMU_SMs-1]; // csr_fsm is requesting to SM via MUX // output from csrfsm
  wire mux2sm_ack[0:NO_SMU_SMs-1];
  // wire [DATA_IN_WIDTH-1:0] sm2mux_data[0:NO_REG-1] [0:NO_SMU_SMs-1];
  wire [DATA_IN_WIDTH-1:0] sm2mux_data[0:NO_SMU_SMs-1] [0:NO_REG-1];
  wire sm2mux_data_vld[0:NO_SMU_SMs-1];
  wire mux2sm_report_ack[0:NO_SMU_SMs-1];

  wire apb2sc_wr_en;

  // .FSM1 to DMUX.

  //.MUX TO FSM1.

  wire sm2csr_req;
  wire fsm2sm_ack;
  wire [DATA_IN_WIDTH-1:0] sm2fsm_data[0:NO_REG-1];
  wire sm2fsm_data_vld; // csr to fsm so that fsm will go to fetch other SMs ER data
  wire report_ack;

  wire [DATA_WIDTH-1:0] sm_config_data[0:C_USED_REG-1];
  wire config_done;

  wire [DATA_WIDTH-1:0] er_data_out[0:R_USED_REG-1];
  wire err_valid;

  wire [$clog2(NO_SMU_SMs) -1:0] er_sel_line;

  wire route2sram_wr_en;
  wire [PADDR_WIDTH-1:0] route2sram_addr;
  wire [SRAM_WIDTH-1:0 ] route2sram_data_out;
  wire [SRAM_WIDTH-1:0 ] sram2route_data;

  wire AGU_axi_wr_addr_inc, AGU_axi_rd_addr_inc;
  wire [SMU_ADDR_WIDTH-1:0] AGU_axi_wr_addr, AGU_axi_rd_addr, AGU_axi_rd_base_addr;

  wire [PDATA_WIDTH-1:0] cu2apb_data_out[0:1];
  wire apb2cu_en[0:1];
  wire [PADDR_WIDTH-1:0]apb2cu_addr[0:1];
  wire [PDATA_WIDTH-1:0] apb2cu_data_in[0:1];

  wire [SMU_ADDR_WIDTH-1:0]route2axi_wr_addr;
  wire route2axi_wr_addr_valid;
  wire [SMU_DATA_WIDTH-1:0] route2axi_wr_data;
  wire route2axi_wr_data_valid;
  wire [SMU_ADDR_WIDTH-1:0] route2axi_rd_addr;
  wire route2axi_rd_addr_valid;
  wire [2:0] CE_interrupt;


  wire [SMU_ADDR_WIDTH-1:0] route2DMA_addr ;
  wire [SMU_DATA_WIDTH-1:0] route2DMA_data ;
  wire route2DMA_we ;

  wire [AXI_ID_WIDTH-1:0] route2axi_awid ;
  wire [AXI_LEN_WIDTH-1:0] route2axi_awlen ;
  wire [AXI_SIZE_WIDTH-1:0] route2axi_awsize ;
  wire [1:0] route2axi_awburst ;

  wire [AXI_ID_WIDTH-1:0] route2axi_arid ;
  wire [AXI_LEN_WIDTH-1:0] route2axi_arlen ;
  wire [AXI_SIZE_WIDTH-1:0] route2axi_arsize ;
  wire [1:0] route2axi_arburst ;

  logic [AXI_ID_WIDTH-1:0] AWID_out ;
  logic [AXI_ADDR_WIDTH-1:0] AWADDR_out ;
  logic [AXI_LEN_WIDTH-1:0] AWLEN_out ;
  logic [AXI_SIZE_WIDTH-1:0] AWSIZE_out ;
  logic [1:0] AWBURST_out ;
  logic AWVALID_out ;

  logic AWREADY_in ;

  logic [AXI_DATA_WIDTH-1:0] WDATA_out ;
  logic [(AXI_DATA_WIDTH/8) -1:0] WSTRB_out ;
  logic WLAST_out ;
  logic WVALID_out ;

  logic WREADY_in ;
  logic [AXI_ID_WIDTH-1:0] WID_out ; // optional for multi-ID systems

  logic [AXI_ID_WIDTH-1:0] BID_in ;
  logic [1:0] BRESP_in ;
  logic BVALID_in ;

  logic BREADY_out ;

  //.axi master to arbitor


  logic [AXI_ID_WIDTH-1:0] ARID_out ;
  logic [AXI_ADDR_WIDTH-1:0] ARADDR_out ;
  logic [AXI_LEN_WIDTH-1:0] ARLEN_out ;
  logic [AXI_SIZE_WIDTH-1:0] ARSIZE_out ;
  logic [1:0] ARBURST_out ;
  logic ARVALID_out ;

  logic ARREADY_in ;

  logic [AXI_ID_WIDTH-1:0] RID_in ;
  logic [AXI_DATA_WIDTH-1:0] RDATA_in ;
  logic [1:0] RRESP_in ;
  logic RLAST_in ;
  logic RVALID_in ;

  logic RREADY_out ;

  //..... axi master to arbitor

  //.arbiter to AXI2APB.

  logic [AXI_ID_WIDTH-1:0] b_AWID ;
  logic [AXI_ADDR_WIDTH-1:0] b_AWADDR ;
  logic [AXI_LEN_WIDTH-1:0] b_AWLEN ;
  logic [AXI_SIZE_WIDTH-1:0] b_AWSIZE ;
  logic [1:0] b_AWBURST ;
  logic b_AWVALID ;

  logic b_AWREADY ;

  logic [AXI_DATA_WIDTH-1:0] b_WDATA ;
  logic [(AXI_DATA_WIDTH/8) -1:0] b_WSTRB ;
  logic b_WLAST ;
  logic b_WVALID ;


  logic b_WREADY ;
  logic [AXI_ID_WIDTH-1:0] b_WID ; // optional for multi-ID systems

  logic [AXI_ID_WIDTH-1:0] b_BID ;
  logic [1:0] b_BRESP ;
  logic b_BVALID ;

  logic b_BREADY ;

  logic [AXI_ID_WIDTH-1:0] b_ARID ;
  logic [AXI_ADDR_WIDTH-1:0] b_ARADDR ;
  logic [AXI_LEN_WIDTH-1:0] b_ARLEN ;
  logic [AXI_SIZE_WIDTH-1:0] b_ARSIZE ;
  logic [1:0] b_ARBURST ;
  logic b_ARVALID ;

  logic b_ARREADY ;

  logic [AXI_ID_WIDTH-1:0] b_RID ;
  logic [AXI_DATA_WIDTH-1:0] b_RDATA ;
  logic [1:0] b_RRESP ;
  logic b_RLAST ;
  logic b_RVALID ;

  logic b_RREADY ;

  //.arbiter to AXI2APB.

  interrupt_generator INT_GEN( .P_clk(clk),
                              .P_rstn(rstn),

                              .smu_config_done(smu_config_done),
                              .smu_er_report_done(smu_er_report_done),
                              .SMs_config_done(CE_interrupt[0]),
                              .SMs_report_with_error(CE_interrupt[1]),
                              .SMs_er_report(CE_interrupt[2]),

                              .interrupt_out(interrupt_out)
                             );

  //apb to smu
  SC_APB sc_apb_target(.P_clk(clk) ,
                       .P_rstn(rstn),
                       .P_selx_sc(P_selx_slave),
                       .P_enable_sc(P_enable_slave),
                       .P_write_sc(P_write_slave),
                       .P_addr_sc(P_addr_slave),
                       .P_wdata_sc(P_wdata_slave),
                       .P_rdata_sc(P_rdata_slave),
                       .P_ready_sc(P_ready_slave),
                       .P_slverr_sc(P_slverr_slave) ,
                       .apb2sc_wr_en(apb2sc_wr_en),
                       .apb2sc_address(apb2sc_address),
                       .apb2sc_data(apb2sc_data),
                       .sc2apb_er_data(sc2apb_er_data)
                      );

  //selector

  initial_sel_mux apb_route(.apb2sc_wr_en(apb2sc_wr_en),
                            .apb2sc_address(apb2sc_address),
                            .apb2sc_data(apb2sc_data),
                            .sc2apb_er_data(sc2apb_er_data),
                            .apb2cu_en(apb2cu_en),
                            .apb2cu_addr(apb2cu_addr),
                            .apb2cu_data_in(apb2cu_data_in),
                            .cu2apb_data_out(cu2apb_data_out)
                           );

  //.axi master.
  axi_master axi_master(.aclk(clk),
                        .areset_n(rstn),

                        .AWID(AWID_out),
                        . AWADDR (AWADDR_out),
                        . AWLEN (AWLEN_out),
                        .AWSIZE(AWSIZE_out),
                        .AWBURST (AWBURST_out),
                        .AWVALID(AWVALID_out),
                        .AWREADY (AWREADY_in),

                        .WDATA(WDATA_out),
                        .WSTRB (WSTRB_out),
                        .WLAST(WLAST_out),
                        .WVALID(WVALID_out),
                        .WREADY(WREADY_in),
                        .WID(WID_out),

                        .BID(BID_in),
                        .BRESP(BRESP_in),
                        .BVALID(BVALID_in),
                        .BREADY (BREADY_out),

                        .ARID(ARID_out),
                        . ARADDR(ARADDR_out),
                        .ARLEN(ARLEN_out),
                        .ARSIZE(ARSIZE_out),
                        . ARBURST (ARBURST_out),
                        .ARVALID(ARVALID_out),
                        .ARREADY (ARREADY_in),

                        .RID(RID_in),
                        .RDATA(RDATA_in),
                        .RRESP(RRESP_in),
                        .RLAST(RLAST_in),
                        .RVALID(RVALID_in),
                        .RREADY (RREADY_out),

                        .TB_AWID(route2axi_awid),
                        .TB_AWADDR(route2axi_wr_addr),
                        .TB_AWLEN(route2axi_awlen),
                        .TB_AWSIZE(route2axi_awsize),
                        .TB_AWBURST(route2axi_awburst),
                        .TB_AWVALID(route2axi_wr_addr_valid),
                        . TB_WDATA(route2axi_wr_data),
                        .TB_WRITE_REQ(),

                        .TB_ARID(route2axi_arid),
                        .TB_ARADDR(route2axi_rd_addr),
                        .TB_ARLEN(route2axi_arlen),
                        .TB_ARSIZE(route2axi_arsize),
                        .TB_ARBURST(route2axi_arburst),
                        .TB_ARVALID(route2axi_rd_addr_valid),
                        .TB_READ_REQ()
                       );


  //.arbitor
  axi_target_arbiter axi_arbitor(.aclk(clk),
                                 .areset_n(rstn),
                                 .sel(arbiter_selx),// 0=AXI Slave, 1=AXI2APB Bridge

                                 .m_AWID(AWID_out),
                                 .m_AWADDR(AWADDR_out),
                                 .m_AWLEN(AWLEN_out),
                                 .m_AWSIZE(AWSIZE_out),
                                 .m_AWBURST (AWBURST_out),
                                 .m_AWVALID(AWVALID_out),
                                 .m_AWREADY(AWREADY_in),
                                 .m_WDATA(WDATA_out),
                                 .m_WSTRB(WSTRB_out),
                                 .m_WLAST (WLAST_out),
                                 .m_WVALID(WVALID_out),
                                 .m_WREADY(WREADY_in),
                                 //.m_WID(WID_out),

                                 .m_BID(BID_in),
                                 .m_BRESP(BRESP_in),
                                 .m_BVALID(BVALID_in),
                                 .m_BREADY(BREADY_out),

                                 .m_ARID(ARID_out),
                                 .m_ARADDR(ARADDR_out),
                                 .m_ARLEN(ARLEN_out),
                                 .m_ARSIZE(ARSIZE_out),
                                 .m_ARBURST (ARBURST_out),
                                 .m_ARVALID(ARVALID_out),
                                 .m_ARREADY(ARREADY_in),
                                 .m_RID(RID_in),
                                 .m_RDATA(RDATA_in),
                                 .m_RRESP(RRESP_in),
                                 .m_RLAST(RLAST_in),
                                 .m_RVALID(RVALID_in),
                                 .m_RREADY(RREADY_out),

                                 .s_AWID(AWID),
                                 .s_AWADDR (AWADDR) ,
                                 .s_AWLEN (AWLEN),
                                 .s_AWSIZE(AWSIZE),
                                 .s_AWBURST (AWBURST),
                                 .s_AWVALID(AWVALID),
                                 .s_AWREADY (AWREADY),

                                 .s_WDATA (WDATA),
                                 .s_WSTRB (WSTRB),
                                 .s_WLAST(WLAST),
                                 .s_WVALID(WVALID),
                                 .s_WREADY (WREADY),

                                 .s_BID(BID),
                                 .s_BRESP(BRESP),
                                 .s_BVALID(BVALID),
                                 .s_BREADY (BREADY),

                                 .s_ARID(ARID),
                                 .s_ARADDR (ARADDR),
                                 .s_ARLEN (ARLEN),
                                 .s_ARSIZE(ARSIZE),
                                 .s_ARBURST (ARBURST),
                                 .s_ARVALID(ARVALID),
                                 .s_ARREADY (ARREADY),
                                 .s_RID(RID),
                                 .s_RDATA(RDATA),
                                 .s_RRESP(RRESP),
                                 .s_RLAST (RLAST),
                                 .s_RVALID(RVALID),
                                 .s_RREADY (RREADY),

                                 .b_AWID(b_AWID),
                                 .b_AWADDR (b_AWADDR) ,
                                 .b_AWLEN(b_AWLEN),
                                 .b_AWSIZE(b_AWSIZE),
                                 .b_AWBURST (b_AWBURST),
                                 .b_AWVALID(b_AWVALID),
                                 .b_AWREADY(b_AWREADY),

                                 .b_WDATA(b_WDATA),
                                 .b_WSTRB(b_WSTRB),
                                 .b_WLAST(b_WLAST),
                                 .b_WVALID(b_WVALID),
                                 .b_WREADY (b_WREADY),

                                 .b_BID(b_BID),
                                 .b_BRESP(b_BRESP),
                                 .b_BVALID(b_BVALID),
                                 .b_BREADY(b_BREADY),

                                 .b_ARID(b_ARID),
                                 .b_ARADDR(b_ARADDR),
                                 .b_ARLEN(b_ARLEN),
                                 .b_ARSIZE(b_ARSIZE),
                                 .b_ARBURST(b_ARBURST),
                                 .b_ARVALID(b_ARVALID),
                                 .b_ARREADY(b_ARREADY),

                                 .b_RID(b_RID),
                                 .b_RDATA(b_RDATA),
                                 .b_RRESP(b_RRESP),
                                 .b_RLAST(b_RLAST),
                                 .b_RVALID(b_RVALID),
                                 .b_RREADY(b_RREADY)

                                );

  //.arbitor

  //.axi to apb

  axi_to_apb_bridge AXI_Bridge( .ACLK(clk),
                               .ARESETn(rstn) ,

                               .AWID(b_AWID),
                               . AWADDR (b_AWADDR) ,
                               . AWLEN (b_AWLEN),
                               .AWSIZE(b_AWSIZE),
                               . AWBURST (b_AWBURST) ,
                               .AWVALID(b_AWVALID),
                               .AWREADY (b_AWREADY) ,

                               .WDATA(b_WDATA),
                               .WSTRB(b_WSTRB),
                               .WLAST (b_WLAST),
                               .WVALID(b_WVALID),
                               .WREADY (b_WREADY),

                               .BID(b_BID),
                               . BRESP(b_BRESP) ,
                               .BVALID(b_BVALID),
                               .BREADY (b_BREADY),

                               .ARID(b_ARID),
                               .ARADDR(b_ARADDR) ,
                               .ARLEN(b_ARLEN),
                               .ARSIZE(b_ARSIZE),
                               .ARBURST (b_ARBURST) ,
                               .ARVALID(b_ARVALID),
                               .ARREADY (b_ARREADY) ,

                               .RID(b_RID),
                               .RDATA(b_RDATA) ,
                               . RRESP(b_RRESP),
                               .RLAST(b_RLAST),
                               .RVALID(b_RVALID),
                               .RREADY (b_RREADY) ,
                               // .AWPROT(),
                               // .ARPROT (),

                               .PADDR(PADDR_master),
                               .PSELx(PSELx_master),
                               . PENABLE (PENABLE_master),
                               .PWRITE(PWRITE_master),
                               .PWDATA (PWDATA_master),
                               .PRDATA1(PRDATA_master),
                               .PRDATA2(),
                               .PSTRB (PSTRB_master),
                               . PREADY (PREADY_master),
                               .PSLVERR(PSLVERR_master)
                               // .PPROT()
                              );

  //routing.

  SMU_Routing_FSM #(SRAM_WIDTH, PADDR_WIDTH) rout_fsm(.clk(clk),
                                                      .rst_n(rstn),
                                                      .start(smu_config_done),
                                                      .wr_en(apb2cu_en[0]),
                                                      .apb2route_addr(apb2cu_addr[0]),
                                                      .apb2route_data_in(apb2cu_data_in[0]),
                                                      .route2sram_wr_en(route2sram_wr_en),
                                                      .route2sram_addr(route2sram_addr),
                                                      .route2sram_data_out(route2sram_data_out),
                                                      .sram2route_data_in(sram2route_data),
                                                      .route2apb_data_out(cu2apb_data_out[0]),

                                                      .AGU_axi_wr_addr_inc(AGU_axi_wr_addr_inc),
                                                      .AGU_axi_wr_addr(AGU_axi_wr_addr),
                                                      .route2axi_wr_addr(route2axi_wr_addr),
                                                      .route2axi_wr_addr_valid(route2axi_wr_addr_valid),
                                                      .route2axi_awid(route2axi_awid),
                                                      .route2axi_awlen(route2axi_awlen),
                                                      .route2axi_awsize(route2axi_awsize),
                                                      .route2axi_awburst(route2axi_awburst),

                                                      .route2axi_wr_data(route2axi_wr_data),

                                                      .route2axi_wr_data_valid(route2axi_wr_data_valid),
                                                      .aw_ready (AWREADY_in),
                                                      .w_ready (WREADY_in),

                                                      .axi_resp_valid(BVALID_in),
                                                      .route2axi_arid(route2axi_arid),
                                                      .route2axi_arlen(route2axi_arlen),
                                                      .route2axi_arsize(route2axi_arsize),
                                                      .route2axi_arburst(route2axi_arburst),
                                                      .AGU_axi_rd_addr_inc(AGU_axi_rd_addr_inc),
                                                      .AGU_axi_rd_base_addr(AGU_axi_rd_base_addr),
                                                      .AGU_axi_rd_addr(AGU_axi_rd_addr),
                                                      .route2axi_rd_addr(route2axi_rd_addr),
                                                      .route2axi_rd_addr_valid(route2axi_rd_addr_valid),
                                                      .axi2route_rd_data(RDATA_in),
                                                      .axi2route_rd_data_valid(RVALID_in),
                                                      .r_ready (RREADY_out),
                                                      .r_last(RLAST_in),
                                                      .CE_interrupt(CE_interrupt),

                                                      .route2DMA_addr(route2DMA_addr),
                                                      .route2DMA_data(route2DMA_data),
                                                      .route2DMA_we(route2DMA_we)
                                                     );

  //AGU

  AGU #(SMU_ADDR_WIDTH, 8)address_gen(.clk(clk),
                                      .rst_n(rstn),
                                      //.base_addr (),
                                      .axi_wr_addr_inc(AGU_axi_wr_addr_inc),
                                      .axi_rd_addr_inc(AGU_axi_rd_addr_inc),
                                      .axi_rd_base_addr(AGU_axi_rd_base_addr),
                                      .axi_wr_addr(AGU_axi_wr_addr),
                                      .axi_rd_addr (AGU_axi_rd_addr)
                                     );

  //sp sram

  sp_sram #(SRAM_WIDTH, SRAM_DEPTH) sram (.clk(clk),
                                          .rst_n(rstn),
                                          .we(route2sram_wr_en),
                                          .addr(route2sram_addr),
                                          .di(route2sram_data_out),
                                          .dout (sram2route_data)
                                         );

  //SMU CSR.

  SMU_CSR smu_csr (.P_clk(clk),
                   .P_rstn(rstn),
                   .apb2csr_wr_en(apb2cu_en[1]),
                   .apb2csr_address(apb2cu_addr[1]),
                   .apb2csr_data(apb2cu_data_in[1]),
                   .csr2apb_er_data(cu2apb_data_out[1]),
                   .fsm2csr_wr_en(fsm2csr_wr_en),
                   .csr_address_valid(csr_address_valid),
                   .csr_address_in(csr_address_in) ,
                   .csr_data_out(csr_data_out),
                   .csr_data_out_valid(csr_data_out_valid),
                   .csr_data_in(csr_data_in),
                   .csr_data_in_valid(csr_data_in_valid),
                   .start_wl(start_wl),
                   .single_sm_sr_ack(single_sm_sr_ack),
                   .route2DMA_addr(route2DMA_addr),
                   .route2DMA_data(route2DMA_data),
                   .route2DMA_we(route2DMA_we)
                  );

  //.. SMU CSR control fsm
  smu_fsm0 smu_fsm0_inst(.P_clk(clk),
                         .P_rstn(rstn),

                         .start_wl(start_wl),
                         .fsm2csr_wr_en(fsm2csr_wr_en),
                         .fsm2csr_address(csr_address_in),
                         .fsm2csr_address_vld(csr_address_valid),
                         .csr2fsm_data(csr_data_out),
                         .csr2fsm_data_valid(csr_data_out_valid),

                         .sm_sel_line(sm_sel_line),
                         .fsm2sm_req(fsm2sm_req),
                         .sm2fsm_ack(sm2fsm_ack),
                         .fsm2sm_data(fsm2sm_data),
                         .fsm2sm_data_vld(fsm2sm_data_vld),
                         .config_ack(config_ack),
                         .smu_config_done(smu_config_done), ///interrupt1

                         .sm2csr_req(sm2csr_req),
                         .fsm2sm_ack(fsm2sm_ack),
                         .sm2fsm_data(sm2fsm_data),
                         .sm2fsm_data_vld(sm2fsm_data_vld),
                         .single_sm_sr_ack(single_sm_sr_ack),
                         .report_ack(report_ack),

                         .fsm2csr_data(csr_data_in),
                         .fsm2csr_data_valid(csr_data_in_valid),
                         .smu_er_report_done(smu_er_report_done) ///interrupt2
                        );

  //. CSR DEMUX

  smu_sm_dmux dmux_inst(.sm_sel_line(sm_sel_line),//sel line to select the SM

                        .fsm2mux_req(fsm2sm_req) , //csr_fsm is requesting to SM via MUX//output from csrfsm
                        .mux2fsm_ack(sm2fsm_ack),
                        .fsm2mux_data(fsm2sm_data),
                        .fsm2mux_data_vld(fsm2sm_data_vld),
                        .mux2fsm_config_ack(config_ack),

                        .mux2sm_req(mux2sm_req),
                        .sm2mux_ack(sm2mux_ack),
                        .mux2sm_data(mux2sm_data),
                        .mux2sm_data_vld(mux2sm_data_vld),
                        .sm2mux_config_ack(sm2mux_config_ack)

                       );

  //CSR MUX

  smu_sm_mux mux_inst(.er_sel_line(er_sel_line),//sel line to select the SM

                      .sm2mux_req(sm2mux_req) , //csr_fsm is requesting to SM via MUX//output from csrfsm
                      .mux2sm_ack(mux2sm_ack),
                      .sm2mux_data(sm2mux_data),
                      .sm2mux_data_vld(sm2mux_data_vld),
                      .sm2mux_report_ack(mux2sm_report_ack),

                      .mux2fsm_req(sm2csr_req),
                      .fsm2mux_ack(fsm2sm_ack),
                      .mux2fsm_data(sm2fsm_data),
                      .mux2fsm_data_vld(sm2fsm_data_vld),
                      .mux2fsm_report_ack(report_ack)
                     );

  //internal SM's.

  genvar i;
  generate
    for(i=0;i<NO_SMU_SMs; i++)
      begin
        fm_fsm1 sm1_inst1(.clk(clk),
                          .rst_n(rstn),
                          .cu2sm_req(mux2sm_req[i]),
                          .sm2cu_ack(sm2mux_ack[i]),
                          .cu2sm_data(mux2sm_data[i]),
                          .cu2sm_data_vld(mux2sm_data_vld[i]),
                          .config_ack(sm2mux_config_ack[i]),
                          .sm2cu_req(sm2mux_req[i]),
                          .cu2sm_ack(mux2sm_ack[i]),
                          .sm2cu_data(sm2mux_data[i]),
                          .sm2cu_data_vld(sm2mux_data_vld[i]),
                          .report_ack(mux2sm_report_ack[i]),
                          .sm_config_data(sm_config_data),
                          .config_done(config_done),
                          .er_data_out(er_data_out),
                          .err_valid(err_valid),
                          .er_sel_line(er_sel_line)
                         );
      end
  endgenerate

endmodule


