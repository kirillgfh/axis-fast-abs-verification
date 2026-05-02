class axi_generator;
    mailbox #(axi_in_tr) gen2drv;

    // конфигурация
    int unsigned n_items             = 100;
    int unsigned tid_min             = 0;
    int unsigned tid_max             = 0;   // по умолчанию один поток (tid=0)
    int          last_always_1       = 1;
    bit          use_fixed_pkt_len   = 0;
    int unsigned fixed_pkt_len       = 4;
    int          use_directed        = 0;
    axi_in_tr    directed_q [$];

    // Можно задавать параметры из теста
    task configure(int unsigned n,
                  int unsigned tid_lo,
                  int unsigned tid_hi,
                  int last_1 = 1);

        n_items             = n;
        tid_min             = tid_lo;
        tid_max             = tid_hi;
        last_always_1       = last_1;
        use_fixed_pkt_len   = 0;
        fixed_pkt_len       = 4;
        use_directed        = 0;
        directed_q.delete();
    endtask

    task configure_fixed_packets(input int unsigned pkt_len);
        fixed_pkt_len       = pkt_len;
        use_fixed_pkt_len   = 1;
    endtask

    task clear_directed_items();
        directed_q.delete();
        use_directed = 1;
    endtask

    task add_directed_item(input logic signed [31:0] re,
                          input logic signed [31:0]  im,
                          input logic [3:0]          tid,
                          input logic                last);
        axi_in_tr tr;
        tr = new();
        tr.re   = re;
        tr.im   = im;
        tr.tid  = tid;
        tr.last = last;
        directed_q.push_back(tr);
        use_directed = 1;
    endtask

    task run();
        axi_in_tr tr;
        int handshake_id;
        logic [3:0] packet_tid;

        handshake_id = 0;
        packet_tid = '0;

        if (use_directed && directed_q.size()) begin
          n_items = directed_q.size();
          for (int i = 0; i < directed_q.size(); i++) begin
            gen2drv.put(directed_q[i]);
          end
        end
        else begin
            for (int unsigned i = 0; i < n_items; i++) begin
                tr = new();
                tr.tid_min_cfg       = tid_min;
                tr.tid_max_cfg       = tid_max;
                tr.last_always_1_cfg = last_always_1;

                if (!tr.randomize()) begin
                    $fatal("Randomization failed in generator");
                end

                if (use_fixed_pkt_len) begin
                    if ((handshake_id % fixed_pkt_len) == 0)
                        packet_tid = $urandom_range(tid_min, tid_max);

                    tr.tid = packet_tid;

                    tr.last = ((handshake_id + 1) % fixed_pkt_len) == 0;
                    handshake_id++;
                end
                gen2drv.put(tr);
            end
        end

    endtask

endclass
