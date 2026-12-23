// Design : SMU routing fsm with AGU(address genertion unit)
// filename :
// module name :
// Author :
// Role :
// Company : AISEMI PVT LTD

module SMU_Routing_FSM #(parameter DATA_WIDTH = 32 ,
                         parameter ADDR_WIDTH =32) (clk,
                                                    rst_n,
                                                    start,
                                                    wr_en,
                                                    apb2route_addr,
                                                    apb2route_data_in,
                                                    route2sram_wr_en,
                                                    route2sram_addr,
                                                    route2sram_data_out,
                                                    sram2route_data_in,
                                                    route2apb_data_out,

                                                    AGU_axi_wr_addr_inc,
                                                    AGU_axi_wr_addr,
                                                    route2axi_wr_addr,
                                                    route2axi_wr_addr_valid,
                                                    route2axi_awid,
                                                    route2axi_awlen,
                                                    route2axi_awsize,
                                                    route2axi_awburst,

                                                    route2axi_wr_data,
                                                    route2axi_wr_data_valid,

                                                    aw_ready,
                                                    w_ready,
                                                    axi_resp_valid,

                                                    route2axi_arid,
                                                    route2axi_arlen,
                                                    route2axi_arsize,
                                                    route2axi_arburst,
                                                    AGU_axi_rd_addr_inc,
                                                    AGU_axi_rd_base_addr,
                                                    AGU_axi_rd_addr,
                                                    route2axi_rd_addr,
                                                    route2axi_rd_addr_valid,
                                                    axi2route_rd_data,
                                                    axi2route_rd_data_valid,

                                                    r_ready,
                                                    r_last,

                                                    CE_interrupt,

                                                    route2DMA_addr,
                                                    route2DMA_data,
                                                    route2DMA_we
                                                   );

  input clk ;
  input rst_n ;
  input start ;
  input wr_en ;
  input [ADDR_WIDTH-1:0] apb2route_addr ;
  input [DATA_WIDTH-1:0] apb2route_data_in ;
  output reg route2sram_wr_en ;
  output reg [ADDR_WIDTH-1:0] route2sram_addr ;
  output reg [DATA_WIDTH-1:0] route2sram_data_out ;
  output reg [DATA_WIDTH-1:0] route2apb_data_out ;

  output reg AGU_axi_wr_addr_inc ;
  input [ADDR_WIDTH-1:0] AGU_axi_wr_addr ;

  input [DATA_WIDTH-1:0] sram2route_data_in ;

  output reg [AXI_ID_WIDTH-1:0] route2axi_awid = 0;
  output reg [AXI_LEN_WIDTH-1:0] route2axi_awlen = 0;
  output reg [AXI_SIZE_WIDTH-1:0] route2axi_awsize = 0;
  output reg [1:0] route2axi_awburst = 0;

  output reg [ADDR_WIDTH-1:0] route2axi_wr_addr ;
  output reg route2axi_wr_addr_valid;
  output reg [DATA_WIDTH-1:0] route2axi_wr_data ;
  output reg route2axi_wr_data_valid;
  input aw_ready ,w_ready;
  input axi_resp_valid ;

  output reg AGU_axi_rd_addr_inc ;
  output reg [ADDR_WIDTH-1:0] AGU_axi_rd_base_addr;
  input [ADDR_WIDTH-1:0] AGU_axi_rd_addr ;

  output reg [AXI_ID_WIDTH-1:0] route2axi_arid = 0;
  output reg [AXI_LEN_WIDTH-1:0] route2axi_arlen = 0;
  output reg [AXI_SIZE_WIDTH-1:0] route2axi_arsize = 0;
  output reg [1:0] route2axi_arburst = 0 ;

  output reg [ADDR_WIDTH-1:0] route2axi_rd_addr ;
  output reg route2axi_rd_addr_valid;
  input [DATA_WIDTH-1:0] axi2route_rd_data ;
  input axi2route_rd_data_valid;
  input r_ready, r_last ;

  output reg [2:0] CE_interrupt ;

  output reg [ADDR_WIDTH-1:0] route2DMA_addr ;
  output reg [DATA_WIDTH-1:0] route2DMA_data ;
  output reg route2DMA_we ;

  reg [5:0] current_state , next_state ;
  reg [7:0] c_reg_count, sram_rd_count, burst_count, eo_count, e_count, e_cnt , eo_cnt, err_reg_count, apb_read_wait_cnt, DMA_trans_count;
  integer DTTI_count;
  reg [DATA_WIDTH -1:0] temp=0;
  reg [DATA_WIDTH -1:0] temp_axi_rd_data , sram_es_addr, sram_error_addr, sram_without_error_addr;
  reg e_count_inc, eo_count_inc , temp_axi_rd_valid, temp_r_last ;

  parameter IDLE = 'd1 ;
  parameter APB_READ_WRITE = 'd2 ;
  parameter WAIT_APB_READ = 'd11;
  parameter SRAM_PREP= 'd3 ;
  parameter AXI_BURST_SEND = 'd4 ;
  parameter AXI_RESP = 'd5 ;
  parameter WAIT_DTTI = 'd6 ;
  parameter AXI_ERROR_RECIEVE = 'd7 ;
  parameter AXI_READ_COMPLEATE = 'd8;
  parameter DMA_WRITE = 'd9;
  parameter REPORT_INTERRUPT = 'd10;

  reg trans_e, trans_eo;

  always@(posedge clk or negedge rst_n)
    begin
      if(!rst_n)
        current_state <= IDLE;
      else
        current_state <= next_state;
    end

  always@(*)
    begin
      next_state = current_state;
      case(current_state)

        IDLE:
          begin
            if(start)
              next_state = APB_READ_WRITE;
          end

        APB_READ_WRITE :
          begin
            if(c_reg_count == no_config_reg)
              next_state = SRAM_PREP;
            else if(apb2route_addr == sram_Werror_base_addr + (e_cnt * 8) -1)
              next_state = WAIT_APB_READ;
          end

        WAIT_APB_READ:
          begin
            if(apb2route_addr == ( sram_WOError_base_addr + (eo_cnt * 8) -1) | | apb_read_wait_cnt == thresh_apb_wait)
              next_state = WAIT_DTTI;
            else if(apb2route_addr >= sram_WOError_base_addr && apb2route_addr <= sram_WOError_base_addr +(eo_cnt * 8) | | apb_read_wait_cnt != thresh_apb_wait)
              next_state = WAIT_APB_READ;
          end

        SRAM_PREP:
          begin
            next_state = AXI_BURST_SEND;
          end

        AXI_BURST_SEND:
          begin
            if(burst_count == 7)
              next_state = AXI_RESP;
          end

        AXI_RESP:
          begin
            if(axi_resp_valid)
              begin
                if(sram_rd_count >= no_config_reg)
                  next_state = WAIT_DTTI;
                else
                  next_state = AXI_BURST_SEND;
              end
          end

        WAIT_DTTI :
          begin
            if(DTTI_count == DTTI)
              begin
                next_state = AXI_ERROR_RECIEVE;
              end
          end
        AXI_ERROR_RECIEVE:
          begin
            if(temp_r_last)
              next_state = AXI_READ_COMPLEATE;
          end
        AXI_READ_COMPLEATE:
          begin
            if(err_reg_count >= no_error_reg)begin
              next_state = DMA_WRITE;
            end
            else begin
              next_state = AXI_ERROR_RECIEVE;
            end
          end
        DMA_WRITE:
          begin
            if(DMA_trans_count == 2)
              next_state = REPORT_INTERRUPT;
          end

        REPORT_INTERRUPT:
          begin
            next_state = APB_READ_WRITE;
          end

        default:next_state = IDLE;
      endcase
    end

  always@(*)
    begin
      AGU_axi_rd_addr_inc = 0;
      /* AGU_axi_rd_base_addr = 0 ;
route2axi_wr_addr = 0 ;
route2axi_wr_addr_valid = 0 ;
route2axi_wr_data = 0 ;
route2axi_wr_data_valid = 0 ;
route2sram_addr = 0 ;
route2sram_data_out = 0 ;
route2sram_wr_en = 0 ;
AGU_axi_wr_addr_inc = 0 ;
temp = 0;
CE_interrupt = 0 ;
route2DMA addr = 0 ;
route2DMA data = 0 ;
route2DMA we = 0 ;
route2apb_data_out = 0 ;
route2axi_rd_addr = 0 ;
route2axi_rd_addr_valid = 0 ;
*/
      case(current_state)

        IDLE: begin
          route2sram_wr_en = 0;
          route2sram_addr = {32{1'b0}};
          route2sram_data_out = {32{1'b0}};
          AGU_axi_wr_addr_inc = 0;
          route2axi_wr_addr = {32{1'b0}};
          route2axi_wr_addr_valid = 0;
          route2axi_wr_data = {32{1'b0}};
          route2axi_wr_data_valid = 0;
        end

        APB_READ_WRITE:
          begin
            CE_interrupt = 3'b000;

            route2sram_wr_en = wr_en;
            route2sram_addr = apb2route_addr;
            route2sram_data_out = apb2route_data_in;
            route2apb_data_out = sram2route_data_in;
          end

        WAIT_APB_READ:
          begin
            route2sram_wr_en = wr_en;
            route2sram_addr = apb2route_addr;
            route2sram_data_out = apb2route_data_in;
            route2apb_data_out = sram2route_data_in;
          end

        SRAM_PREP:
          begin
            route2sram_wr_en = 0;
            route2sram_addr = sram_config_base_addr ;
            AGU_axi_wr_addr_inc = 1;
          end

        AXI_BURST_SEND:
          begin
            if(!route2axi_wr_addr_valid )
              begin

                if(!route2axi_wr_addr_valid )
                  begin
                    route2axi_awid = 5673;
                    route2axi_awlen = 7 ;
                    route2axi_awsize = 2 ;
                    route2axi_awburst= 1 ;
                    AGU_axi_wr_addr_inc = 0;
                    route2axi_wr_addr_valid = 1;
                    route2axi_wr_addr = AGU_axi_wr_addr;
                    route2axi_wr_data = sram2route_data_in;
                    route2axi_wr_data_valid = 1;
                    route2sram_wr_en = 0;
                    route2sram_addr = sram_rd_count;
                  end

                else if(route2axi_wr_data_valid && w_ready)
                  begin
                    route2axi_wr_data = sram2route_data_in;
                    route2axi_wr_data_valid = 1;
                    route2sram_addr = sram_rd_count ;
                  end
              end
          end

        AXI_RESP:
          begin
            route2axi_wr_data_valid = 0;
            route2axi_wr_addr_valid = 0;
            if(axi_resp_valid)
              begin
                if(sram_rd_count >= no_config_reg)
                  CE_interrupt [0] = 1;
                else
                  AGU_axi_wr_addr_inc = 1;
              end
            else if (axi2route_rd_data_valid && r_ready && burst_count == 0)
              begin
                route2axi_rd_addr_valid = 0;
                route2sram_wr_en = 0;
                temp = temp_axi_rd_data;
              end
          end
        WAIT_DTTI:
          begin
            CE_interrupt = 'b000;
            AGU_axi_wr_addr_inc = 0;
            if(DTTI_count == DTTI)
              begin
                AGU_axi_rd_addr_inc = 1;
                AGU_axi_rd_base_addr = sm_error_base_adder;
                route2axi_rd_addr_valid = 0;
                trans_e = 0;
                trans_eo = 0;
              end

          end

        AXI_ERROR_RECIEVE: begin
          if(!route2axi_rd_addr_valid && !r_ready)
            begin
              route2axi_arid = 5673;
              route2axi_arlen = 7 ;
              route2axi_arsize = 2 ;
              route2axi_arburst= 1 ;
              route2axi_rd_addr_valid = 1;
              route2axi_rd_addr = AGU_axi_rd_addr;
              route2sram_wr_en = 0;
              AGU_axi_rd_addr_inc = 0;
            end

          else if (temp_axi_rd_valid && r_ready && burst_count >= 2)
            begin
              route2sram_wr_en = 1;
              route2sram_addr = sram_es_addr;
              route2sram_data_out= temp_axi_rd_data;
            end
          else
            begin
              route2sram_addr = 0;
              route2sram_wr_en = 0;
            end

        end

        AXI_READ_COMPLEATE:
          begin
            route2axi_rd_addr_valid = 0;
            route2sram_addr = sram_es_addr - 7;
            route2sram_wr_en = 1;
            route2sram_data_out= temp;

            if(err_reg_count >= no_error_reg)begin
              AGU_axi_rd_addr_inc = 0;
            end
            else begin
              AGU_axi_rd_addr_inc = 1;
              if(e_cnt && eo_cnt)
                begin
                  trans_e = 1;
                  trans_eo = 1;
                end
              else if(e_cnt)
                begin
                  trans_e = 1;
                  trans_eo = 0;
                end
              else if (eo_cnt)
                begin

                  trans_e = 0;
                  trans_eo = 1;
                end

            end
          end

        DMA_WRITE:
          begin
            if(DMA_trans_count == 0)
              begin
                route2DMA_addr = DMA_ADDR ;
                route2DMA_data = sram_Werror_base_addr;
                route2DMA_we = 1;
                route2sram_wr_en = 0;
              end
            else if( DMA_trans_count == 1)
              begin
                route2DMA_addr = DMA_ADDR + 1;
                route2DMA_data = (e_cnt * 8) ;
                route2DMA_we = 1;
              end
          end

        REPORT_INTERRUPT:
          begin
            CE_interrupt[2] = 1;
            route2DMA_we = 0;
            if(e_cnt != 0 )
              CE_interrupt[1] = 1;

          end

        default:begin
          AGU_axi_rd_base_addr = 0 ;
          route2axi_wr_addr = 0 ;
          route2axi_wr_addr_valid = 0 ;
          route2axi_wr_data = 0 ;
          route2axi_wr_data_valid = 0 ;
          route2sram_addr = 0 ;
          route2sram_data_out = 0 ;
          route2sram_wr_en = 0 ;
          AGU_axi_wr_addr_inc = 0 ;
          temp = temp;
          CE_interrupt = 0 ;
          route2DMA_addr = 0 ;
          route2DMA_data = 0 ;
          route2DMA_we = 0 ;
          route2apb_data_out = 0 ;
          route2axi_rd_addr = 0 ;
          route2axi_rd_addr_valid = 0 ;
        end

      endcase
    end

  always@(posedge clk or negedge rst_n)
    begin
      if(!rst_n )
        c_reg_count <= 0;
      else if(current_state == WAIT_DTTI)
        c_reg_count <= 0;
      else begin
        if(current_state == APB_READ_WRITE && route2sram_wr_en == 1)
          c_reg_count <= c_reg_count+1;
        else
          c_reg_count <= c_reg_count;
      end
    end

  always@(posedge clk or negedge rst_n)
    begin
      if(!rst_n)
        sram_rd_count <= 0;
      else begin
        if(current_state == AXI_BURST_SEND && route2axi_wr_data_valid && w_ready)
          sram_rd_count <= sram_rd_count+1;
        else
          sram_rd_count <= sram_rd_count;
      end
    end

  //.axi burst count

  always@(posedge clk or negedge rst_n)
    begin
      if(!rst_n ) begin
        burst_count <= 0;
        temp_axi_rd_valid <= 0;
        temp_r_last <= 0;
      end
      else if (burst_count == 8)
        burst_count <= 0;
      else begin
        if(current_state == AXI_BURST_SEND && route2axi_wr_data_valid && w_ready | |(current_state == AXI_ERROR_RECIEVE && axi2route_rd_data_valid && r_ready) )
          begin
            burst_count <= burst_count+1;
            temp_axi_rd_valid <= axi2route_rd_data_valid;
            temp_r_last <= r_last;
          end
        else begin
          burst_count <= burst_count;
          temp_r_last <= 0 ;
        end
      end
    end

  //.axi burst count

  //.diagnostic test time ineterval.

  always@(posedge clk or negedge rst_n)
    begin
      if(!rst_n )
        DTTI_count <= 0;
      else if (DTTI_count == DTTI)
        DTTI_count <= 0;
      else begin
        if(current_state == WAIT_DTTI)
          DTTI_count <= DTTI_count+1;
      else
        DTTI_count <= DTTI_count;
    end
  end


  //.diagnostic test time ineterval.

  //.. sram addr gen

  always@(posedge clk or negedge rst_n)
    begin
      if(!rst_n) begin
        e_cnt <= 0;
        eo_cnt <= 0;
        sram_es_addr <= 0;
        temp_axi_rd_data <= 0;

      end
      else if(current_state == WAIT_DTTI)
        begin
          e_cnt <= 0;
          e_count_inc <= 0;
          sram_es_addr <= 0;
          sram_error_addr <= sram_Werror_base_addr+1;
          sram_without_error_addr <= sram_WOError_base_addr+1;
        end
      else if(current_state == AXI_ERROR_RECIEVE && axi2route_rd_data_valid && r_ready && burst_count == 1 )
        begin
          if(axi2route_rd_data[7:0] == 'h2)
            begin
              e_count_inc <= 1;
              sram_es_addr <= sram_error_addr + e_count + trans_e;
              temp_axi_rd_data <= axi2route_rd_data;
              e_cnt <= e_cnt +1;
            end
          else if(axi2route_rd_data[7:0] == 'h1)
            begin
              e_count_inc <= 0;
              eo_count_inc <= 1;
              sram_es_addr <= sram_without_error_addr + eo_count + trans_eo ;
              eo_cnt <= eo_cnt + 1;
            end
          else
            begin
              temp_axi_rd_data <= axi2route_rd_data;
              e_count_inc <= 0;
              eo_count_inc <= 0;
            end
        end
      else if((current_state == AXI_ERROR_RECIEVE && axi2route_rd_data_valid && r_ready) && burst_count >= 2)
        begin
          sram_es_addr <= sram_es_addr + 1;
          temp_axi_rd_data <= axi2route_rd_data;
          e_count_inc <= 0;
          eo_count_inc <= 0;

        end
      else
        begin
          temp_axi_rd_data <= axi2route_rd_data;
          e_count_inc <= 0;
          eo_count_inc <= 0;
        end
    end

  always@(posedge clk or negedge rst_n)
    begin
      if(!rst_n )
        e_count <= 0;
      else if(current_state == WAIT_DTTI )
        e_count <= 0;
      else begin
        if(current_state == AXI_ERROR_RECIEVE && axi2route_rd_data_valid && r_ready && e_count_inc)
          e_count <= e_count + 1;
        else if(burst_count > 1 && e_count != 0)
          e_count <= e_count+1;
      end
    end

  always@(posedge clk or negedge rst_n)
    begin
      if(!rst_n )
        eo_count <= 0;
      else if (current_state == WAIT_DTTI )
        eo_count <= 0;
      else begin
        if(current_state == AXI_ERROR_RECIEVE && axi2route_rd_data_valid && r_ready && eo_count_inc)
          eo_count <= eo_count+1;
        else if(burst_count > 1 && eo_count != 0)
          eo_count <= eo_count;
      end
    end

  //........... sram addr gen

  always@(posedge clk or negedge rst_n)
    begin
      if(!rst_n )
        err_reg_count <= 0;
      else if(current_state == WAIT_DTTI)
        err_reg_count <= 0;
      else begin
        if(current_state == AXI_ERROR_RECIEVE && axi2route_rd_data_valid && r_ready)
          err_reg_count <= err_reg_count+1;
        else
          err_reg_count <= err_reg_count;
      end
    end

  reg [31:0] temp_apb_addr;



  //.apb_wait_couter.

  always@(posedge clk or negedge rst_n)
    begin
      if(!rst_n )
        DMA_trans_count <= 0;
      else if (current_state == REPORT_INTERRUPT)
        DMA_trans_count <= 0;
      else begin
        if(current_state == DMA_WRITE)
          DMA_trans_count <= DMA_trans_count+1;
        else
          DMA_trans_count <= DMA_trans_count;
      end
    end

  //... apb_wait_couter ..
  always@(posedge clk or negedge rst_n)
    begin
      if(!rst_n ) begin
        apb_read_wait_cnt <= 0;
        temp_apb_addr <= 0;
      end
      else begin
        if(current_state == WAIT_APB_READ )
          begin
            temp_apb_addr <= apb2route_addr;
            if(temp_apb_addr == apb2route_addr)
              apb_read_wait_cnt <= apb_read_wait_cnt + 1;
            else if(temp_apb_addr != apb2route_addr)
              apb_read_wait_cnt <= 0;
          end
      end
    end

endmodule
