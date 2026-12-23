module axi_transfer_control(input wire clk,
                            input wire rstn,

                            input wire [AXI_ADDR_WIDTH-1:0] ARADDR_in,
                            input wire ARVALID_in,
                            input wire [AXI_SIZE_WIDTH-1:0] ARSIZE_in,
                            input wire [1:0] ARBURST_in,
                            input wire [AXI_LEN_WIDTH-1:0] ARLEN_in,
                            output reg ARREADY_out,
                            input wire [id_width-1:0] ARID_in,
                            input wire [PROT_WIDTH-1:0] ARPROT_in,

                            input wire [AXI_ADDR_WIDTH-1:0] AWADDR_in,
                            input wire AWVALID_in,
                            input wire [AXI_SIZE_WIDTH-1:0] AWSIZE_in,
                            input wire [1:0] AWBURST_in,
                            input wire [AXI_LEN_WIDTH-1:0] AWLEN_in,
                            output reg AWREADY_out,
                            input wire [id_width-1:0] AWID_in,
                            input wire [PROT_WIDTH-1:0] AWPROT_in,

                            input wire [AXI_DATA_WIDTH-1:0] WDATA_in,
                            input wire WVALID_in,
                            output reg WREADY_out,
                            input wire WLAST_in,
                            input wire [AXI_STROBE_WIDTH-1:0] WSTRB_in,

                            output reg [PADDR_WIDTH-1:0] AxADDR,
                            output reg [1:0] AxBURST,
                            output reg [AXI_LEN_WIDTH-1:0] AxLEN,
                            output reg [id_width-1:0] AxID,
                            output reg [PROT_WIDTH-1:0] AxPROT,
                            output reg [PDATA_WIDTH-1:0] WDATA_out,
                            output reg [AXI_STROBE_WIDTH-1:0] WSTRB_out,

                            output reg wr_trans_valid,
                            output reg rd_trans_valid,

                            input wire next_data_rqst,
                            input wire transfer_compleate

                           );
  // State encoding
  localparam idle = 3'b001;
  localparam write_addr_recieved = 3'b010;
  localparam write_data_recieved = 3'b011;
  localparam write_apb_wait = 3'b100;
  localparam read_addr_recieved = 3'b101;
  localparam read_apb_wait = 3'b110;

  reg [2:0] state;
  reg [AXI_SIZE_WIDTH-1:0] AxSIZE;
  reg [PADDR_WIDTH-1:0] temp_addr;

  // Reset logic

  always @(posedge clk or negedge rstn) begin
    if (!rstn) begin
      state <= idle;
    end else begin
      case (state)
        idle: begin
          if ((ARVALID_in && !AWVALID_in) | | (ARVALID_in && AWVALID_in) ) begin
            state <= read_addr_recieved;
          end else if (!ARVALID_in && AWVALID_in) begin
            state <= write_addr_recieved;
          end
        end
        write_addr_recieved: begin
          if (WVALID_in) begin
            state <= write_data_recieved;
          end
        end

        write_data_recieved:
          state <= write_apb_wait;

        write_apb_wait: begin
          if (AxLEN == 0 && WLAST_in) begin
            if (transfer_compleate) begin
              state <= idle;
            end else if (next_data_rqst && WVALID_in) begin
              state <= write_data_recieved;
            end
          end
        end

        read_addr_recieved: begin
          state <= read_apb_wait;
        end

        read_apb_wait: begin
          if (transfer_compleate)
            state <= idle;
        end

        default:
          state <= idle;
      endcase
    end
  end

  always @(posedge clk or negedge rstn) begin
    if (!rstn) begin
      AxADDR <= 0;
      AxSIZE <= 0;
      AxBURST <= 0;
      AWREADY_out <= 0;
      ARREADY_out <= 0;
      AxPROT <= 0;
      temp_addr <= 0;
      AxLEN <= 0;
      AxID <= 0;
    end else begin
      case (state)
        idle: begin
          AWREADY_out <= 0;
          ARREADY_out <= 0;
          AxADDR <= AxADDR;
          AxSIZE <= 0;
          AxBURST <= 0;
          if ((ARVALID_in && !AWVALID_in) | | (ARVALID_in && AWVALID_in) ) begin
            AWREADY_out <= 0;
            ARREADY_out <= 1;
          end else if (!ARVALID_in && AWVALID_in) begin
            AWREADY_out <= 1;
            ARREADY_out <= 0;
            AxADDR[PADDR_WIDTH-1:0] <= |AWADDR_in?AWADDR_in[PADDR_WIDTH-1:0]:AxADDR[PADDR_WIDTH-1:0];
            temp_addr[PADDR_WIDTH-1:0] <= | AWADDR_in?AWADDR_in[PADDR_WIDTH-1:0]:temp_addr[PADDR_WIDTH-1:0];
            AxSIZE <= AWSIZE_in;
            AxLEN <= AWLEN_in;
            AxID <= AWID_in;
          end
        end

        write_addr_recieved: begin
          if (WVALID_in) begin
            AxBURST <= AWBURST_in;
            AxPROT <= AWPROT_in;
          end
        end

        write_apb_wait: begin
          if (AxLEN != 0 && next_data_rqst && WVALID_in) begin

            case (AxBURST)
              2'b00: if (AxLEN != 0) begin
                AxLEN <= AxLEN - 1;
                AxADDR <= temp_addr;
              end
              2'b01: if (AxLEN != 0) begin
                AxLEN <= AxLEN - 1;
                AxADDR <= AxADDR + 'b1;
              end
              2'b10:begin
                if(AxLEN > 1) begin
                  AxLEN <= AxLEN - 1;
                  AxADDR <= AxADDR + 1;
                end
                else if(AxLEN == 1)
                  begin
                    AxLEN <= AxLEN - 1;
                    AxADDR <= temp_addr;
                  end
              end
            endcase

          end
        end

        read_addr_recieved: begin
          AxADDR <= |ARADDR_in?ARADDR_in[PADDR_WIDTH-1:0]:AxADDR;
          AxSIZE <= ARSIZE_in;
          AxBURST <= ARBURST_in;
          AxPROT <= ARPROT_in;
          AxLEN <= ARLEN_in;
          AxID <= ARID_in;
        end

        default: begin
          AxADDR <= AxADDR;
          AxSIZE <= AxSIZE;
          AxBURST <= AxBURST;
          AxPROT <= AxPROT;
          AxLEN <= AxLEN;
          AxID <= AxID;
        end
      endcase
    end
  end

  // wr_trans_valid logic
  always @(posedge clk or negedge rstn) begin
    if (!rstn)
      wr_trans_valid <= 0;
    else if ((state == write_addr_recieved && WVALID_in) ||
             (state == write_apb_wait && next_data_rqst && WVALID_in))
      wr_trans_valid <= 1;
    else
      wr_trans_valid <= 0;
  end

  // rd_trans_valid logic
  always @(posedge clk or negedge rstn) begin
    if (!rstn)
      rd_trans_valid <= 0;
    else if (state == read_addr_recieved)
      rd_trans_valid <= 1;
    else
      rd_trans_valid <= 0;
  end

  // WREADY_out and WDATA_out logic
  always @(posedge clk or negedge rstn) begin
    if (!rstn) begin
      WREADY_out <= 0;
      WSTRB_out <= 0;
      WDATA_out <= 0;
    end else if ((state == write_addr_recieved && WVALID_in) | |
                 (state == write_apb_wait && AxLEN != 0 && next_data_rqst && WVALID_in) ) begin
      WSTRB_out <= WSTRB_in;
      WREADY_out <= 1;
      case (AxSIZE)
        3'b000: WDATA_out <= (|WDATA_in) ?{24'b0, WDATA_in[7:0]}:WDATA_out;
        3'b001: WDATA_out <= (|WDATA_in)?{16'b0, WDATA_in[15:0]}:WDATA_out;
        3'b010: WDATA_out <= (| WDATA_in) ?WDATA_in:WDATA_out;
        default: WDATA_out <= (|WDATA_in) ? WDATA_in[31:0] :WDATA_out ;
      endcase
    end else
      WREADY_out <= 0;
  end

endmodule