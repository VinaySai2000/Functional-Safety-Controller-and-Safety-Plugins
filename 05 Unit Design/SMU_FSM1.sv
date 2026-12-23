module smu_fsm0 (input wire P_clk,
                 input wire P_rstn,
                 ///FSM fetcing CR Data from CSR///
                 input start_wl,
                 output reg fsm2csr_wr_en,
                 output reg [ADDRESS_WIDTH-1:0] fsm2csr_address,
                 output reg fsm2csr_address_vld,
                 input wire [DATA_IN_WIDTH-1:0] csr2fsm_data ,
                 input wire csr2fsm_data_valid,
                 ///FSM sending CR to respective SM//
                 output reg [$clog2(NO_SMU_SMs) -1:0] sm_sel_line,
                 output reg fsm2sm_req,
                 input wire sm2fsm_ack,// sm is readyy to take data
                 output reg [DATA_OUT_WIDTH-1:0] fsm2sm_data[0:NO_REG-1],
                 output reg fsm2sm_data_vld,
                 input wire config_ack,//ack from sm that , the sm received 8 registers of data
                 output reg smu_config_done, //interrupt1(configuation to internal SMs is completed)
                 ///FSM fetcing ER Data from SMs//
                 input wire sm2csr_req,
                 output reg fsm2sm_ack,
                 input wire [DATA_IN_WIDTH-1:0] sm2fsm_data[0:NO_REG-1],
                 input wire sm2fsm_data_vld,
                 input wire single_sm_sr_ack, //csr to fsm so that fsm will go to fetch other SMs ER data
                 //one sm error reporting data is given to smu_csr
                 output reg report_ack,
                 ///FSM sending ER to CSR/
                 output reg [DATA_IN_WIDTH-1:0] fsm2csr_data ,
                 output reg fsm2csr_data_valid ,
                 output reg smu_er_report_done ///interrupt2
                );


  parameter IDLE = 15'b000000000000001; // 1 / 0x001
  parameter CR_ADD_GEN = 15'b0000_0000_0000_010; // 2 / 0x002
  parameter ER_ADD_GEN = 15'b0000_0000_0000_100; // 4 / 0x004
  parameter ER_DATA_FETCH = 15'b0000_0000_0001_000; // 8 / 0x008
  parameter CR_DATA_FETCH = 15'b0000_0000_0010_000; // 16 / 0x010
  parameter GEN_SEL = 15'b0000_0000_0100_000; // 32 / 0x020
  parameter SINGLE_ACK = 15'b0000_0000_1000_000; // 64 / 0x040
  parameter REQ_SM = 15'b0000_0001_0000_000; // 128 / 0x080
  parameter SM_ACK = 15'b0000_0010_0000_000; // 256 / 0x100
  parameter SEND_DATA_SM = 15'b0000_0100_0000_000; // 512 / 0x200
  parameter RECEIVE_DATA = 15'b0000_1000_0000_000; // 1024 / 0x400
  parameter CONFIG_ACK = 15'b0001_0000_0000_000; // 2048 / 0x800
  parameter REPORT_ACK = 15'b0010_0000_0000_000; // 4096 / 0x1000
  parameter CR_INT_GEN = 15'b0100_0000_0000_000;// 8192 / 0x2000
  parameter ER_INT_GEN = 15'b1000_0000_0000_000; // 16384 / 0x4000
  parameter Default = 15'b1000_0000_0000_001; // 16385 / 0x4001

  integer i;
  reg [14:0]state;
  reg [DATA_WIDTH-1:0] CR [0:NO_REG-1];
  reg [DATA_WIDTH-1:0] ER [0:NO_REG-1];
  reg [ADDRESS_WIDTH-1:0] CR_BASE_ADDR [NUM_BANKS-1:0] = {32'h00080030,32'h00080020, 32'h00080010, 32'h00080000};
  reg [ADDRESS_WIDTH-1:0] ER_BASE_ADDR [NUM_BANKS-1:0] = {32'h00080038,32'h00080028, 32'h00080018, 32'h00080008};
  reg [$clog2(NO_SMU_SMs) : 0] SM_COUNT;
  reg [$clog2(NO_REG):0] REG_COUNT;

  always@(posedge P_clk)
    begin
      if (!P_rstn)
        begin
          fsm2csr_address <= {ADDRESS_WIDTH{1'b0}};
          fsm2csr_address_vld <= 1'b0;
          fsm2sm_req <= 1'b0;
          sm_sel_line <= 'b0;
          // fsm2sm_data <= {DATA_OUT_WIDTH{1'b0}};
          fsm2sm_data_vld <= 1'b0;

          fsm2sm_ack <= 1'b0;
          smu_er_report_done <= 1'b0;
          smu_config_done <= 1'b0;
          report_ack <= 1'b0;
          fsm2csr_data_valid <= 1'b0;
          fsm2csr_data <= {DATA_OUT_WIDTH{1'b0}};
          SM_COUNT <= {$clog2(NO_SMU_SMs){1'b0}};
          REG_COUNT <= {$clog2(NO_REG){1'b0}};
          state <= IDLE;

        end
      else
        begin
          case(state)
            IDLE: begin
              if(sm2csr_req)
                begin
                  fsm2sm_ack <= 1'b1;
                  state <= RECEIVE_DATA;
                end
              else if(start_wl)
                state <= CR_ADD_GEN;
              else
                state <= IDLE;
            end
            CR_ADD_GEN:begin
              if(SM_COUNT>NO_SMU_SMs)
                begin
                  state <= CR_INT_GEN;
                  SM_COUNT <= 0;
                  REG_COUNT <= 0;
                end

              else if(REG_COUNT>7)
                begin
                  SM_COUNT <= SM_COUNT+1;
                  REG_COUNT <= 0;
                  state <= GEN_SEL;
                end
              else
                begin
                  fsm2csr_address <= CR_BASE_ADDR[SM_COUNT]+REG_COUNT;
                  fsm2csr_address_vld <= 1'b1;
                  fsm2csr_wr_en <= 1'b0;
                  REG_COUNT <= REG_COUNT+1;
                  state <= CR_DATA_FETCH;
                end
            end
            ER_ADD_GEN:begin
              if(SM_COUNT>NO_SMU_SMs)
                begin
                  state <= ER_INT_GEN;//all sms error reporting data is given to smu_csr
                  SM_COUNT <= 0;
                  REG_COUNT <= 0;
                end
              else if(REG_COUNT>6)
                begin
                  SM_COUNT <= SM_COUNT+1;
                  REG_COUNT <= 0;
                  state<= SINGLE_ACK;//one sm error reporting data is given to smu_csr
                end
              else
                begin
                  fsm2csr_address <= ER_BASE_ADDR[SM_COUNT]+REG_COUNT;
                  fsm2csr_address_vld <= 1'b1;
                  fsm2csr_wr_en <= 1'b1;
                  REG_COUNT <= REG_COUNT+1;
                  state <= ER_DATA_FETCH;
                end
            end
            ER_DATA_FETCH: begin
              begin
                fsm2csr_data <= ER[REG_COUNT-1];
                fsm2csr_data_valid <= 1'b1;
                state <= ER_ADD_GEN;
              end
            end
            CR_DATA_FETCH:
              begin
                if(csr2fsm_data_valid)
                  begin
                    CR[REG_COUNT-2] <= csr2fsm_data;
                    state <= CR_ADD_GEN;
                  end
                fsm2csr_address <= {ADDRESS_WIDTH{1'b0}};
                fsm2csr_address_vld <= 1'b0;

              end

            GEN_SEL:begin
              sm_sel_line <= SM_COUNT-1'b1;
              state <= REQ_SM;
            end
            SINGLE_ACK:begin
              if(single_sm_sr_ack) //one sm error reporting data is ackno taken from smu_csr
                state <= IDLE;
            end
            REQ_SM:begin
              fsm2sm_req <= 1;
              state <= SM_ACK;
            end
            SM_ACK:begin
              if(sm2fsm_ack)
                fsm2sm_req <= 0;
              state <= SEND_DATA_SM;
            end
            SEND_DATA_SM:begin
              for(i=0;i<8;i++)
                fsm2sm_data[i] <= CR[i];
              fsm2sm_data_vld <= 1'b1;
              //$display("Write to CR[%0h] at address 0x%0h: Data = 0x%0h", CR[i],i, fsm2sm_data);
              state <= CONFIG_ACK;
            end
            RECEIVE_DATA:begin
              if(sm2fsm_data_vld)
                begin
                  for(i=0;i<8;i++)
                    ER[i] <= sm2fsm_data[i];
                  state <= REPORT_ACK;
                end
              else
                begin
                  state <= RECEIVE_DATA;
                end
            end
            CONFIG_ACK:begin
              if(config_ack)
                begin
                  state <= CR_ADD_GEN;
                end
            end
            REPORT_ACK:begin
              report_ack <= 1;
              state <= ER_ADD_GEN;
            end

            CR_INT_GEN:begin
              smu_config_done <= 1'b1;
              state <= IDLE;
            end
            ER_INT_GEN:begin
              smu_er_report_done <= 1'b1;
              state <= IDLE;
            end

            Default:begin
              state <= IDLE;
            end
          endcase
        end
    end
endmodule

