module interrupt_generator(input wire P_clk ,
                           input wire P_rstn ,
                           /////input events from FSMO & FSM1////// // // / / / / / //
                           input wire smu_config_done,
                           input wire smu_er_report_done,
                           input wire SMs_config_done,
                           input wire SMs_report_with_error,
                           input wire SMs_er_report,
                           ///Output from events//
                           output reg [4:0]interrupt_out
                          );
  always@(posedge P_clk)
    begin
      if(!P_rstn)
        begin
          interrupt_out <= 5'h0;
        end
      else
        interrupt_out <= {smu_config_done, smu_er_report_done, SMs_config_done, SMs_report_with_error, SMs_er_report};
    end
endmodule