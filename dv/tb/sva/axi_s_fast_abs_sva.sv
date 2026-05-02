module axi_s_fast_abs_sva (
  input logic ss_clk_i,
  input logic ss_aresetn_i,
  input logic ss_tvalid_i,
  input logic ss_tready_o,
  input logic ss_tlast_i,
  input logic sm_tvalid_o,
  input logic sm_tready_i
);

  cp_packet_len4: cover property (
    @(posedge ss_clk_i) disable iff (!ss_aresetn_i)
      (ss_tvalid_i && ss_tready_o && (ss_tlast_i == 1'b0))
      ##[1:$] (ss_tvalid_i && ss_tready_o && (ss_tlast_i == 1'b0))
      ##[1:$] (ss_tvalid_i && ss_tready_o && (ss_tlast_i == 1'b0))
      ##[1:$] (ss_tvalid_i && ss_tready_o && (ss_tlast_i == 1'b1))
  );

  cp_reset: cover property (
    @(posedge ss_clk_i) $fell(ss_aresetn_i)
  );

  cp_reset_recovery: cover property (
    @(posedge ss_clk_i) 
      !ss_aresetn_i ##[1:$] $rose(ss_aresetn_i)
  );

  cp_reset_during_activity: cover property (
    @(posedge ss_clk_i)
      ss_tvalid_i ##[0:5] $fell(ss_aresetn_i)
  );

  cp_handshake_after_reset: cover property (
    @(posedge ss_clk_i)
      $rose(ss_aresetn_i) ##[1:$] (sm_tvalid_o && sm_tready_i)
  );

endmodule
