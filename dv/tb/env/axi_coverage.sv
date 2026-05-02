class bit_cov;
  covergroup bit_cg with function sample(bit val);
    cp: coverpoint val {
      bins zero = {0};
      bins one  = {1};
    }
  endgroup

  function new();
    bit_cg = new();
  endfunction
endclass

class axi_coverage;
  virtual axi_stream_if ss_vif;
  virtual axi_stream_if sm_vif;

  bit_cov re_bit_cov[32];
  bit_cov im_bit_cov[32];

  int in_handshake_count;
  int out_handshake_count;

  covergroup aresetn_cg with function sample(
      logic aresetn
    );

    reset_cp: coverpoint aresetn {
      bins bin_recovery = (0 => 1);
      bins bin_1 = {1};
      bins bin_0 = {0};
    }
    // группа на `reset` "бедная", потому что пока делал ее, понял что будет лучше сделать ее через `cover property` 
  endgroup

  covergroup in_cg with function sample(
      logic signed [31:0] re,
      logic signed [31:0] im,
      logic [3:0] tid,
      logic tlast
    );

    re_edge_cp: coverpoint re {
      bins int_min = {32'sh80000000};
      bins neg_one = {-1};
      bins zero    = {0};
      bins pos_one = {1};
      bins int_max = {32'sh7fffffff};
    }

    im_edge_cp: coverpoint im {
      bins int_min = {32'sh80000000};
      bins neg_one = {-1};
      bins zero    = {0};
      bins pos_one = {1};
      bins int_max = {32'sh7fffffff};
    }

    re_sign_cp: coverpoint re {
      bins neg  = {[32'sh80000000:-1]};
      bins zero = {0};
      bins pos  = {[1:32'sh7fffffff]};
    }

    im_sign_cp: coverpoint im {
      bins neg  = {[32'sh80000000:-1]};
      bins zero = {0};
      bins pos  = {[1:32'sh7fffffff]};
    }

    re_intervals_cp: coverpoint re {
      bins intervals[16] = {[32'sh80000000:32'sh7fffffff]};
    }

    im_intervals_cp: coverpoint im {
      bins intervals[16] = {[32'sh80000000:32'sh7fffffff]};
    }

    tid_cp: coverpoint tid {
      bins tid_list[] = {[0:3]};
    }

    tlast_cp: coverpoint tlast {
      bins last_0 = {0};
      bins last_1 = {1};
    }


    sign_cross: cross re_sign_cp, im_sign_cp;
    edge_cross: cross re_edge_cp, im_edge_cp;
    tid_tlast_cross: cross tid_cp, tlast_cp;
  endgroup

  covergroup out_cg with function sample(
      logic [31:0] data,
      logic [3:0] tid,
      logic tlast
    );
    out_data_intervals_cp: coverpoint data {
      bins intervals[16] = {[32'h00000000:32'h80000001]};
      bins small_0_5     = {[0:5]};
      bins small_6_7     = {[6:7]};
      bins small_8_15    = {[8:15]};
      bins high_0        = {[32'h40000000:32'h7fffffff]};
      bins high_edge[]   = {32'h7fffffff, 32'h80000000};
      
    }

    out_tid_cp: coverpoint tid {
      bins tid_list[] = {[0:3]};
    }

    out_tlast_cp: coverpoint tlast {
      bins last_0 = {0};
      bins last_1 = {1};
    }

    out_tid_tlast_cross: cross out_tid_cp, out_tlast_cp;
  endgroup

  function new();
    in_cg = new();
    out_cg = new();
    aresetn_cg = new();

    for (int i = 0; i < 32; i++) begin
      re_bit_cov[i] = new();
      im_bit_cov[i] = new();
    end

    in_handshake_count = 0;
    out_handshake_count = 0;
  endfunction

  task run();
    forever begin
      @(posedge ss_vif.clk);
        aresetn_cg.sample(ss_vif.aresetn);
        if (!ss_vif.aresetn) begin
          continue;
        end

        if (ss_vif.tvalid && ss_vif.tready) begin
          in_handshake_count++;
          in_cg.sample(ss_vif.tdata_re, ss_vif.tdata_im, ss_vif.tid, ss_vif.tlast);

          for (int i = 0; i < 32; i++) begin
            re_bit_cov[i].bit_cg.sample(ss_vif.tdata_re[i]);
            im_bit_cov[i].bit_cg.sample(ss_vif.tdata_im[i]);
          end
        end

        if (sm_vif.tvalid && sm_vif.tready) begin
          out_handshake_count++;
          out_cg.sample(sm_vif.tdata, sm_vif.tid, sm_vif.tlast);
        end
      end
  endtask
  
endclass
