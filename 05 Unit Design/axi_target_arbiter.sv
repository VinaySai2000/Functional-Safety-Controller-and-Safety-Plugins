//`include "parameter.sv"
module axi_target_arbiter (input logic aclk,
                           input logic areset_n,
                           input logic sel, // 0=AXI Slave, 1=AXI2APB Bridge

                           input logic [AXI_ID_WIDTH-1:0] m_AWID,
                           input logic [AXI_ADDR_WIDTH-1:0] m_AWADDR,
                           input logic [AXI_LEN_WIDTH-1:0] m_AWLEN,
                           input logic [AXI_SIZE_WIDTH-1:0] m_AWSIZE,
                           input logic [1:0] m_AWBURST,
                           input logic m_AWVALID,
                           output logic m_AWREADY,

                           // Write Data Channel
                           input logic [AXI_DATA_WIDTH-1:0] m_WDATA,
                           input logic [(AXI_DATA_WIDTH/8) -1:0] m_WSTRB,
                           input logic m_WLAST,
                           input logic m_WVALID,
                           output logic m_WREADY,

                           // Write Response Channel
                           output logic [AXI_ID_WIDTH-1:0] m_BID,
                           output logic [1:0] m_BRESP,
                           output logic m_BVALID,
                           input logic m_BREADY,

                           // Read Address Channel
                           input logic [AXI_ID_WIDTH-1:0] m_ARID,
                           input logic [AXI_ADDR_WIDTH-1:0] m_ARADDR,
                           input logic [AXI_LEN_WIDTH-1:0] m_ARLEN,
                           input logic [AXI_SIZE_WIDTH-1:0] m_ARSIZE,
                           input logic [1:0] m_ARBURST,
                           input logic m_ARVALID,
                           output logic m_ARREADY,

                           // Read Data Channel
                           output logic [AXI_ID_WIDTH-1:0] m_RID,
                           output logic [AXI_DATA_WIDTH-1:0] m_RDATA,
                           output logic [1:0] m_RRESP,
                           output logic m_RLAST,
                           output logic m_RVALID,
                           input logic m_RREADY,

                           // AXI Slave Interface

                           output logic [AXI_ID_WIDTH-1:0] s_AWID,
                           output logic [AXI_ADDR_WIDTH-1:0] s_AWADDR,
                           output logic [AXI_LEN_WIDTH-1:0] s_AWLEN,
                           output logic [AXI_SIZE_WIDTH-1:0] s_AWSIZE,
                           output logic [1:0] s_AWBURST,
                           output logic s_AWVALID,
                           input logic s_AWREADY,

                           output logic [AXI_DATA_WIDTH-1:0] s_WDATA,
                           output logic [(AXI_DATA_WIDTH/8)-1:0] s_WSTRB,
                           output logic s_WLAST,
                           output logic s_WVALID,
                           input logic s_WREADY,

                           input logic [AXI_ID_WIDTH-1:0] s_BID,
                           input logic [1:0] s_BRESP,
                           input logic s_BVALID,
                           output logic s_BREADY,

                           output logic [AXI_ID_WIDTH-1:0] s_ARID,
                           output logic [AXI_ADDR_WIDTH-1:0] s_ARADDR,
                           output logic [AXI_LEN_WIDTH-1:0] s_ARLEN,
                           output logic [AXI_SIZE_WIDTH-1:0] s_ARSIZE,
                           output logic [1:0] s_ARBURST,
                           output logic s_ARVALID,
                           input logic s_ARREADY,

                           input logic [AXI_ID_WIDTH-1:0] s_RID,
                           input logic [AXI_DATA_WIDTH-1:0] s_RDATA,
                           input logic [1:0] s_RRESP,
                           input logic s_RLAST,
                           input logic s_RVALID,
                           output logic s_RREADY,

                           //AXI2APB Bridge Interface

                           output logic [AXI_ID_WIDTH-1:0] b_AWID,
                           output logic [AXI_ADDR_WIDTH-1:0] b_AWADDR,
                           output logic [AXI_LEN_WIDTH-1:0] b_AWLEN,
                           output logic [AXI_SIZE_WIDTH-1:0] b_AWSIZE,
                           output logic [1:0] b_AWBURST,
                           output logic b_AWVALID,
                           input logic b_AWREADY,

                           output logic [AXI_DATA_WIDTH-1:0] b_WDATA,
                           output logic [(AXI_DATA_WIDTH/8)-1:0] b_WSTRB,
                           output logic b_WLAST,
                           output logic b_WVALID,
                           input logic b_WREADY,

                           input logic [AXI_ID_WIDTH-1:0] b_BID,
                           input logic [1:0] b_BRESP,
                           input logic b_BVALID,
                           output logic b_BREADY,

                           output logic [AXI_ID_WIDTH-1:0] b_ARID,
                           output logic [AXI_ADDR_WIDTH-1:0] b_ARADDR,
                           output logic [AXI_LEN_WIDTH-1:0] b_ARLEN,
                           output logic [AXI_SIZE_WIDTH-1:0] b_ARSIZE,
                           output logic [1:0] b_ARBURST,
                           output logic b_ARVALID,
                           input logic b_ARREADY,

                           input logic [AXI_ID_WIDTH-1:0] b_RID,
                           input logic [AXI_DATA_WIDTH-1:0] b_RDATA,
                           input logic [1:0] b_RRESP,
                           input logic b_RLAST,
                           input logic b_RVALID,
                           output logic b_RREADY
                          );

  // Channel Multiplexing

  //Write Address
  assign s_AWID = (sel == 1'b0) ? m_AWID : 1'b0;
  assign b_AWID = (sel == 1'b1) ? m_AWID : 1'b0;
    assign s_AWADDR = (sel == 1'b0) ? m_AWADDR :1'b0;
  assign b_AWADDR = (sel == 1'b1) ? m_AWADDR :1'b0;
  assign s_AWLEN = (sel == 1'b0) ? m_AWLEN :1'b0;
  assign b_AWLEN = (sel == 1'b1) ? m_AWLEN :1'b0;
  assign s_AWSIZE = (sel == 1'b0) ? m_AWSIZE :1'b0;
  assign b_AWSIZE = (sel == 1'b1) ? m_AWSIZE :1'b0;
  assign s_AWBURST = (sel == 1'b0) ? m_AWBURST : 1'b0;
  assign b_AWBURST = (sel == 1'b1) ? m_AWBURST : 1'b0;
  assign s_AWVALID = (sel == 1'b0) ? m_AWVALID : 1'b0;
  assign b_AWVALID = (sel == 1'b1) ? m_AWVALID : 1'b0;
  assign m_AWREADY = (sel == 1'b0) ? s_AWREADY : b_AWREADY;

  //Write Data
  assign s_WDATA = (sel == 1'b0) ? m_WDATA : 1'b0;
  assign b_WDATA = (sel == 1'b1) ? m_WDATA : 1'b0;
  assign s_WSTRB = (sel == 1'b0) ? m_WSTRB : 1'b0;
  assign b_WSTRB = (sel == 1'b1) ? m_WSTRB : 1'b0;
  assign s_WLAST = (sel == 1'b0) ? m_WLAST : 1'b0;
  assign b_WLAST = (sel == 1'b1) ? m_WLAST : 1'b0;
  assign s_WVALID = (sel == 1'b0) ? m_WVALID : 1'b0;
  assign b_WVALID = (sel == 1'b1) ? m_WVALID : 1'b0;
  assign m_WREADY = (sel == 1'b0) ? s_WREADY : b_WREADY;


  //Write Response
  assign m_BID = (sel == 1'b0) ? s_BID : b_BID;
  assign m_BRESP = (sel == 1'b0) ? s_BRESP : b_BRESP;
  assign m_BVALID = (sel == 1'b0) ? s_BVALID : b_BVALID;
  assign s_BREADY = (sel == 1'b0) ? m_BREADY : 1'b0;
  assign b_BREADY = (sel == 1'b1) ? m_BREADY : 1'b0;

  //Read Address
  assign s_ARID = (sel == 1'b0) ? m_ARID : 1'b0;
  assign b_ARID = (sel == 1'b1) ? m_ARID : 1'b0;
  assign s_ARADDR = (sel == 1'b0) ? m_ARADDR : 1'b0;
  assign b_ARADDR = (sel == 1'b1) ? m_ARADDR : 1'b0;
  assign s_ARLEN = (sel == 1'b0) ? m_ARLEN : 1'b0;
  assign b_ARLEN = (sel == 1'b1) ? m_ARLEN : 1'b0;
  assign s_ARSIZE = (sel == 1'b0) ? m_ARSIZE : 1'b0;
  assign b_ARSIZE = (sel == 1'b1) ? m_ARSIZE : 1'b0;
  assign s_ARBURST = (sel == 1'b0) ? m_ARBURST :1'b0;
  assign b_ARBURST = (sel == 1'b1) ? m_ARBURST :1'b0;
  assign s_ARVALID = (sel == 1'b0) ? m_ARVALID : 1'b0;
  assign b_ARVALID = (sel == 1'b1) ? m_ARVALID : 1'b0;
  assign m_ARREADY = (sel == 1'b0) ? s_ARREADY : b_ARREADY;

  //Read Data
  assign m_RID = (sel == 1'b0) ? s_RID : b_RID;
  assign m_RDATA = (sel == 1'b0) ? s_RDATA : b_RDATA;
  assign m_RRESP = (sel == 1'b0) ? s_RRESP : b_RRESP;
  assign m_RLAST = (sel == 1'b0) ? s_RLAST : b_RLAST;
  assign m_RVALID = (sel == 1'b0) ? s_RVALID : b_RVALID;
  assign s_RREADY = (sel == 1'b0) ? m_RREADY : 1'b0;
  assign b_RREADY = (sel == 1'b1) ? m_RREADY : 1'b0;

endmodule

