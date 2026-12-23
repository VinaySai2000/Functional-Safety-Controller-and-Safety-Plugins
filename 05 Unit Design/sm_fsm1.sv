module fm_fsm1(input  wire        clk,
               input  wire        rst_n,
               input  wire        cu2sm_req,
               output reg         sm2cu_ack,
               input  wire [DATA_WIDTH-1:0] cu2sm_data[0:NO_REG-1],
               input  wire        cu2sm_data_vld,
               output reg         config_ack,
               output reg        sm2cu_req,
               input wire        cu2sm_ack,
               output reg  [DATA_WIDTH-1:0] sm2cu_data[0:NO_REG-1],
               output  reg        sm2cu_data_vld,
               input wire       report_ack,
               output reg  [DATA_WIDTH-1:0] sm_config_data[0:C_USED_REG-1],
               output reg        config_done,
               input  wire  [DATA_WIDTH-1:0] er_data_out[0:R_USED_REG-1],
               input  wire        err_valid,
               output reg [$clog2(NO_SMU_SMs)-1:0] er_sel_line
              ); 
  parameter IDLE  =9'b0_0000_0001;//1
  parameter S_ACK_1 =9'b0_0000_0010;//2
  parameter R_DATA_ACCESS =9'b0_0000_0100;//4
  parameter STORE_CR=9'b0_0000_1000;//8
  parameter S_ACK_2 =9'b0_0001_0000;//16
  parameter S_IN_ACCESS=9'b0_0010_0000;//32
  parameter R_IN_ACCESS=9'b0_0100_0000;//64
  parameter REQ=9'b0_1000_0000;//128
  parameter S_DATA_ACCESS=9'b1_0000_0000;//256
  integer i;
  reg [8:0]state;
  reg [DATA_WIDTH-1:0] CR [0:NO_REG-1];
  reg [DATA_WIDTH-1:0] ER [0:NO_REG-1];
  always@(posedge clk) 
    begin
      er_sel_line<=0;
    end
  always @(posedge clk or negedge rst_n)
    begin
      if (!rst_n) 
        begin
          for (i = 0; i < 8; i = i + 1)
            begin
              sm2cu_data[i]<= 32'b0;
              sm_config_data[i]<= 32'b0;
              CR[i]<= 32'b0;
              ER[i]<= 32'b0;
            end
          sm2cu_ack<=1'b0;
          config_ack<=1'b0;
          sm2cu_req<=1'b0;
          sm2cu_data_vld<=1'b0;
          config_done<=1'b0;
          state<=IDLE;
        end
      else
        case(state)
          IDLE: 			begin
            if(cu2sm_req)
              state<=S_ACK_1;
            else
              state<=IDLE;
          end
          S_ACK_1:		begin
            sm2cu_ack<=1'b1;
            state<=R_DATA_ACCESS;
          end
          R_DATA_ACCESS:	begin
            sm2cu_ack<=1'b0;
            if(cu2sm_data_vld)
              state<=STORE_CR;
            else
              state<=R_DATA_ACCESS;
          end
          STORE_CR:begin
            for (i = 0; i < 8; i = i + 1)
              begin
                CR[i] <=cu2sm_data[i];
                // $display("Configuration");
              end
            state<=S_ACK_2;
          end
          S_ACK_2:	   begin
            config_ack<=1'b1;
            state<=S_IN_ACCESS;
          end
          S_IN_ACCESS:	begin
            for (i = 0; i < C_USED_REG; i = i + 1)
              begin
                sm_config_data[i]<= CR[i]; 
              end
            config_done<=1'b1;
            state<=R_IN_ACCESS;
          end
          R_IN_ACCESS:begin
            config_done<=1'b0;
            //if(!err_valid)
            begin
              config_done<=1'b0;
              state<=REQ;
              // for (i = 0; i < R_USED_REG; i = i + 1)
              for (i = 0; i < 8; i = i + 1)
                begin
                  //   ER[i] <=er_data_out[i];
                  ER[i]<=1'b1;
                end
            end
            //                       					else
            //                                           begin
            //                                               state<=R_IN_ACCESS;  
            //                                           end

          end
          REQ:		begin
            sm2cu_req<=1;
            state<=S_DATA_ACCESS;
          end
          S_DATA_ACCESS:
            begin
              if(cu2sm_ack)
                begin
                  for (i = 0; i < 8; i = i + 1)
                    begin
                      sm2cu_data[i]<= ER[i]; 
                    end
                  sm2cu_data_vld<=1'b1;
                  sm2cu_req<=0;
                end
              else if(report_ack)
                state<=IDLE;  
              else
                state<=S_DATA_ACCESS;    
            end
        endcase
    end
endmodule