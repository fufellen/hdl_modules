// distributed under the mit license
// https://opensource.org/licenses/mit-license.php

// `timescale 1 ns / 1 ps
// `default_nettype none

`ifndef _async_fifo_
`define _async_fifo_

`include "sync_r2w.v"
`include "sync_w2r.v"
`include "wptr_full.v"
`include "fifomem.v"
`include "rptr_empty.v"

module async_fifo #(
    parameter DSIZE = 8, // размер слова
    parameter ASIZE = 4, // глубина фифо
    parameter FALLTHROUGH = "TRUE" // First word fall-through without latency
)(
    input  wire             wclk,   // клок на запись
    input  wire             wrst_n, // всегда 1 снаружи
    input  wire             winc,   // игла на запись !!! - МНОЖЕСТВО РАЗ НАТЫКАЛСЯ НА НЮАНС - ВХОД ДОЛЖЕН БЫТЬ РЕГИСТРОМ В "0"
    input  wire [DSIZE-1:0] wdata,  // слово на запись
    output wire             wfull,  // полон
    output wire             awfull, // почти полон

    input  wire             rclk,   // клок на чтение
    input  wire             rrst_n, // всегда 1 снаружи
    input  wire             rinc,   // игла на чтение слова !!! - МНОЖЕСТВО РАЗ НАТЫКАЛСЯ НА НЮАНС - ВХОД ДОЛЖЕН БЫТЬ РЕГИСТРОМ В "0"
    output wire [DSIZE-1:0] rdata,  // прочитанное слово
    output wire             rempty, // пуст
    output wire             arempty // почти пуст
);

    wire [ASIZE-1:0] waddr, raddr;
    wire [ASIZE  :0] wptr, rptr, wq2_rptr, rq2_wptr;

    // The module synchronizing the read point
    // from read to write domain
    sync_r2w #(ASIZE) sync_r2w (
    .wq2_rptr (wq2_rptr),
    .rptr     (rptr),
    .wclk     (wclk),
    .wrst_n   (wrst_n)
    );

    // The module synchronizing the write point
    // from write to read domain
    sync_w2r #(ASIZE) sync_w2r (
    .rq2_wptr (rq2_wptr),
    .wptr     (wptr),
    .rclk     (rclk),
    .rrst_n   (rrst_n)
    );

    // The module handling the write requests
    wptr_full #(ASIZE) wptr_full (
    .awfull   (awfull),
    .wfull    (wfull),
    .waddr    (waddr),
    .wptr     (wptr),
    .wq2_rptr (wq2_rptr),
    .winc     (winc),
    .wclk     (wclk),
    .wrst_n   (wrst_n)
    );

    // The DC-RAM
    fifomem #(DSIZE, ASIZE, FALLTHROUGH) fifomem (
    .rclken (rinc),
    .rclk   (rclk),
    .rdata  (rdata),
    .wdata  (wdata),
    .waddr  (waddr),
    .raddr  (raddr),
    .wclken (winc),
    .wfull  (wfull),
    .wclk   (wclk)
    );

    // The module handling read requests
    rptr_empty #(ASIZE) rptr_empty (
    .arempty  (arempty),
    .rempty   (rempty),
    .raddr    (raddr),
    .rptr     (rptr),
    .rq2_wptr (rq2_wptr),
    .rinc     (rinc),
    .rclk     (rclk),
    .rrst_n   (rrst_n)
    );

endmodule

// `resetall

`endif // _async_fifo_
