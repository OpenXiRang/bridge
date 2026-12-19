package BusAsyncBridge;

import Clocks::*;
import RegIf::*;

// Dual-channel symmetric async bridge passing RegReq/RegRsp across independent clocks via SyncFIFO.
interface BusAsyncBridgeIfc#(numeric type aw, numeric type dw);
  method Action         sendReq(RegReq#(aw, dw) r);
  method Bool           reqNotFull;
  method RegReq#(aw,dw) dstReq;
  method Bool           dstReqValid;
  method Action         dstReqDeq;
  method Action         dstSendRsp(RegRsp#(dw) r);
  method Bool           dstRspNotFull;
  method RegRsp#(dw)    srcRsp;
  method Bool           srcRspValid;
  method Action         srcRspDeq;
endinterface

module mkBusAsyncBridge#(Clock sClk, Reset sRst, Clock dClk, Reset dRst)(BusAsyncBridgeIfc#(aw, dw));
  SyncFIFOIfc#(RegReq#(aw, dw)) reqQ <- mkSyncFIFO(4, sClk, sRst, dClk);
  SyncFIFOIfc#(RegRsp#(dw))     rspQ <- mkSyncFIFO(4, dClk, dRst, sClk);

  method Action sendReq(RegReq#(aw, dw) r) = reqQ.enq(r);
  method Bool   reqNotFull = reqQ.notFull;
  method RegReq#(aw, dw) dstReq = reqQ.first;
  method Bool   dstReqValid = reqQ.notEmpty;
  method Action dstReqDeq = reqQ.deq;
  method Action dstSendRsp(RegRsp#(dw) r) = rspQ.enq(r);
  method Bool   dstRspNotFull = rspQ.notFull;
  method RegRsp#(dw) srcRsp = rspQ.first;
  method Bool   srcRspValid = rspQ.notEmpty;
  method Action srcRspDeq = rspQ.deq;
endmodule

endpackage
