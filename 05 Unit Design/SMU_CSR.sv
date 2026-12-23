module SMU_CSR (P_clk,
                P_rstn,
                apb2csr_wr_en,
                apb2csr_address,
                apb2csr_data,
                csr2apb_er_data,
                fsm2csr_wr_en,
                csr_address_valid,
                csr_address_in ,
                csr_data_out,
                csr_data_out_valid,
                csr_data_in,
                csr_data_in_valid,
                start_wl,
                single_sm_sr_ack,
                route2DMA_addr,
                route2DMA_data,
                route2DMA_we
               );
  /////////////apb-banks///
  input wire P_clk;
  input wire P_rstn;
  input wire apb2csr_wr_en;
  input wire [APB_ADDR_WIDTH-1:0] apb2csr_address;
  input wire [APB_DATA_WIDTH-1:0] apb2csr_data;
  output reg [APB_DATA_WIDTH-1:0] csr2apb_er_data;
  ////banks-main fsm/ /////// / ///
  output reg [DATA_OUT_WIDTH-1:0]csr_data_out;
  output reg csr_data_out_valid;
  input wire [DATA_IN_WIDTH-1:0]csr_data_in;
  input wire csr_data_in_valid;
  input wire [ADDRESS_WIDTH-1:0]csr_address_in;
  input wire csr_address_valid;
  input wire fsm2csr_wr_en;
  output reg start_wl;
  output reg single_sm_sr_ack;

  input [ADDRESS_WIDTH-1:0] route2DMA_addr ;
  input [APB_DATA_WIDTH-1:0] route2DMA_data ;
  input route2DMA_we ;

  ///internal registers///////////// / / ///
  reg [APB_DATA_WIDTH-1:0] CR_REG [0:NUM_BANKS-1] [0:NO_reg-1];
  reg [APB_DATA_WIDTH-1:0] ER_REG [0:NUM_BANKS-1] [0:NO_reg-1];
  reg [ADDRESS_WIDTH-1:0] CR_BASE_ADDR [NUM_BANKS-1:0] = {32'h00080030,32'h00080020,32'h00080010, 32'h00080000};
  reg [ADDRESS_WIDTH-1:0] ER_BASE_ADDR [NUM_BANKS-1:0] = {32'h00080038,32'h00080028, 32'h00080018, 32'h00080008};

  // reg [ADDRESS_WIDTH-1:0] CR_BASE_ADDR= 32'h00080000;
  // reg [ADDRESS_WIDTH-1:0] ER_BASE_ADDR= 32'h00080008;
  reg [counter_width:0]counter;
  reg [APB_DATA_WIDTH-1:0]DMA_reg[DMA_ADDR:DMA_ADDR+1];

  always @(posedge P_clk)
    begin
      if (!P_rstn)
        begin
          integer i;
          for(i = DMA_ADDR ;i < DMA_ADDR+2 ; i++)
            DMA_reg[i] <= 0;
        end
      else if(route2DMA_we)
        begin
          DMA_reg[route2DMA_addr] <= route2DMA_data;
        end
    end

  always @(posedge P_clk)
    begin
      if (!P_rstn)
        begin
          counter <= 0;
          start_wl <= 0;
        end
      else
        begin

          if(counter == NUM_BANKS*NO_reg)
            start_wl <= 1;
          else
            counter <= counter+1;
        end
    end

  /////////////apb-banks (write and read/ / / //
  always @(posedge P_clk)
    begin
      if (!P_rstn)
        begin
          integer i, j;
          for (i = 0; i < NUM_BANKS; i = i + 1)
            for (j = 0; j < NO_reg; j = j + 1)
              begin
                CR_REG[i][j] <= 32'b0;
              end
        end
      else if (apb2csr_wr_en)
        begin
          integer i, j;
          for (i = 0; i < NUM_BANKS; i = i + 1)
            for (j = 0; j < NO_reg; j = j + 1)
              begin
                if (apb2csr_address == (CR_BASE_ADDR[i] + (j)))
                  begin
                    CR_REG[i][j] <= apb2csr_data;
                    //$display("Write to CR_REG[%0d] [%0d] at address 0x%0h: Data = 0x%0h", i, j, apb2csr_address, apb2csr_data);
                  end
              end
        end
      else if (!apb2csr_wr_en)
        begin
          integer k, l;
          for (k = 0; k < NUM_BANKS; k = k + 1)
            begin
              for (l = 0; l < NO_reg; l = l + 1)
                begin
                  if (apb2csr_address == (CR_BASE_ADDR[k] + (l)))
                    begin
                      csr2apb_er_data <= CR_REG[k] [l];
                    end
                  if (apb2csr_address == (ER_BASE_ADDR[k] + (l)))
                    begin
                      csr2apb_er_data <= ER_REG[k] [l];
                    end

                end
            end
          if(apb2csr_address >= DMA_ADDR && apb2csr_address < DMA_ADDR + 2)
            begin
              csr2apb_er_data <= DMA_reg[apb2csr_address];
            end
        end

    end

  always @(posedge P_clk)
    begin
      if (!P_rstn)
        begin
          integer i, j;
          for (i = 0; i < NUM_BANKS; i = i + 1)
            for (j = 0; j < NO_reg; j = j + 1)
              begin
                ER_REG[i][j] <= 32'b0;
              end
          csr_data_out <= 32'b0;
          csr_data_out_valid <= 1'b0;
        end

      else if (fsm2csr_wr_en && csr_address_valid && csr_data_in_valid)
        begin
          integer i, j;
          for (i = 0; i < NUM_BANKS; i = i + 1)
            for (j = 0; j < NO_reg; j = j + 1)
              begin
                if (csr_address_in == (ER_BASE_ADDR[i] + (j)))
                  begin
                    ER_REG[i][j] <= csr_data_in ;
                    //$display("Write to ER_REG[%0d] [%0d] at address 0x%0h: Data = 0x%0h", i, j, csr_address_in, csr_data_in);
                  end
              end
        end

      else if (!fsm2csr_wr_en && csr_address_valid)
        begin
          integer i, j;
          for (i= 0; i < NUM_BANKS; i = i + 1)
            for (j = 0; j < NO_reg; j = j + 1)
              if (csr_address_in == (CR_BASE_ADDR[i] + (j)))
                begin
                  csr_data_out <= CR_REG[i][j];
                  csr_data_out_valid <= 1'b1;
                end
        end

    end

endmodule