module axi_master_wr (
  input logic aclk,
  input logic areset_n,

  // AW
  output logic [AXI_ID_WIDTH-1:0] AWID_out,
  output logic [AXI_ADDR_WIDTH-1:0] AWADDR_out,
  output logic [AXI_LEN_WIDTH-1:0] AWLEN_out,
  output logic [AXI_SIZE_WIDTH-1:0] AWSIZE_out,
  output logic [1:0] AWBURST_out,
  output logic AWVALID_out,
  input logic AWREADY_in,

  //W
  output logic [AXI_DATA_WIDTH-1:0] WDATA_out,
  output logic [(AXI_DATA_WIDTH/8)-1:0] WSTRB_out,
  output logic WLAST_out,
  output logic WVALID_out,
  input logic WREADY_in,
  output logic [AXI_ID_WIDTH-1:0] WID_out,

  // B
  input logic [AXI_ID_WIDTH-1:0] BID_in,
  input logic [1:0] BRESP_in,
  input logic BVALID_in,
  output logic BREADY_out,

  // TB inputs
  input logic [AXI_ID_WIDTH-1:0] TB_AWID,
  input logic [AXI_ADDR_WIDTH-1:0] TB_AWADDR,
  input logic [AXI_LEN_WIDTH-1:0] TB_AWLEN,
  input logic [AXI_SIZE_WIDTH-1:0] TB_AWSIZE,
  input logic [1:0] TB_AWBURST,
  input logic TB_AWVALID,
  input logic [AXI_DATA_WIDTH-1:0] TB_WDATA,
  input logic TB_WRITE_REQ
);

  typedef enum logic [1:0] {
    W_IDLE = 2'b00,
    W_SEND_ADDR = 2'b01,
    W_SEND_DATA = 2'b10,
    W_WAIT_RESP = 2'b11
  }w_state_t;

  w_state_t state, next_state;

  logic [AXI_LEN_WIDTH-1:0] beat_cnt, next_beat_cnt;
  logic [AXI_LEN_WIDTH-1:0] awlen_reg, next_awlen;
  logic [AXI_ADDR_WIDTH-1:0] awaddr_reg, next_awaddr;
  logic [AXI_ID_WIDTH-1:0] awid_reg, next_awid;

  logic [AXI_DATA_WIDTH-1:0] next_wdata;
  logic next_awvalid, next_wvalid, next_wlast, next_bready;

  // default WSTRB: all bytes valid
  assign WSTRB_out = {(AXI_DATA_WIDTH/8){1'b1}};

  // Sequential: registers and outputs
  always_ff @(posedge aclk or negedge areset_n) begin
    if (!areset_n) begin
      state <= W_IDLE;
      beat_cnt <= 0;
      awlen_reg <= 0;
      awaddr_reg <= 0;
      awid_reg <= 0;
      AWVALID_out <= 1'b0;
      // WVALID out <= 1'b0;
      // WLAST_out <= 1'b0;
      BREADY_out <= 1'b0;
      //WDATA_out <= '0;
      WID_out <= 1'b0;
    end else begin
      state <= next_state;
      beat_cnt <= next_beat_cnt;
      awlen_reg <= next_awlen;
      awaddr_reg <= next_awaddr;
      awid_reg <= next_awid;

      AWVALID_out <= next_awvalid;
      WVALID_out <= next_wvalid;
      // WLAST_out <= next_wlast;
      BREADY_out <= next_bready;
      // WDATA_out <= TB_WDATA;
      WID_out <= next_awid; // keep WID same as AWID for beats
    end
  end

  // Combinational next-state + outputs
  always_comb begin
    // defaults
    next_state = state;
    next_beat_cnt = beat_cnt;
    next_awlen = awlen_reg;
    next_awaddr = awaddr_reg;
    next_awid = awid_reg;

    next_awvalid = 1'b0;
    next_wvalid = 1'b0;
    next_wlast = 1'b0;
    next_bready = 1'b0;
    // next_wdata = WDATA_out;
    WDATA_out = TB_WDATA;
    WLAST_out = 0;

    // outputs driven as registered values (Moore)
    AWADDR_out = awaddr_reg;
    AWLEN_out = awlen_reg;
    AWSIZE_out = TB_AWSIZE;
    AWBURST_out= TB_AWBURST;
    AWID_out = awid_reg;

    case (state)
      W_IDLE: begin
        // wait for TB command (pulse) or TB_AWVALID from TB
        if (TB_WRITE_REQ || TB_AWVALID) begin
          next_awaddr = TB_AWADDR;
          next_awlen = TB_AWLEN;
          next_awid = TB_AWID;
          next_wdata = TB_WDATA;
          next_state = W_SEND_ADDR;
        end
      end

      W_SEND_ADDR: begin
        // assert AWVALID until AWREADY handshake
        next_awvalid = 1'b1;
        // if slave is ready this cycle (handshake)
        if (AWREADY_in && next_awvalid) begin
          // accepted address -> move to send data
          next_beat_cnt = '0;
          // next_awvalid = 1'b0;
          next_state = W_SEND_DATA;
        end
      end

      W_SEND_DATA: begin
        // drive WVALID while waiting for WREADY
        next_wvalid = 1'b1;
        next_wdata = TB_WDATA;
        // set last when beat_cnt == AWLEN
        // if (beat_cnt == awlen_reg)

        // if data handshake occurs this cycle
        if (WREADY_in && WVALID_out) begin
          // increment beat counter on accepted beat
          if (beat_cnt < awlen_reg)
            next_beat_cnt = beat_cnt + 1;
          else
            next_beat_cnt = beat_cnt; // final beat accepted, stay until state change
          // if that accepted beat was last -> go to WAIT_RESP
          if (beat_cnt == awlen_reg)
            begin
              next_state = W_WAIT_RESP;
              WLAST_out = 1'b1;
              next_wvalid = 0;
            end
        end
      end

      W_WAIT_RESP: begin
        // accept write response
        next_bready = 1'b1;
        if (BVALID_in && next_bready) begin
          // response accepted: go back to idle
          WLAST_out = 0;
          next_state = W_IDLE;
        end
      end

      default: next_state = W_IDLE;
    endcase
  end

endmodule