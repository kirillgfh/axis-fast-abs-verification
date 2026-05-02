class axi_env;
    axi_generator         gen;
    axi_driver            drv;
    axi_in_monitor        in_mon;
    axi_out_monitor       out_mon;
    axi_scoreboard        sb;
    axi_protocol_checker  pchk;
    axi_coverage          cov;

    mailbox #(axi_in_tr)  gen2drv;
    mailbox #(axi_in_tr)  in_mon2sb;
    mailbox #(axi_out_tr) out_mon2sb;
    mailbox #(int)        sb2gen_drop;
    mailbox #(int)        drv2env_drop;

    virtual axi_stream_if        ss_drv_vif;
    virtual axi_stream_if        ss_mon_vif;
    virtual axi_stream_if        sm_mon_vif;

    function new();
      gen2drv = new();
      in_mon2sb  = new();
      out_mon2sb = new();
      sb2gen_drop = new();
      drv2env_drop = new();

      gen  = new();
      drv  = new();
      in_mon  = new();
      out_mon = new();
      sb   = new();
      pchk = new();
      cov  = new();
    endfunction

    task drop_back_item();
      axi_in_tr tr;

      tr = new();
      tr.tid_min_cfg       = gen.tid_min;
      tr.tid_max_cfg       = gen.tid_max;
      tr.last_always_1_cfg = gen.last_always_1;

      if (!tr.randomize())
        $fatal("drop_backensation randomization failed in env");

      gen2drv.put(tr);
    endtask

    task run_drop_back(input int enable_drop_back);
      int cur_dropped;
      int prev_dropped;
      int sb_drop_delta;
      int drv_drop;

      prev_dropped = 0;

      forever begin
        @(posedge sm_mon_vif.clk);

        if (!enable_drop_back)
          continue;

        while (sb2gen_drop.try_get(cur_dropped)) begin
          if (cur_dropped > prev_dropped) begin
            sb_drop_delta = cur_dropped - prev_dropped;
            prev_dropped = cur_dropped;
            repeat (sb_drop_delta) begin
              drop_back_item();
            end
          end
        end

        while (drv2env_drop.try_get(drv_drop)) begin
          repeat (drv_drop) begin
            drop_back_item();
          end
        end
      end
    endtask

    task run();
      int expected_items;
      int enable_drop_back;

      gen.gen2drv    = gen2drv;

      drv.ss_vif     = ss_drv_vif;
      drv.sm_vif     = sm_mon_vif;
      drv.gen2drv    = gen2drv;
      drv.drv2env   = drv2env_drop;

      in_mon.vif     = ss_mon_vif;
      in_mon.mon2sb  = in_mon2sb;

      out_mon.vif    = sm_mon_vif;
      out_mon.mon2sb = out_mon2sb;

      sb.in_mon2sb   = in_mon2sb;
      sb.out_mon2sb  = out_mon2sb;
      sb.sb2gen      = sb2gen_drop;
      sb.vif         = sm_mon_vif;

      pchk.vif       = sm_mon_vif;

      cov.ss_vif     = ss_mon_vif;
      cov.sm_vif     = sm_mon_vif;

      expected_items = gen.use_directed ? gen.directed_q.size() : gen.n_items;
      enable_drop_back = !gen.use_directed && !gen.use_fixed_pkt_len;

      fork
          gen.run();
          drv.run();
          in_mon.run();
          out_mon.run();
          sb.run();
          pchk.run();
          cov.run();
          run_drop_back(enable_drop_back);
      join_none

      wait (sb.total >= expected_items);
          disable fork;
    endtask

endclass
