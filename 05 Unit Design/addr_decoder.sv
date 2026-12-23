module addr_decoder (clk,
                     rstn,
                     addr_in,
                     slave_sel
                    );

  input clk, rstn;
  input [PADDR_WIDTH-1:0] addr_in;
  output reg [no_of_apb_slave-1:0] slave_sel ;

  always@(posedge clk or negedge rstn)
    begin
      if(!rstn) begin
        slave_sel <= 0;
      end
      else begin
        slave_sel <= (addr_in >= mem_range1_sa && addr_in < mem_range1_ea + 1) ? 2'b01 : (addr_in >= mem_range2_sa && addr_in < mem_range2_ea +1) ? 2'b10:2'b00;
      end
    end
endmodule

