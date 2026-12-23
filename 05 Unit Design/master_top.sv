`include "axi_master_wr.sv"
`include "axi_master_rd.sv"

module axi_master (input logic aclk,
                   input logic areset_n,

                   // -> Slave (CONNECT THESE TO YOUR SLAVE PORTS)
                   // Write address channel (master -> slave)
                   output logic [AXI_ID_WIDTH-1:0] AWID,
                   output logic [AXI_ADDR_WIDTH-1:0] AWADDR,
                   output logic [AXI_LEN_WIDTH-1:0] AWLEN,
                   output logic [AXI_SIZE_WIDTH-1:0] AWSIZE,
                   output logic [1:0] AWBURST,
                   output logic AWVALID,
                   input logic AWREADY,

                   // Write data channel (master -> slave)
                   output logic [AXI_DATA_WIDTH-1:0] WDATA,
                   output logic [(AXI_DATA_WIDTH/8)-1:0] WSTRB,
                   output logic WLAST,
                   output logic WVALID,
                   input logic WREADY,
                   output logic [AXI_ID_WIDTH-1:0] WID, // optional for multi-ID systems

                   // Write response channel (slave -> master)
                   input logic [AXI_ID_WIDTH-1:0] BID,
                   input logic [1:0] BRESP,
                   input logic BVALID,
                   output logic BREADY,

                   // Read address channel (master -> slave)
                   output logic [AXI_ID_WIDTH-1:0] ARID,
                   output logic [AXI_ADDR_WIDTH-1:0] ARADDR,
                   output logic [AXI_LEN_WIDTH-1:0] ARLEN,
                   output logic [AXI_SIZE_WIDTH-1:0] ARSIZE,
                   output logic [1:0] ARBURST,
                   output logic ARVALID,
                   input logic ARREADY,

                   // Read data channel (slave -> master)
                   input logic [AXI_ID_WIDTH-1:0] RID,
                   input logic [AXI_DATA_WIDTH-1:0] RDATA,
                   input logic [1:0] RRESP,
                   input logic RLAST,
                   input logic RVALID,
                   output logic RREADY,

                   //TB-driving inputs (what your original master had)
                   // For writes: TB provides AWADDR, AWLEN, WDATA (reused for each beat here),
                   // AWSIZE, AWBURST, AWID.
                   input logic [AXI_ID_WIDTH-1:0] TB_AWID,
                   input logic [AXI_ADDR_WIDTH-1:0] TB_AWADDR,
                   input logic [AXI_LEN_WIDTH-1:0] TB_AWLEN,
                   input logic [AXI_SIZE_WIDTH-1:0] TB_AWSIZE,
                   input logic [1:0] TB_AWBURST,
                   input logic TB_AWVALID,
                   input logic [AXI_DATA_WIDTH-1:0] TB_WDATA, // simple test: same WDATA repeated per beat
                   input logic TB_WRITE_REQ, // pulse or stay high to request write sequence

                   // For reads: TB provides ARADDR, ARLEN, ARSIZE, ARBURST, ARID.
                   input logic [AXI_ID_WIDTH-1:0] TB_ARID,
                   input logic [AXI_ADDR_WIDTH-1:0] TB_ARADDR,
                   input logic [AXI_LEN_WIDTH-1:0] TB_ARLEN,
                   input logic [AXI_SIZE_WIDTH-1:0] TB_ARSIZE,
                   input logic [1:0] TB_ARBURST,
                   input logic TB_ARVALID,
                   input logic TB_READ_REQ // pulse or hold to request read
                  );

  // Instantiate write and read submodules
  axi_master_wr u_wr (.aclk(aclk),
                      .areset_n(areset_n),

                      // Slave ports
                      .AWID_out (AWID),
                      .AWADDR_out (AWADDR) ,
                      . AWLEN_out (AWLEN),
                      .AWSIZE_out (AWSIZE),
                      .AWBURST_out (AWBURST),
                      .AWVALID_out (AWVALID),
                      .AWREADY_in (AWREADY),

                      .WDATA_out (WDATA),
                      .WSTRB_out (WSTRB),
                      .WLAST_out (WLAST),
                      .WVALID_out (WVALID),
                      .WREADY_in (WREADY),
                      .WID_out(WID),

                      .BID_in(BID),
                      .BRESP_in (BRESP),
                      .BVALID_in(BVALID),
                      .BREADY_out (BREADY),

                      // TB inputs
                      .TB_AWID(TB_AWID),
                      .TB_AWADDR(TB_AWADDR),
                      .TB_AWLEN(TB_AWLEN),
                      .TB_AWSIZE(TB_AWSIZE),
                      .TB_AWBURST (TB_AWBURST),
                      .TB_AWVALID(TB_AWVALID),
                      .TB_WDATA(TB_WDATA),
                      .TB_WRITE_REQ(TB_WRITE_REQ)
                     );

  axi_master_rd u_rd (
    .aclk(aclk),
    .areset_n(areset_n),

    // Slave ports
    .ARID_out (ARID),
    .ARADDR_out (ARADDR),
    .ARLEN_out (ARLEN),
    .ARSIZE_out(ARSIZE),
    .ARBURST_out (ARBURST),
    .ARVALID_out (ARVALID),
    .ARREADY_in (ARREADY),

    .RDATA_in(RDATA),
    .RVALID_in(RVALID),
    .RLAST_in (RLAST),
    .RREADY_out (RREADY),
    .RRESP_in(RRESP),
    .RID_in(RID),

    // TB inputs
    .TB_ARID(TB_ARID),
    .TB_ARADDR(TB_ARADDR),
    .TB_ARLEN(TB_ARLEN),
    .TB_ARSIZE(TB_ARSIZE),
    .TB_ARBURST (TB_ARBURST),
    .TB_ARVALID(TB_ARVALID),
    .TB_READ_REQ(TB_READ_REQ)
  );

endmodule

