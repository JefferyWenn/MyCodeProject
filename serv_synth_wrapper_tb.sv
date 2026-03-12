`timescale 1ns/1ps
`default_nettype none
module serv_synth_wrapper_tb;
  parameter int RF_WIDTH = 2;
  parameter int WITH_CSR = 1;
  parameter int RF_DEPTH = ((32 + (WITH_CSR*4)) * 32) / RF_WIDTH;
  parameter int RF_L2D   = $clog2(RF_DEPTH);
  logic clk;
  logic i_rst;
  logic i_timer_irq;
  logic [31:0] i_ibus_rdt;
  logic        i_ibus_ack;
  logic [31:0] i_dbus_rdt;
  logic        i_dbus_ack;
  logic [RF_WIDTH-1:0] i_rdata;
  logic [31:0] o_ibus_adr;
  logic        o_ibus_cyc;
  logic [31:0] o_dbus_adr;
  logic [31:0] o_dbus_dat;
  logic [3:0]  o_dbus_sel;
  logic        o_dbus_we;
  logic        o_dbus_cyc;
  logic [RF_L2D-1:0]   o_waddr;
  logic [RF_WIDTH-1:0] o_wdata;
  logic                o_wen;
  logic [RF_L2D-1:0]   o_raddr;
  logic [RF_WIDTH-1:0] rf_mem [0:RF_DEPTH-1];
  integer k;
  integer cycle_count;
  serv_synth_wrapper #(
    .PRE_REGISTER   (1),
    .RESET_STRATEGY ("MINI"),
    .WITH_CSR       (WITH_CSR),
    .RF_WIDTH       (RF_WIDTH)
  ) dut (
    .clk         (clk),
    .i_rst       (i_rst),
    .i_timer_irq (i_timer_irq),
    .o_ibus_adr  (o_ibus_adr),
    .o_ibus_cyc  (o_ibus_cyc),
    .i_ibus_rdt  (i_ibus_rdt),
    .i_ibus_ack  (i_ibus_ack),
    .o_dbus_adr  (o_dbus_adr),
    .o_dbus_dat  (o_dbus_dat),
    .o_dbus_sel  (o_dbus_sel),
    .o_dbus_we   (o_dbus_we),
    .o_dbus_cyc  (o_dbus_cyc),
    .i_dbus_rdt  (i_dbus_rdt),
    .i_dbus_ack  (i_dbus_ack),
    .o_waddr     (o_waddr),
    .o_wdata     (o_wdata),
    .o_wen       (o_wen),
    .o_raddr     (o_raddr),
    .i_rdata     (i_rdata)
  );
  initial begin
    clk = 1'b0;
    forever #5 clk = ~clk;
  end
  initial begin
    $fsdbDumpfile("waveform.fsdb");
    $fsdbDumpvars(0, serv_synth_wrapper_tb);
  end
  initial begin
    i_rst       = 1'b1;
    i_timer_irq = 1'b0;
    i_ibus_rdt  = 32'h00000013;
    i_ibus_ack  = 1'b0;
    i_dbus_rdt  = 32'h00000000;
    i_dbus_ack  = 1'b0;
    i_rdata     = '0;
    cycle_count = 0;
    for (k = 0; k < RF_DEPTH; k = k + 1)
      rf_mem[k] = '0;
    repeat (20) @(posedge clk);
    i_rst = 1'b0;
  end
  // simple RF model
  always @(posedge clk) begin
    if (i_rst) begin
      i_rdata <= '0;
    end else begin
      if (o_wen)
        rf_mem[o_waddr] <= o_wdata;
      i_rdata <= rf_mem[o_raddr];
    end
  end
  // simple instruction bus response
  always @(posedge clk) begin
    if (i_rst) begin
      i_ibus_ack <= 1'b0;
      i_ibus_rdt <= 32'h00000013; // NOP
    end else begin
      i_ibus_ack <= o_ibus_cyc;   // one-cycle-later ack behavior
      i_ibus_rdt <= 32'h00000013;
    end
  end
  // keep data bus inactive
  always @(posedge clk) begin
    if (i_rst) begin
      i_dbus_ack <= 1'b0;
      i_dbus_rdt <= 32'h00000000;
    end else begin
      i_dbus_ack <= 1'b0;
      i_dbus_rdt <= 32'h00000000;
    end
  end
  always @(posedge clk) begin
    if (!i_rst) begin
      $display("[%0t] cyc=%0d IBUS adr=%08x cyc=%0b ack=%0b insn=%08x | DBUS cyc=%0b we=%0b ack=%0b adr=%08x | RF wen=%0b waddr=%0d wdata=%b raddr=%0d rdata=%b",
               $time, cycle_count,
               o_ibus_adr, o_ibus_cyc, i_ibus_ack, i_ibus_rdt,
               o_dbus_cyc, o_dbus_we, i_dbus_ack, o_dbus_adr,
               o_wen, o_waddr, o_wdata, o_raddr, i_rdata);
      cycle_count <= cycle_count + 1;
      if (cycle_count > 100) begin
        $display("TB done");
        $finish;
      end
    end
  end
endmodule
`default_nettype wire
