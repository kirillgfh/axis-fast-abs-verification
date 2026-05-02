class axi_out_monitor;
    virtual axi_stream_if vif;
    mailbox #(axi_out_tr) mon2sb;

    function new();
    endfunction

task run();
        axi_out_tr tr;
        forever 
            begin
                @(posedge vif.clk);
                if (!vif.aresetn) begin
                    continue;
                end

                if (vif.tvalid && vif.tready) begin
                    tr = new();
                    tr.abs  = vif.tdata;
                    tr.last = vif.tlast;
                    tr.tid  = vif.tid;
                    mon2sb.put(tr);
                end
            end
    endtask
endclass
