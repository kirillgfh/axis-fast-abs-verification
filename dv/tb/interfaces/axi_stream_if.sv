interface axi_stream_if #(int DATA_W = 32, int TID_W = 4)(
    input logic clk
  );
  logic aresetn;
  logic tvalid;
  logic tready;
  logic tlast;
  logic [TID_W-1:0] tid;
  logic signed [DATA_W-1:0] tdata_re;
  logic signed [DATA_W-1:0] tdata_im;
  logic [DATA_W-1:0] tdata;

  task automatic pulse_reset(input int unsigned rst_cycles = 1);
    aresetn <= 1'b0;
    repeat (rst_cycles) 
      @(posedge clk);
    aresetn <= 1'b1;
  endtask

endinterface
