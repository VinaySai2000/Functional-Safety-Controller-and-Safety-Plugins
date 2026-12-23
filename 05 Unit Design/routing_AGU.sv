// Design : AGU-address generation unit
// filename : AGU. sv
// module name :
// Author :
// Role :
// Company : AISEMI PVT LTD

module AGU #(parameter ADDR_WIDTH = 32,
             parameter BUFFER_SIZE = 8) (clk,
                                         rst_n,
                                         // base_addr,
                                         axi_wr_addr_inc,
                                         axi_rd_addr_inc,
                                         axi_rd_base_addr,
                                         axi_wr_addr,
                                         axi_rd_addr
                                        );
  input clk;
  input rst_n;
  // input [ADDR_WIDTH-1:0] base_addr;
  input axi_wr_addr_inc;
  input axi_rd_addr_inc;
  input [ADDR_WIDTH-1:0] axi_rd_base_addr;
  output reg [ADDR_WIDTH-1:0] axi_wr_addr;
  output reg [ADDR_WIDTH-1:0] axi_rd_addr;

  // reg [ADDR_WIDTH-1:0] c_base_addr, E_base_addr;
  integer R_count;

  always @(posedge clk or negedge rst_n)
    begin
      if(!rst_n)
        begin
          axi_rd_addr <= 0;
          R_count <= 0;
          axi_wr_addr <= 0;
          // E_base_addr <= 0;
        end

      else if(R_count == ( no_error_reg + 1)/8)
        begin
          axi_rd_addr <= 0;
          R_count <= 0;
          axi_wr_addr <= 0;
          // E base_addr <= 0;
        end

      else if(axi_rd_addr_inc)
        begin
          if(R_count == 0)
            begin
              R_count <= R_count + 1 ;
              axi_rd_addr <= axi_rd_base_addr ;
              // E_base_addr <= axi_rd_base_addr ;
            end
          else
            begin
              R_count <= R_count+ 1;
              axi_rd_addr <= axi_rd_addr+'d16;
            end
          // if((axi_rd_addr + R_count ) == ( E_base_addr + 'd8)) begin
          // R count <= R_count+ 1;
          // axi_rd_addr <= axi_rd_addr+'d16;
          // end
        end

      else if(axi_wr_addr_inc)
        begin
          if(R_count == 0)
            begin
              R_count <= R_count + 1 ;
              axi_wr_addr <= sm_config_base_addr;
            end
          else
            begin
              R_count <= R_count+ 1;
              axi_wr_addr <= axi_wr_addr+'d16;
            end
        end
    end


endmodule