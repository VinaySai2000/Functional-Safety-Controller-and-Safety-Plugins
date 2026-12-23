module smu_sm_mux (input wire [$clog2(NO_SMU_SMs) -1:0] er_sel_line,//sel line to select the SM
                   /// SM TO MUX /
                   input wire sm2mux_req[0:NO_SMU_SMs-1],//csr_fsm is requesting to SM via MUX//output from csrfsm
                   output reg mux2sm_ack[0:NO_SMU_SMs-1],
                   // input wire[DATA_IN_WIDTH-1:0] sm2mux_data[0:NO_REG-1] [0:NO_SMU_SMs-1],
                   input wire[DATA_IN_WIDTH-1:0] sm2mux_data[0:NO_SMU_SMs-1] [0:NO_REG-1],
                   input wire sm2mux_data_vld[0:NO_SMU_SMs-1],
                   input wire sm2mux_report_ack[0:NO_SMU_SMs-1],

                   output reg mux2fsm_req,
                   input wire fsm2mux_ack,
                   output reg [DATA_IN_WIDTH-1:0] mux2fsm_data[0:NO_REG-1],
                   output reg mux2fsm_data_vld,
                   output reg mux2fsm_report_ack
                  );
  integer i;
  always_comb
    begin
      mux2fsm_req=1'b0;
      mux2fsm_data_vld=1'b0;
      mux2fsm_report_ack=1'b0;
      for(integer i=0 ;i< NO_SMU_SMs ; i = i+1)
        begin
          mux2sm_ack[i]=1'b0;

        end

      mux2sm_ack[er_sel_line]=fsm2mux_ack;
      mux2fsm_req=sm2mux_req[er_sel_line];
      mux2fsm_data=sm2mux_data[er_sel_line];
      mux2fsm_data_vld=sm2mux_data_vld[er_sel_line];
      mux2fsm_report_ack=sm2mux_report_ack[er_sel_line];
    end

endmodule