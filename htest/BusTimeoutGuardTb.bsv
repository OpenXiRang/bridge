package BusTimeoutGuardTb;
import BusTimeoutGuard::*;
(* synthesize *)
module mkBusTimeoutGuardTb(Empty);
  BusTimeoutGuardIfc#(32, 32) g <- mkBusTimeoutGuard(4);
  Reg#(Bit#(8)) cyc <- mkReg(0);
  rule step;
    cyc <= cyc + 1;
    if (cyc == 0) g.masterReq(True, False, 32'hDEAD_0000, 0);
    else if (cyc == 7) begin
      if (!g.rspValid || !g.rspErr || !g.timeoutFault || g.faultAddr != 32'hDEAD_0000) begin
        $display("FAIL BusTimeoutGuard");
        $finish(1);
      end
      $display("PASS BusTimeoutGuardTb: hung slave terminated with syndrome");
      $finish(0);
    end
  endrule
endmodule
endpackage
