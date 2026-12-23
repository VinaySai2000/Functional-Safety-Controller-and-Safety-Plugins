module initial_sel_mux(apb2sc_wr_en,
                       apb2sc_address,
                       apb2sc_data,
                       sc2apb_er_data,
                       apb2cu_en,
                       apb2cu_addr,
                       apb2cu_data_in,
                       cu2apb_data_out
                      );

  input apb2sc_wr_en;
  input [APB_ADDR_WIDTH-1:0] apb2sc_address;
  input [APB_DATA_WIDTH-1:0] apb2sc_data;
  output [APB_DATA_WIDTH-1:0] sc2apb_er_data;

  output reg apb2cu_en [0:1];
  output reg [APB_ADDR_WIDTH-1:0] apb2cu_addr[0:1];
  output reg[APB_DATA_WIDTH-1:0] apb2cu_data_in[0:1];
  input [APB_DATA_WIDTH-1:0] cu2apb_data_out [0:1];

  always@(*)
    begin
      if(apb2sc_address <= 'd1024)
        begin
          apb2cu_en[0] = apb2sc_wr_en;
          apb2cu_addr [0] = apb2sc_address;
          apb2cu_data_in [0] = apb2sc_data;
        end
      else
        begin
          apb2cu_en[1] = apb2sc_wr_en;
          apb2cu_addr [1] = apb2sc_address;
          apb2cu_data_in [1] = apb2sc_data;
        end
    end

  assign sc2apb_er_data = (apb2sc_address < 1024) ? cu2apb_data_out[0] : cu2apb_data_out[1];

endmodule