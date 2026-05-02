class axi_driver;
    virtual axi_stream_if ss_vif;
    virtual axi_stream_if sm_vif;
    mailbox #(axi_in_tr) gen2drv;
    mailbox #(int)       drv2env;


    int ready_mode = 1;
    task drive_sm_tready();
        int cycle;
        forever 
            begin
                @(posedge sm_vif.clk);
                    if (!sm_vif.aresetn) begin
                        sm_vif.tready <= 1'b0;
                        cycle = 0;
                    end 
                    else begin
                        case (ready_mode)
                        0: sm_vif.tready <= 1'b1;                   
                        1: sm_vif.tready <= $urandom_range(0,1);    
                        2: begin         // 20 тактов заполнение работает нормально, 200 тактов tready = 0, потом снова нормальное                                
                            cycle++;
                            if (cycle <= 20)        
                                sm_vif.tready <= 1'b1; 
                            else if (cycle <= 220)  
                                sm_vif.tready <= 1'b0; 
                            else                  
                                sm_vif.tready <= 1'b1;
                        end
                        default: sm_vif.tready <= 1'b1;
                        endcase
                    end
            end
    endtask

    task drive_ss_stream();
        axi_in_tr tr;
        int is_tr_done;
        forever
            begin
                gen2drv.get(tr);
                
                while (!ss_vif.aresetn)
                    @(posedge ss_vif.clk);

                ss_vif.tdata_re <= tr.re;
                ss_vif.tdata_im <= tr.im;
                ss_vif.tlast    <= tr.last;
                ss_vif.tid      <= tr.tid;
                ss_vif.tvalid   <= 1'b1;

                is_tr_done = 0;
                while (!is_tr_done) begin
                    @(posedge ss_vif.clk);

                    if (!ss_vif.aresetn) begin
                        ss_vif.tvalid <= 1'b0;
                        if (drv2env != null)
                            drv2env.put(1);
                            $display("driver_send");
                        is_tr_done = 1;
                    end
                    else if (ss_vif.tready && ss_vif.tvalid) begin
                        ss_vif.tvalid <= 1'b0;
                        is_tr_done = 1;
                    end
                end
            end
    endtask

    task run();
        fork
            drive_ss_stream();
            drive_sm_tready();
        join
    endtask
endclass
