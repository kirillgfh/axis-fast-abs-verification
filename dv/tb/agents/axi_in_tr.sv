class axi_in_tr;
  rand logic signed [31:0] re;
  rand logic signed [31:0] im;
  rand logic last;
  rand logic [3:0] tid;

  int unsigned tid_min_cfg       = 0;
  int unsigned tid_max_cfg       = 0;
  logic        last_always_1_cfg = 1;

  constraint c_tid_range {
    tid inside {[tid_min_cfg:tid_max_cfg]};
  }

  constraint c_last_mode {
    if (last_always_1_cfg) {
      last == 1'b1;
    }
  }

  function real ref_abs();
    real r_re, r_im;
    r_re = re;
    r_im = im;
    return $sqrt(r_re*r_re + r_im*r_im);
  endfunction
endclass
