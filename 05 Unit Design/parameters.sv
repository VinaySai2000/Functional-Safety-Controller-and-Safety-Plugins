parameter APB_DATA_WIDTH=32;
parameter APB_ADDR_WIDTH=32;
parameter DATA_IN_WIDTH=32;
parameter DATA_OUT_WIDTH=32;
parameter ADDRESS_WIDTH=32;
parameter NO_REG =8;
parameter NO_reg=8;
parameter NUM_BANKS=4;

parameter NO_SMU_SMs=4;
parameter DATA_WIDTH=32;
parameter C_USED_REG=3;
parameter R_USED_REG=4;
parameter counter_width=5;

parameter no_of_apb_slave = 2;

//parameter AXI_ADDR_WIDTH=64;
//parameter AXI_DATA_WIDTH=64;
parameter id_width = 4;

parameter AXI_SIZE_WIDTH=3;
parameter AXI_STROBE_WIDTH=4;
parameter PROT_WIDTH = 3;

parameter APB_STROBE_WIDTH= 4;

parameter mem_range1_sa='d512;
parameter mem_range1_ea='d1200;
parameter mem_range2_sa='d1211;
parameter mem_range2_ea='d1536;

parameter SRAM_WIDTH = 32 ;
parameter SRAM_DEPTH = 1024 ;

parameter PADDR_WIDTH = APB_ADDR_WIDTH ;
parameter PDATA_WIDTH = APB_DATA_WIDTH ;
parameter no_config_reg = 'd16;
parameter no_error_reg = 'd16;

parameter thresh_apb_wait = 10;

parameter SMU_ADDR_WIDTH = 32 ;
parameter SMU_DATA_WIDTH = 32 ;

parameter sram_config_base_addr = 0;
parameter sram_WOError_base_addr = sram_config_base_addr + 'd256;
parameter sram_Werror_base_addr = sram_WOError_base_addr + 'd256;

parameter DMA_ADDR = 'h10000;

parameter sm_config_base_addr = 32'h80000;
parameter sm_error_base_adder = 32'h80008;

parameter DTTI = 'h10;

parameter AXI_ID_WIDTH=8;
parameter AXI_ADDR_WIDTH=64;
parameter AXI_LEN_WIDTH=8;
//parameter AXI_SIZE_WIDTH=3;

parameter AXI_DATA_WIDTH=64;
//parameter AXI_STROBE_WIDTH=4;///done checking///

parameter AXI_RESP_WIDTH=2;