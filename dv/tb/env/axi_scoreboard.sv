class axi_scoreboard;
    mailbox #(axi_in_tr)  in_mon2sb;
    mailbox #(axi_out_tr) out_mon2sb;
    mailbox #(int)        sb2gen;
    virtual axi_stream_if vif;

    axi_in_tr  in_q[$];
    axi_out_tr out_q[$];

    int total;
    int errors;
    int dropped_tr_count = 0;

    function new();
        total = 0;
        errors = 0;
    endfunction

    task flush_mailboxes();
        axi_in_tr in_drop;
        axi_out_tr out_drop;

        while (in_mon2sb.try_get(in_drop)) begin 
            // pass
        end
        while (out_mon2sb.try_get(out_drop)) begin 
            // pass
        end

        dropped_tr_count += in_q.size();

        in_q.delete();
        out_q.delete();

        if (dropped_tr_count != 0) begin
            // $display("SB: DROPPED CNT = %0d", dropped_tr_count);
            sb2gen.put(dropped_tr_count);
        end
    endtask

    task run();
        axi_in_tr  in_tr;
        axi_out_tr out_tr;
        real exp, err, tol;

        forever 
            begin
                @(posedge vif.clk);

                if (!vif.aresetn) begin
                    flush_mailboxes();
                    continue;
                end

                while (in_mon2sb.try_get(in_tr)) begin
                    in_q.push_back(in_tr);
                end

                while (out_mon2sb.try_get(out_tr)) begin
                    out_q.push_back(out_tr);
                end

                while ((in_q.size() > 0) && (out_q.size() > 0)) begin
                    in_tr  = in_q.pop_front();
                    out_tr = out_q.pop_front();
                    exp = in_tr.ref_abs();
                    err = (out_tr.abs >= exp) ? (out_tr.abs - exp) : (exp - out_tr.abs);
                    tol = exp * 0.0625 + 2;
                    total++;

                    // $display("id = %d", total);
                    // $display("TRANZ: ABS: %D, TID: %D", out_tr.abs , out_tr.tid);
                    if (err > tol) begin
                        $error("ABS mismatch: re=%0d im=%0d dut=%0d exp=%f",
                            in_tr.re, in_tr.im, out_tr.abs, exp);
                        errors++;
                    end

                    if (out_tr.tid !== in_tr.tid)
                        $error("TID mismatch: expected=%0d got=%0d", in_tr.tid, out_tr.tid);

                    if (out_tr.last !== in_tr.last)
                        $error("TLAST mismatch: expected=%0d got=%0d", in_tr.last, out_tr.last);
                end
            end
    endtask
    endclass
