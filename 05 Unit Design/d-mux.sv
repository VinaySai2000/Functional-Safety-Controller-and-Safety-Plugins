module smu_sm_dmux (input wire [$clog2(NO_SMU_SMs) - 1:0] sm_sel_line, //sel line to select the SM
                    ////FSM TO MUX / / / / / /
                    input wire fsm2mux_req,//csr_fsm is requesting to SM via MUX//output from csrfsm
                    output reg mux2fsm_ack,
                    input wire[DATA_IN_WIDTH-1:0] fsm2mux_data[0:NO_REG-1],
                    input wire fsm2mux_data_vld,
                    output reg mux2fsm_config_ack,
                    //MUX TO SMs///
                    output reg mux2sm_req[0:NO_SMU_SMs-1],
                    input wire sm2mux_ack[0:NO_SMU_SMs-1],
                    //output reg [DATA_IN_WIDTH-1:0] mux2sm_data[0:NO_REG-1][0:NO_SMU_SMs-1],
                    output reg [DATA_IN_WIDTH-1:0] mux2sm_data [0:NO_SMU_SMs-1][0:NO_REG-1],
                    output reg mux2sm_data_vld[0:NO_SMU_SMs-1],
                    input wire sm2mux_config_ack[0:NO_SMU_SMs-1]

                   );

  integer i, j;
  always_comb begin
    // Clear all outputs first
    mux2fsm_ack=1'b0;
    mux2fsm_config_ack=1'b0;
    for (i = 0; i < NO_SMU_SMs ; i = i + 1)
      begin

        mux2sm_data_vld[i]=1'b0;
        mux2sm_req [i] = 1'b0 ;
        for(j=0; j < NO_REG ; j = j + 1)
          begin
            mux2sm_data [i][j] = 'd0;
          end
      end

    // Set the selected output
    mux2fsm_ack=1'b1;
    mux2fsm_config_ack=1'b1;
    //mux2fsm_ack=sm2mux_ack[sm_sel_line];
    // mux2fsm_config_ack=sm2mux_config_ack[sm_sel_line];
    mux2sm_req[sm_sel_line] = fsm2mux_req;
    mux2sm_data[sm_sel_line]=fsm2mux_data;
    mux2sm_data_vld[sm_sel_line]=fsm2mux_data_vld ? 1 : 0;

  end

endmodule