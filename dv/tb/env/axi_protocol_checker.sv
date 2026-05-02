class axi_protocol_checker;
  virtual axi_stream_if vif;

  logic [31:0] hold_data;
  logic        hold_last;
  logic [3:0]  hold_tid;
  logic        hold_valid;
  logic        holding;

  int errors;

  function new();
    errors = 0;
    holding = 0;
    hold_valid = 0;
  endfunction

  task run();
    forever 
      begin
        @(posedge vif.clk);

        if (!vif.aresetn) begin
          holding    = 0;
          hold_valid = 0;
        end
        else begin
          // Если TVALID установлен, но рукопожатия ещё не было
          if (vif.tvalid && !vif.tready) begin
            // Первый такт ожидания (stall): сохраняем текущие значения
            if (!holding) begin
              hold_data  = vif.tdata;
              hold_last  = vif.tlast;
              hold_tid   = vif.tid;
              hold_valid = vif.tvalid;
              holding    = 1;
            end
            else begin
              // TVALID должен оставаться установленным до момента рукопожатия
              if (vif.tvalid !== hold_valid) begin
                $error("[%0t] AXI ERROR: TVALID changed while stalled", $time);
                errors++;
              end

              //  TDATA, TLAST, TID должны оставаться неизменными во время stall
              if (vif.tdata !== hold_data ||
                  vif.tlast !== hold_last ||
                  vif.tid   !== hold_tid) begin
                $error("[%0t] AXI ERROR: payload changed while stalled (TDATA/TLAST/TID)", $time);
                errors++;
              end
            end

          end
          else begin
            // сброс состояния удержания
            holding    = 0;
            hold_valid = 0;
          end

          // если TVALID = 1, данные не должны быть X/Z
          if (vif.tvalid) begin
            if ($isunknown(vif.tdata) || $isunknown(vif.tlast) || $isunknown(vif.tid)) begin
              $error("[%0t] AXI ERROR: X/Z detected on output while TVALID=1", $time);
              errors++;
            end
          end

        end
      end
  endtask
endclass
