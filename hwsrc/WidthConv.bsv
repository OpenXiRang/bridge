package WidthConv;

// Stateful byte-lane packer/slicer converting between narrow (e.g. 32b) and wide (64/128/256b) MemIf data widths.
typedef struct {
  Bit#(dw_w)            data;
  Bit#(TDiv#(dw_w, 8))  strb;
} WideLane#(numeric type dw_w) deriving (Bits, Eq, FShow);

function WideLane#(dw_w) packNarrowToWide(
    Bit#(dw_n) ndata,
    Bit#(TDiv#(dw_n, 8)) nstrb,
    Bit#(TLog#(TDiv#(dw_w, dw_n))) laneSel
) provisos (
    Mul#(TDiv#(dw_w, dw_n), dw_n, dw_w),
    Add#(dw_n, _a, dw_w),
    Add#(TDiv#(dw_n, 8), _b, TDiv#(dw_w, 8)),
    Add#(_c, TLog#(TDiv#(dw_w, dw_n)), 16)
);
  UInt#(16) shD = extend(unpack(laneSel)) * fromInteger(valueOf(dw_n));
  UInt#(16) shS = extend(unpack(laneSel)) * fromInteger(valueOf(TDiv#(dw_n, 8)));
  Bit#(dw_w)           d = zeroExtend(ndata) << shD;
  Bit#(TDiv#(dw_w, 8)) s = zeroExtend(nstrb) << shS;
  return WideLane { data: d, strb: s };
endfunction

function Bit#(dw_n) sliceWideToNarrow(
    Bit#(dw_w) wdata,
    Bit#(TLog#(TDiv#(dw_w, dw_n))) laneSel
) provisos (
    Mul#(TDiv#(dw_w, dw_n), dw_n, dw_w),
    Add#(dw_n, _a, dw_w),
    Add#(_c, TLog#(TDiv#(dw_w, dw_n)), 16)
);
  UInt#(16) shD = extend(unpack(laneSel)) * fromInteger(valueOf(dw_n));
  return truncate(wdata >> shD);
endfunction

interface WidthConvIfc#(numeric type dw_n, numeric type dw_w);
  method Action              enqNarrow(Bit#(TLog#(TDiv#(dw_w, dw_n))) lane, Bit#(dw_n) d, Bit#(TDiv#(dw_n, 8)) s);
  method Bool                wideValid;
  method WideLane#(dw_w)     wideFirst;
  method Action              wideDeq;
endinterface

module mkWidthConv(WidthConvIfc#(dw_n, dw_w))
    provisos (
      Mul#(TDiv#(dw_w, dw_n), dw_n, dw_w),
      Add#(dw_n, _a, dw_w),
      Add#(TDiv#(dw_n, 8), _b, TDiv#(dw_w, 8)),
      Add#(_c, TLog#(TDiv#(dw_w, dw_n)), 16)
    );
  Reg#(Bool)            v <- mkReg(False);
  Reg#(WideLane#(dw_w)) b <- mkReg(unpack(0));

  method Action enqNarrow(Bit#(TLog#(TDiv#(dw_w, dw_n))) lane, Bit#(dw_n) d, Bit#(TDiv#(dw_n, 8)) s) if (!v);
    b <= packNarrowToWide(d, s, lane);
    v <= True;
  endmethod

  method Bool wideValid = v;
  method WideLane#(dw_w) wideFirst = b;
  method Action wideDeq if (v);
    v <= False;
  endmethod
endmodule

endpackage
