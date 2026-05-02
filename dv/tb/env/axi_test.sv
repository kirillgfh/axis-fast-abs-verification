class axi_test;
    axi_env env;
    virtual axi_stream_if        ss_drv_vif;
    virtual axi_stream_if        ss_mon_vif;
    virtual axi_stream_if        sm_mon_vif;


    task timeout(input time timeout_ns);
      #timeout_ns;
      $fatal(1, "TEST TIMEOUT");
    endtask

    task test_basic_functionality();
      env.drv.ready_mode = 0;   // sm_tready = 1 всегда
      env.gen.configure(250, 0, 15, 1);  
    endtask

    task test_backpressure_scenarios();
      env.drv.ready_mode = 2; 
      env.gen.configure(1000, 0, 15, 1);
    endtask

    task test_fixed_len_packets_4();
      env.drv.ready_mode = 0;
      env.gen.configure(256, 0, 15, 0);
      env.gen.configure_fixed_packets(4);
    endtask

    task test_edge_cases();
      logic signed [31:0] _edge_vals[5] = '{
        32'sh80000000,  
        -32'sd1,       
        32'sd0,         
        32'sd1,         
        32'sh7fffffff
      };
      env.drv.ready_mode = 0; 
      env.gen.clear_directed_items();
      for (int i = 0; i < 5; i++) begin
        for (int j = 0; j < 5; j++) begin
          env.gen.add_directed_item(_edge_vals[i], _edge_vals[j], 4'((j+i) % 4) , 1'b1);
        end
      end
      env.gen.add_directed_item(32'sh80000000, 32'sh1111110e, 4'd0, 1'b1); // -> 0x7fffffff
      env.gen.add_directed_item(32'sh80000000, 32'sh11111110, 4'd1, 1'b1); // -> 0x80000000
      env.gen.add_directed_item(32'sd6,  32'sd0, 4'd1, 1'b1); 
      env.gen.add_directed_item(32'sd15, 32'sd0, 4'd1, 1'b1); 
      // env.gen.add_directed_item(im, re, tid, last);
    endtask

    task test_random_reset();
      env.drv.ready_mode = 1;      // можно 50/50
      env.gen.configure(200, 0, 15, 1);    // нагрузка
    endtask

    task random_reset_trigger();
      int unsigned n_resets;
      int unsigned gap_cycles;
      int unsigned rst_cycles;

      n_resets = 5;
      repeat (n_resets) begin
        gap_cycles = $urandom_range(20, 80);
        repeat (gap_cycles) @(posedge ss_drv_vif.clk);

        rst_cycles = $urandom_range(1, 3);

        fork
          ss_drv_vif.pulse_reset(rst_cycles);
          sm_mon_vif.pulse_reset(rst_cycles);
        join
      end
    endtask

    task run();
      string testname;
      logic random_reset;

      env = new();
      env.ss_drv_vif = ss_drv_vif;
      env.ss_mon_vif = ss_mon_vif;
      env.sm_mon_vif = sm_mon_vif;

      if (!$value$plusargs("TESTNAME=%s", testname))
        testname = "test_backpressure_scenarios";

      random_reset = 0;
      case (testname)
        "backpres":        test_backpressure_scenarios();
        "edge":            test_edge_cases();
        "packets_4":       test_fixed_len_packets_4();
        "basic":           test_basic_functionality();
        "random_reset": begin
          test_random_reset();
          random_reset = 1;
        end
        default: $fatal(1, "Unknown TESTNAME=%s", testname);
      endcase



      $display("Running TESTNAME=%s", testname);

      if (random_reset) begin
        fork
          random_reset_trigger();
        join_none

        fork
          env.run();
          timeout(125_200_000);
        join_any
        disable fork;
      end
      else begin
        fork
          env.run();
          timeout(125_200_000);
        join_any
        disable fork;
      end
    endtask
endclass
