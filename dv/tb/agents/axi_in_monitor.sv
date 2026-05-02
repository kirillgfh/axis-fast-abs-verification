class axi_in_monitor;
    virtual axi_stream_if vif;
    mailbox #(axi_in_tr) mon2sb;

    function new();
    endfunction

task run();
        axi_in_tr tr;
        forever 
            begin
                @(posedge vif.clk);
                if (!vif.aresetn) begin
                    continue;
                end

                if (vif.tvalid && vif.tready) begin
                    tr = new();
                    tr.re   = vif.tdata_re;
                    tr.im   = vif.tdata_im;
                    tr.last = vif.tlast;
                    tr.tid  = vif.tid;
                    mon2sb.put(tr);
                end
            end
    endtask
endclass
