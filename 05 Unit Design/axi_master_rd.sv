module axi_master_rd (input logic aclk,
                      input logic areset_n,

                      // AR
                      output logic [AXI_ID_WIDTH-1:0] ARID_out,
                      output logic [AXI_ADDR_WIDTH-1:0] ARADDR_out,
                      output logic [AXI_LEN_WIDTH-1:0] ARLEN_out,
                      output logic [AXI_SIZE_WIDTH-1:0] ARSIZE_out,
                      output logic [1:0] ARBURST_out,
                      output logic ARVALID_out,
                      input logic ARREADY_in,

                      input logic [AXI_DATA_WIDTH-1:0] RDATA_in,
                      input logic RVALID_in,
                      input logic RLAST_in,
                      output logic RREADY_out,
                      input logic [1:0] RRESP_in,
                      input logic [AXI_ID_WIDTH-1:0] RID_in,

                      // TB inputs
                      input logic [AXI_ID_WIDTH-1:0] TB_ARID,
                      input logic [AXI_ADDR_WIDTH-1:0] TB_ARADDR,
                      input logic [AXI_LEN_WIDTH-1:0] TB_ARLEN,
                      input logic [AXI_SIZE_WIDTH-1:0] TB_ARSIZE,
                      input logic [1:0] TB_ARBURST,
                      input logic TB_ARVALID,
                      input logic TB_READ_REQ
                     );

  typedef enum logic [1:0] {
    R_IDLE = 2'b00,
    R_SEND_ADDR = 2'b01,
    R_RECV_DATA = 2'b10
  }r_state_t;

  r_state_t state, next_state;

  logic [AXI_LEN_WIDTH-1:0] arlen_reg, next_arlen;
  logic [AXI_ADDR_WIDTH-1:0] araddr_reg, next_araddr;
  logic [AXI_ID_WIDTH-1:0] arid_reg, next_arid;
  logic [AXI_LEN_WIDTH-1:0] rbeat_cnt, next_rbeat_cnt;

  logic next_arvalid, next_rready;

  // Sequential - registers and outputs
  always_ff @(posedge aclk or negedge areset_n) begin
    if (!areset_n) begin
      state <= R_IDLE;
      arlen_reg <= '0;
      araddr_reg <= '0;
      arid_reg <= '0;
      rbeat_cnt <= '0;
      ARVALID_out <= 1'b0;
      RREADY_out <= 1'b0;
    end else begin
      state <= next_state;
      arlen_reg <= next_arlen;
      araddr_reg <= next_araddr;
      arid_reg <= next_arid;
      rbeat_cnt <= next_rbeat_cnt;
      ARVALID_out <= next_arvalid;
      RREADY_out <= next_rready;
    end
  end

  // Combinational next-state + outputs
  always_comb begin
    // defaults
    next_state = state;
    next_arlen = arlen_reg;
    next_araddr = araddr_reg;
    next_arid = arid_reg;
    next_rbeat_cnt = rbeat_cnt;

    next_arvalid = 1'b0;
    next_rready = 1'b0;

    // outputs as registered values (Moore)
    ARADDR_out = TB_ARADDR;
    ARLEN_out = arlen_reg;
    ARSIZE_out = TB_ARSIZE;
    ARBURST_out= TB_ARBURST;
    ARID_out = arid_reg;

    case (state)
      R_IDLE: begin
        if (TB_READ_REQ | | TB_ARVALID) begin
          next_araddr = TB_ARADDR;
          next_arlen = TB_ARLEN;
          next_arid = TB_ARID;
          next_state = R_SEND_ADDR;
        end
      end

      R_SEND_ADDR: begin
        // assert ARVALID until ARREADY handshake
        next_arvalid = 1'b1;
        if (ARREADY_in && next_arvalid) begin
          // accepted -> prepare to receive data
          next_rbeat_cnt = '0;
          next_state = R_RECV_DATA;
        end
      end

      R_SEND_ADDR: begin
        // assert ARVALID until ARREADY handshake
        next_arvalid = 1'b1;
        if (ARREADY_in && next_arvalid) begin
          // accepted -> prepare to receive data
          next_rbeat_cnt = '0;
          next_state = R_RECV_DATA;
        end
      end

      R_RECV_DATA: begin
        // assert RREADY while expecting beats
        next_rready = 1'b1;
        if (RVALID_in && RREADY_out) begin
          // increment beat counter on accepted beat
          if (rbeat_cnt < arlen_reg)
            next_rbeat_cnt = rbeat_cnt + 1;
          // if RLAST handshake seen, go to idle
          if (RLAST_in)
            next_state = R_IDLE;
        end
      end

      default: next_state = R_IDLE;
    endcase
  end

endmodule