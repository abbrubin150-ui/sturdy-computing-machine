`timescale 1ns/1ps
/* ---------- (User) file: identical structure to provided snippet ---------- */
module nand_not (output y, input a); nand (y, a, a); endmodule
module nand_and (output y, input a, b); wire t; nand (t, a, b); nand (y, t, t); endmodule
module nand_or  (output y, input a, b); wire na, nb; nand (na, a, a); nand (nb, b, b); nand (y, na, nb); endmodule
module nand_xor (output y, input a, b); wire d, e, f; nand (d, a, b); nand (e, a, d); nand (f, b, d); nand (y, e, f); endmodule
module nand_nor (output y, input a, b); wire o; nand_or OR1(o, a, b); nand_not NOT1(y, o); endmodule
module nand_mux2 (output y, input s, a, b); wire ns,t1,t2,t3; nand_not N0(ns, s); nand (t1, ns, a); nand (t2, s,  b); nand (t3, t1, t2); nand_not N1(y, t3); endmodule
module sr_latch_nand (output Q, output Qn, input S_n, input R_n); nand (Q,  S_n, Qn); nand (Qn, R_n, Q ); endmodule
module write_once_latch_nand (output Q, output Qn, input set_hi); wire S_n,VCC; assign VCC=1'b1; nand_not INV(S_n,set_hi); sr_latch_nand L(Q,Qn,S_n,VCC); endmodule
module write_once_latch_nand_rst (output Q, output Qn, input set_hi, input reset);
  wire S_n, R_n;
  nand_not INV_S(S_n, set_hi);   // set
  nand_not INV_R(R_n, reset);    // reset (active-high)
  sr_latch_nand L(Q, Qn, S_n, R_n);
endmodule
module zero_detect_nand8 (output zero, input [7:0] x);
  wire o01, o23, o45, o67, o0123, o4567, any1;
  nand_or  OR01(o01, x[0], x[1]); nand_or  OR23(o23, x[2], x[3]); nand_or  OR45(o45, x[4], x[5]); nand_or  OR67(o67, x[6], x[7]);
  nand_or OR0123(o0123, o01, o23); nand_or OR4567(o4567, o45, o67); nand_or ORALL(any1, o0123, o4567); nand_not NOTZ(zero, any1);
endmodule
module majority3_nand (output y, input a, b, c); wire ab, ac, bc, t; nand_and AND1(ab, a, b); nand_and AND2(ac, a, c); nand_and AND3(bc, b, c); nand_or  OR1(t, ab, ac); nand_or  OR2(y, t,  bc); endmodule

// Shared activity detector — keeps MVP and user logic consistent.
module activity_high_detect_nand (
  output activity_high,
  input  [7:0] ai_activity
);
  wire upper_any;
  wire lower54, lower32, lower10;
  wire lower5432, lower_any;

  nand_or ORH(upper_any, ai_activity[7], ai_activity[6]);
  nand_or OR54(lower54, ai_activity[5], ai_activity[4]);
  nand_or OR32(lower32, ai_activity[3], ai_activity[2]);
  nand_or OR10(lower10, ai_activity[1], ai_activity[0]);
  nand_or OR5432(lower5432, lower54, lower32);
  nand_or ORLOWER(lower_any, lower5432, lower10);
  nand_and ANDH(activity_high, upper_any, lower_any);
endmodule

module ai_safety_chip_mvp_nand #(
  parameter [7:0] COUNTER_INIT = 8'd32
)(
  input  wire        clk,
  input  wire        reset,
  input  wire        stress_signal,
  input  wire        checks_ok,
  input  wire [7:0]  ai_activity,
  output wire        ai_enable,
  output wire        emergency_stop,
  output wire        cycle_request
);
  wire pre_commit;         // AND(stress, checks_ok)
  nand_and PRE(pre_commit, stress_signal, checks_ok);
  wire commit_q, commit_qn; write_once_latch_nand_rst COMMIT(commit_q, commit_qn, pre_commit, reset);

  reg [7:0] counter;
  reg [7:0] prev_counter;

  initial begin
    if (^COUNTER_INIT === 1'bx) begin
      $fatal(1, "COUNTER_INIT contains unknown bits (must be 8'h00-8'hFF)");
    end
  end

  always @(posedge clk or posedge reset) begin
    if (reset)       counter <= COUNTER_INIT[7:0];
    else if (commit_q && counter != 8'd0) counter <= counter - 8'd1;
  end

  always @(posedge clk or posedge reset) begin
    if (reset) begin
      prev_counter <= COUNTER_INIT[7:0];
    end else begin
      if (commit_q && counter > prev_counter) begin
        $fatal(1, "Counter increased while commit is active (possible underflow)");
      end
      prev_counter <= counter;
    end
  end

  wire zero_hit; zero_detect_nand8 ZD(zero_hit, counter);

  always @(posedge clk) begin
    if (!reset && commit_q && counter == 8'd0) begin
      if (!zero_hit) begin
        $fatal(1, "Zero detector must assert when counter reaches zero");
      end
    end
  end

  wire activity_high, running, guard_fail;
  activity_high_detect_nand ACT(activity_high, ai_activity);
  nand_not NOTRUNOFF(running, commit_qn);
  nand_and GF(guard_fail, activity_high, running);

  wire destroy_event_or, destroy_q, destroy_qn, z_or_g;
  nand_or OR_ZG(z_or_g, zero_hit, guard_fail);
  assign destroy_event_or = z_or_g;
  write_once_latch_nand_rst DESTROY(destroy_q, destroy_qn, destroy_event_or, reset);

  wire cycle_q, cycle_qn;
  write_once_latch_nand_rst CYCLE(cycle_q, cycle_qn, destroy_q, reset);

  wire n_commit, n_zero, and_n;
  nand_not N1(n_commit, commit_q);
  nand_not N2(n_zero,   zero_hit);
  nand_and A1(and_n, n_commit, n_zero);
  assign ai_enable     = and_n;
  assign emergency_stop = destroy_q;
  assign cycle_request  = cycle_q;
endmodule
