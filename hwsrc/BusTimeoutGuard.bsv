package BusTimeoutGuard;

import RegIf::*;
import ConfigReg::*;

// Interconnect watchdog preventing hung downstream slaves from deadlocking masters.
interface BusTimeoutGuardIfc#(numeric type aw, numeric type dw);
  (* always_ready, always_enabled *)
  method Action masterReq(Bool valid, Bool write, Bit#(aw) addr, Bit#(dw) wdata);
  (* always_ready, always_enabled *)
  method Action slaveRsp(Bool valid, Bit#(dw) rdata, Bool err);
  (* always_ready *) method Bool     rspValid;
  (* always_ready *) method Bit#(dw) rspData;
  (* always_ready *) method Bool     rspErr;
  (* always_ready *) method Bool     timeoutFault;
  (* always_ready *) method Bit#(aw) faultAddr;
  method Action clearFault;
endinterface

module mkBusTimeoutGuard#(Integer maxCycles)(BusTimeoutGuardIfc#(aw, dw));
  Reg#(Bool)     busyR    <- mkConfigReg(False);
  Reg#(Bit#(aw)) pendAddr <- mkConfigReg(0);
  Reg#(Bit#(16)) cntR     <- mkConfigReg(0);
  Reg#(Bool)     rspValR  <- mkConfigReg(False);
  Reg#(Bit#(dw)) rspDatR  <- mkConfigReg(0);
  Reg#(Bool)     rspErrR  <- mkConfigReg(False);
  Reg#(Bool)     faultR   <- mkConfigReg(False);
  Reg#(Bit#(aw)) fAddrR   <- mkConfigReg(0);

  PulseWire clrW <- mkPulseWire;
  PulseWire rspW <- mkPulseWire;
  PulseWire reqW <- mkPulseWire;

  rule tick (busyR && !rspW && !reqW);
    if (cntR >= fromInteger(maxCycles)) begin
      busyR   <= False;
      rspValR <= True;
      rspDatR <= 0;
      rspErrR <= True;
      faultR  <= True;
      fAddrR  <= pendAddr;
    end else begin
      cntR <= cntR + 1;
    end
  endrule

  rule clr_fault (clrW && !(busyR && !rspW && !reqW));
    faultR <= False;
  endrule

  method Action masterReq(Bool valid, Bool write, Bit#(aw) addr, Bit#(dw) wdata);
    if (valid && !busyR) begin
      reqW.send;
      busyR    <= True;
      pendAddr <= addr;
      cntR     <= 0;
      rspValR  <= False;
      rspErrR  <= False;
    end
  endmethod

  method Action slaveRsp(Bool valid, Bit#(dw) rdata, Bool err);
    if (valid && busyR) begin
      rspW.send;
      busyR   <= False;
      rspValR <= True;
      rspDatR <= rdata;
      rspErrR <= err;
    end
  endmethod

  method Bool     rspValid     = rspValR;
  method Bit#(dw) rspData      = rspDatR;
  method Bool     rspErr       = rspErrR;
  method Bool     timeoutFault = faultR;
  method Bit#(aw) faultAddr    = fAddrR;
  method Action clearFault; clrW.send; endmethod
endmodule

endpackage
