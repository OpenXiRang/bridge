package BurstSplit;

// Streaming chunk splitter capping burst length and respecting 4KB page boundaries (XR-FAB-001).
typedef struct {
  Bit#(aw) addr;
  Bit#(8)  len;     // beats - 1
  Bool     lastSub;
} BurstChunk#(numeric type aw) deriving (Bits, Eq, FShow);

function BurstChunk#(aw) nextBurstChunk(
    Bit#(aw) addr,
    Bit#(9)  remBeats,
    Bit#(3)  size,
    Bit#(9)  maxBeats,
    Bit#(13) pageBytes
) provisos (Add#(12, _p, aw), Add#(9, _q, aw));
  Bit#(13) beatBytes = 13'd1 << size;
  Bit#(13) pageOff   = {1'b0, addr[11:0]};
  Bit#(13) bytesLeft = pageBytes - pageOff;
  Bit#(9)  beatsToPg = truncate(bytesLeft >> size);
  Bit#(9)  cap0      = (beatsToPg == 0) ? 9'd1 : beatsToPg;
  Bit#(9)  cap1      = (cap0 < maxBeats) ? cap0 : maxBeats;
  Bit#(9)  take      = (remBeats < cap1) ? remBeats : cap1;
  return BurstChunk { addr: addr, len: truncate(take - 9'd1), lastSub: (take == remBeats) };
endfunction

interface BurstSplitIfc#(numeric type aw);
  method Action          start(Bit#(aw) addr, Bit#(8) len, Bit#(3) size);
  method Bool            hasChunk;
  method BurstChunk#(aw) chunk;
  method Action          step;
endinterface

module mkBurstSplit#(Bit#(9) maxBeats, Bit#(13) pageBytes)(BurstSplitIfc#(aw))
    provisos (Add#(12, _p, aw), Add#(9, _q, aw));
  Reg#(Bool)     active <- mkReg(False);
  Reg#(Bit#(aw)) curA   <- mkReg(0);
  Reg#(Bit#(9))  remB   <- mkReg(0);
  Reg#(Bit#(3))  curSz  <- mkReg(2);

  BurstChunk#(aw) cur = nextBurstChunk(curA, remB, curSz, maxBeats, pageBytes);

  method Action start(Bit#(aw) addr, Bit#(8) len, Bit#(3) size) if (!active);
    active <= True;
    curA   <= addr;
    remB   <= zeroExtend(len) + 9'd1;
    curSz  <= size;
  endmethod

  method Bool hasChunk = active;
  method BurstChunk#(aw) chunk = cur;
  method Action step if (active);
    Bit#(9) took = zeroExtend(cur.len) + 9'd1;
    if (cur.lastSub) begin
      active <= False;
      remB   <= 0;
    end else begin
      curA <= curA + (zeroExtend(took) << curSz);
      remB <= remB - took;
    end
  endmethod
endmodule

endpackage
