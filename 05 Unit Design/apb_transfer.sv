module apb_transfer(clk,
                    rstn,

                    wr_trans_valid,
                    rd_trans_valid,

                    AxADDR,
                    AxBURST,
                    AxLEN,
                    AxID,
                    // AxSIZE,
                    AxPROT,
                    WDATA_in,
                    WSTRB_in,

                    BVALID,
                    BRESP,
                    BREADY_in,
                    BID_out,

                    slave_sel,
                    next_data_rqst,
                    transfer_compleate,

                    pwrite,
                    pselx,
                    penable,
                    paddr_out,
                    pwdata_out,
                    pslverr,
                    pready,
                    prdatal,
                    prdata2,
                    pstrb_out,
                    pprot_out,

                    prdata_out,
                    Prdata_valid,
                    read_last,
                    read_ready,
                    read_resp,
                    RID_out
                   );

  parameter no_of_apb_slave = 2;
  parameter id_width = 4;

  input clk, rstn;

  input wr_trans_valid, rd_trans_valid;

  input [PADDR_WIDTH-1:0]AxADDR;
  input [1:0] AxBURST;
  input [AXI_LEN_WIDTH-1:0] AxLEN;
  input [id_width-1:0] AxID;
  // input [1:0] AxSIZE;
  input [PROT_WIDTH-1:0] AxPROT;
  input [PDATA_WIDTH-1:0] WDATA_in;
  input [AXI_STROBE_WIDTH-1:0]WSTRB_in;

  output reg BVALID;
  output reg [AXI_RESP_WIDTH-1:0]BRESP;
  input BREADY_in;
  output reg [id_width-1:0] BID_out;

  input [no_of_apb_slave-1:0]slave_sel;
  output reg next_data_rqst;
  output reg transfer_compleate;

  output reg pwrite ;
  output reg [no_of_apb_slave-1:0]pselx ;
  output reg penable ;
  output reg [PADDR_WIDTH-1:0] paddr_out ;
  output reg [PDATA_WIDTH-1:0] pwdata_out ;
  input pslverr ;
  input pready ;
  input [PDATA_WIDTH-1:0]prdatal ;
  input [PDATA_WIDTH-1:0] prdata2;

  output reg [APB_STROBE_WIDTH-1:0] pstrb_out;
  output reg [PROT_WIDTH-1:0] pprot_out;

  output reg [AXI_DATA_WIDTH-1:0] prdata_out;
  output reg Prdata_valid;
  output reg read_last ;
  output reg [AXI_RESP_WIDTH-1:0] read_resp;
  output reg [id_width-1:0] RID_out;

  input read_ready;

  reg [AXI_LEN_WIDTH-1:0] len;
  reg [2:0] state;

  localparam idle = 3'b001 ;
  localparam write_setup = 3'b010;
  localparam write_access = 3'b011 ;
  localparam write_transfer_complete = 3'b100;
  localparam read_setup = 3'b101 ;
  localparam read_access = 3'b110;
  localparam read_transfer_complete =3'b111 ;

  always@(posedge clk or negedge rstn)
    begin
      if(!rstn)
        begin
          state <= idle;
        end
      else
        case(state)
          idle:
            begin
              if(wr_trans_valid)
                state <= write_setup;
              else if( rd_trans_valid)
                begin
                  state <= read_setup;
                end
              else
                state <= state;
            end
          write_setup:
            begin
              state <= write_access;
            end
          write_access:
            begin
              if(pready) begin
                if(AxLEN != 0)
                  state <= idle;
                else
                  state <= write_transfer_complete;
              end
              else
                state <= state;
            end
          write_transfer_complete:
            begin
              if(BREADY_in)
                state <= idle;
              else
                state <= state;

            end

          read_setup:
            begin
              state <= read_access;
            end

          read_access:
            begin
              if(pready)
                state <= read_transfer_complete;
              else
                state <= state;
            end

          read_transfer_complete:
            begin
              if(len != 0)
                state <= read_setup;
              else begin
                if(read_ready)
                  state <= idle;
                else
                  state <= state;
              end
            end
          default: state <= idle;
        endcase
    end

  always@(posedge clk or negedge rstn)
    begin
      if(!rstn)
        begin
          pwrite <= 0 ;
          pselx <= 0 ;
          penable <= 0 ;
          paddr_out <= 0 ;
          pstrb_out <= 0;
          pprot_out <= 0;
          pwdata_out <= 0 ;
          BID_out <= 0;
          // read_last <= 0;
          RID_out <= 0;
          len <= 0;
          prdata_out <= {AXI_DATA_WIDTH{1'b0}};
          Prdata_valid <= 0;
          read_resp <= 2'b00;
        end
      else begin
        case(state)
          idle:
            begin
              pwrite <= 0;
              pselx <= 0;
              penable <= 0;
              if (rd_trans_valid) begin
                paddr_out <= AxADDR;
                pprot_out <= AxPROT;
                len <= AxLEN;
              end
            end
          write_setup:
            begin
              pwrite <= 1;
              pselx <= slave_sel;
              penable <= 0;

              pstrb_out <= WSTRB_in;
              paddr_out <= AxADDR;
              pprot_out <= AxPROT;
              pwdata_out <= WDATA_in;
            end

          write_access:
            begin
              pwrite <= 1;
              pselx <= slave_sel;
              penable <= 1;
            end
          write_transfer_complete:
            begin
              pwrite <= 0;
              pselx <= 0;
              penable <= 0;
              pstrb_out <= 0;
              BID_out <= AxID;
            end
          read_setup:
            begin
              pwrite <= 0;
              pselx <= slave_sel;
              penable <= 0;
              pprot_out <= AxPROT;
            end
          read_access:
            begin
              pwrite <= 0;
              pselx <= slave_sel;
              penable <= 1;
              if(pready)
                begin
                  prdata_out <= ({32{(slave_sel == 2'b01)}} & prdatal | {32{(slave_sel == 2'b10)}} & prdata2);
                  Prdata_valid <= 1;
                  RID_out <= AxID;

                  if(pslverr == 1'b1)
                    begin
                      read_resp <= 2'b11;
                    end
                  else
                    begin
                      read_resp <= 2'b00;
                    end

                end
              else
                begin
                  Prdata_valid <= 0;
                  prdata_out <= {64{1'b0}};
                end
            end
          read_transfer_complete:
            begin
              pwrite <= 0;
              pselx <= 0;
              penable <= 0;

              case (AxBURST)
                2'b00:
                  begin
                    if(len != 0)
                      begin
                        len <= len - 1;
                        paddr_out <= paddr_out;
                      end
                  end
                2'b01:
                  begin
                    if(len != 0)
                      begin
                        len <= len - 1;
                        paddr_out <= paddr_out+1;
                      end
                  end
                default:len <= len;
              endcase

            end
        endcase
      end
    end

  always@(posedge clk)
    begin
      if(state == write_access && pready && AxLEN != 0)
        next_data_rqst <= 1;
      else
        next_data_rqst <= 0;
    end

  always@(posedge clk or negedge rstn)
    begin
      if(!rstn)
        transfer_compleate <= 0;
      else if((state == read_transfer_complete && len == 0 && read_ready) | | (state == write_transfer_complete && BREADY_in) )
        transfer_compleate <= 1;
      else
        transfer_compleate <= 0;
    end

  always@(posedge clk or negedge rstn)
    begin
      if(!rstn)
        begin
          BRESP <= 2'b00;
          BVALID <= 0;
        end
      else
        begin
          if(state == write_transfer_complete && AxLEN == 0 && BREADY_in == 1)
            begin
              if(pslverr == 0)
                begin
                  BRESP <= 2'b00;
                  BVALID <= 1;
                end
              else
                begin
                  BRESP <= 2'b11;//error
                  BVALID <= 1;
                end
            end
          else
            begin
              BVALID <= 0;
            end
        end
    end

  always@(*)
    begin
      if(!rstn)
        read_last = 0;
      else if(state == read_transfer_complete && len == 0)
        read_last = 1;
      else
        read_last = 0;
    end

endmodule

