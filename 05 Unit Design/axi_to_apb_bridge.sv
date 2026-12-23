`include "addr_decoder.sv"
`include "apb_transfer.sv"
`include "axi_transfer_control.sv"

module axi_to_apb_bridge(input ACLK,
                         input ARESETn,
                         // input PCLK,
                         // input PRESETn,

                         // AXI Write Address Channel
                         input [AXI_ADDR_WIDTH-1:0] AWADDR,
                         input AWVALID,
                         output AWREADY,
                         input [AXI_SIZE_WIDTH-1:0] AWSIZE,
                         input [1:0] AWBURST,
                         input [AXI_LEN_WIDTH-1:0] AWLEN,
                         input [id_width-1:0] AWID,
                         input [PROT_WIDTH-1:0] AWPROT,

                         // AXI Write Data Channel
                         input [AXI_DATA_WIDTH-1:0] WDATA,
                         input [AXI_STROBE_WIDTH-1:0] WSTRB,
                         input WVALID,
                         input WLAST,
                         output WREADY,

                         // AXI Write Response Channel
                         output [AXI_RESP_WIDTH-1:0] BRESP,
                         output BVALID,
                         input BREADY,
                         output [id_width-1:0] BID,

                         // AXI Read Address Channel
                         input [AXI_ADDR_WIDTH-1:0] ARADDR,
                         input ARVALID,
                         output ARREADY,
                         input [AXI_SIZE_WIDTH-1:0] ARSIZE,
                         input [1:0] ARBURST,
                         input [AXI_LEN_WIDTH-1:0] ARLEN,
                         input [id_width-1:0] ARID,
                         input [PROT_WIDTH-1:0] ARPROT,

                         // AXI Read Data Channel
                         output [AXI_DATA_WIDTH-1:0] RDATA,
                         output RLAST,
                         output RVALID,
                         input RREADY,
                         output [AXI_RESP_WIDTH-1:0] RRESP,
                         output [id_width-1:0] RID,

                         // APB Interface
                         output [PADDR_WIDTH-1:0] PADDR,
                         output [no_of_apb_slave-1:0] PSELx,
                         output PENABLE,
                         output PWRITE,
                         output [PDATA_WIDTH-1:0] PWDATA,
                         input [PDATA_WIDTH-1:0] PRDATA1,
                         input [PDATA_WIDTH-1:0] PRDATA2,
                         output [APB_STROBE_WIDTH-1:0] PSTRB,
                         input PREADY,
                         input PSLVERR,
                         output [PROT_WIDTH-1:0] PPROT
                        );
  // Internal Wires
  wire [PADDR_WIDTH-1:0] AxADDR;
  wire [1:0] AxBURST;
  wire [AXI_LEN_WIDTH-1:0] AxLEN;
  wire [id_width-1:0] AxID;
  wire [PROT_WIDTH-1:0] AxPROT;
  wire [PDATA_WIDTH-1:0] WDATA_out;
  wire [AXI_STROBE_WIDTH-1:0] WSTRB_out;
  wire wr_trans_valid;
  wire rd_trans_valid;
  wire next_data_rqst;
  wire transfer_compleate;
  wire [no_of_apb_slave-1:0] slave_sel;

  // AXI Transfer Control Instance
  axi_transfer_control axtransfer1(.clk(ACLK),
                                   .rstn(ARESETn),

                                   .AWADDR_in (AWADDR),
                                   .AWVALID_in (AWVALID),
                                   .AWSIZE_in(AWSIZE),
                                   .AWBURST_in (AWBURST),
                                   .AWLEN_in (AWLEN),
                                   .AWREADY_out (AWREADY),
                                   .AWID_in (AWID),
                                   .AWPROT_in (AWPROT),

                                   .WDATA_in(WDATA),
                                   .WVALID_in(WVALID),
                                   .WREADY_out (WREADY),
                                   .WLAST_in (WLAST),
                                   .WSTRB_in(WSTRB),

                                   .ARADDR_in (ARADDR),
                                   .ARVALID_in(ARVALID),
                                   .ARSIZE_in(ARSIZE),
                                   .ARBURST_in (ARBURST),
                                   .ARLEN_in (ARLEN),
                                   .ARREADY_out (ARREADY),
                                   .ARID_in(ARID),
                                   .ARPROT_in (ARPROT),

                                   . AxADDR (AxADDR) ,
                                   . AxBURST (AxBURST),
                                   . AxLEN (AxLEN),
                                   .AxID(AxID),
                                   . AxPROT (AxPROT),

                                   .WDATA_out (WDATA_out),
                                   .WSTRB_out (WSTRB_out),
                                   .wr_trans_valid(wr_trans_valid),
                                   .rd_trans_valid(rd_trans_valid),

                                   .next_data_rqst(next_data_rqst),
                                   .transfer_compleate(transfer_compleate)
                                  );

  // Address Decoder Instance
  addr_decoder addr_dec1 (.clk(ACLK),
                          .rstn (ARESETn),
                          .addr_in(AxADDR),
                          .slave_sel(slave_sel)
                         );

  // APB Transfer Instance
  apb_transfer aptrans1 (.clk(ACLK),
                         .rstn(ARESETn),

                         .wr_trans_valid(wr_trans_valid),
                         .rd_trans_valid(rd_trans_valid),

                         . AxADDR (AxADDR),
                         . AxBURST (AxBURST),
                         .AxLEN (AxLEN),
                         .AxID(AxID),
                         .AxPROT (AxPROT),

                         .WDATA_in(WDATA_out),
                         .WSTRB_in(WSTRB_out),

                         .BVALID(BVALID),
                         . BRESP (BRESP),
                         .BREADY_in (BREADY),
                         .BID_out(BID),

                         .slave_sel(slave_sel),
                         .next_data_rqst(next_data_rqst),
                         .transfer_compleate(transfer_compleate),
                         .pwrite(PWRITE),
                         .pselx(PSELx),
                         . penable (PENABLE),
                         .paddr_out (PADDR),
                         .pwdata_out (PWDATA),
                         .pslverr (PSLVERR),
                         .pready (PREADY) ,
                         .prdatal(PRDATA1),
                         .prdata2(PRDATA2),
                         .pstrb_out (PSTRB),
                         .pprot_out (PPROT),

                         .prdata_out (RDATA),
                         .Prdata_valid(RVALID),
                         .read_last(RLAST),
                         .read_ready (RREADY),
                         .read_resp (RRESP),
                         .RID_out (RID)
                        );

endmodule