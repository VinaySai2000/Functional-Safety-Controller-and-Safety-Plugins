module SC_APB(P_clk ,
              P_rstn ,
              P_selx_sc ,
              P_enable_sc ,
              P_write_sc ,
              P_addr_sc ,
              P_wdata_sc ,
              P_rdata_sc ,
              P_ready_sc ,
              P_slverr_sc ,
              apb2sc_wr_en ,
              apb2sc_address ,
              apb2sc_data ,
              sc2apb_er_data
             );
  input wire P_clk ;
  input wire P_rstn ;
  input wire P_selx_sc ;
  input wire P_enable_sc ;
  input wire P_write_sc ;
  input wire [APB_ADDR_WIDTH-1:0] P_addr_sc ;
  input wire [APB_DATA_WIDTH-1:0] P_wdata_sc ;
  output logic [APB_DATA_WIDTH-1:0] P_rdata_sc ;
  output reg P_ready_sc ;
  output reg P_slverr_sc ;
  output logic apb2sc_wr_en;
  output logic [APB_ADDR_WIDTH-1:0] apb2sc_address;
  output logic [APB_DATA_WIDTH-1:0] apb2sc_data;
  input wire [APB_DATA_WIDTH-1:0] sc2apb_er_data;

  reg [1:0] state ;
  parameter IDLE = 2'd0 ;
  parameter SETUP = 2'd1 ;
  parameter ACCESS = 2'd2 ;

  assign apb2sc_wr_en = P_ready_sc && (P_selx_sc && P_enable_sc && P_write_sc);
  assign apb2sc_data = P_wdata_sc;
  assign apb2sc_address = P_addr_sc;
  // assign P_rdata=(P_selx && P_enable && !P_write ) ?data_in:P_rdata;
  assign P_rdata_sc = sc2apb_er_data ;

  always @(posedge P_clk)
    begin
      if (!P_rstn)
        begin
          state <= IDLE ;
          P_ready_sc <= 0 ;
          P_slverr_sc <= 0 ;
          // P_rdata_sc <= 0 ;
        end
      else
        begin
          case (state)
            IDLE: begin
              P_ready_sc <= 0;
              //// apb2sc_wr_en <= 0;
              if (P_selx_sc && !P_enable_sc) begin
                state <= SETUP;
              end
            end

            SETUP: begin
              P_ready_sc <= 0;
              if (P_selx_sc && P_enable_sc) begin
                state <= ACCESS;
              end else if (!P_selx_sc) begin
                state <= IDLE;
              end
            end

            ACCESS: begin
              if (P_selx_sc && P_enable_sc) begin
                if (P_write_sc) begin
                  P_ready_sc <= 1;
                  // apb2sc_wr_en <= 1'bl;
                  // apb2sc_data <= P_wdata_sc;
                  // apb2sc_address <= P_addr_sc;
                end else begin
                  P_ready_sc <= 1;
                  // apb2sc_wr_en <= 1'b0;
                  // P_rdata_sc <= sc2apb_er_data;
                  // apb2sc_address <= P_addr_sc;
                end
              end else if (P_selx_sc && !P_enable_sc) begin
                state <= SETUP;
              end else if (!P_selx_sc && !P_enable_sc) begin
                state <= IDLE;
              end
            end

            default: state <= IDLE;
          endcase
        end
    end
endmodule