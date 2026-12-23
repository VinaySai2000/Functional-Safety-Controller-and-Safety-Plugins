// Design : Single-Port Block RAM No-Change Mode
// filename : sram.sv
// module name : sp_sram with resettable data out
// Author :
// Role :
// Company : AISEMI PVT LTD

module sp_sram #(parameter SRAM_WIDTH =32,
                 parameter SRAM_DEPTH = 256) (clk,
                                              rst_n,
                                              we,
                                              addr,
                                              di,
                                              dout
                                             );

  input clk ;
  input rst_n ;
  input we ;
  input [SRAM_WIDTH-1:0] addr ;
  input [SRAM_WIDTH-1:0] di ;
  output [SRAM_WIDTH-1:0] dout ;

  reg [SRAM_WIDTH-1:0] RAM [0:SRAM_DEPTH-1];

  always @(posedge clk or negedge rst_n)
    begin
      if(!rst_n) begin
        for(int i = 0 ; i < SRAM_DEPTH ; i = i+1)
          RAM[i] <= 0;
      end
      else if (we)
        RAM[addr] <= di;
    end

  assign dout = RAM[addr];

endmodule