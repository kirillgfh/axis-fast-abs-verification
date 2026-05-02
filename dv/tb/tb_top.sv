`timescale 1ns/1ps

import axi_agent_pkg::*;
import axi_env_pkg::*;

module tb_top;

  localparam int DATA_W = 32;
  localparam int TID_W  = DATA_W/8;

  logic clk;

  initial begin
    clk = 0;
    forever #5 clk = ~clk;
  end

  initial begin
    ss_if.aresetn = 1'b0;
    sm_if.aresetn = 1'b0;
    repeat (5) @(posedge clk);
    ss_if.aresetn = 1'b1;
    sm_if.aresetn = 1'b1;
  end

  // AXI interfaces
  axi_stream_if #(DATA_W, TID_W) ss_if(clk);
  axi_stream_if #(DATA_W, TID_W) sm_if(clk);



  // --------------------
  // DUT
  // --------------------
  axi_s_fast_abs #(
    .S_TDATA_WIDTH (DATA_W),
    .M_TDATA_WIDTH (DATA_W),
    .TID_WIDTH     (TID_W),
    .PLATFORM      ("GENERIC")
  ) dut (
    .ss_clk_i       (clk),
    .ss_aresetn_i   (ss_if.aresetn),
    .ss_tvalid_i    (ss_if.tvalid),
    .ss_tlast_i     (ss_if.tlast),
    .ss_tid_i       (ss_if.tid),
    .ss_tdata_re_i  (ss_if.tdata_re),
    .ss_tdata_im_i  (ss_if.tdata_im),
    .ss_tready_o    (ss_if.tready),

    .sm_clk_o       (),
    .sm_aresetn_o   (),
    .sm_tvalid_o    (sm_if.tvalid),
    .sm_tlast_o     (sm_if.tlast),
    .sm_tid_o       (sm_if.tid),
    .sm_tdata_o     (sm_if.tdata),
    .sm_tready_i    (sm_if.tready)
  );

  bind axi_s_fast_abs axi_s_fast_abs_sva sva_cov (
    .ss_clk_i,
    .ss_aresetn_i,
    .ss_tvalid_i,
    .ss_tready_o,
    .ss_tlast_i,
    .sm_tvalid_o,
    .sm_tready_i
  );

  // --------------------
  // Environment 
  // --------------------
  axi_test test;

  initial begin
    test = new();
    test.ss_drv_vif = ss_if;
    test.ss_mon_vif = ss_if;
    test.sm_mon_vif = sm_if;
    test.run();

    $display("=== TEST FINISHED ===");
    $finish;
  end

endmodule
