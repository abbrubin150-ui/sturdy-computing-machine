`timescale 1ns/1ps
module ai_safety_chip_mvp_nand_tb;

  reg  clk=0, reset=1;
  reg  stress=0, checks_ok=0;
  reg  [7:0] ai_activity=8'd0;
  wire ai_enable, emergency_stop, cycle_request;

  ai_safety_chip_mvp_nand DUT (
    .clk(clk), .reset(reset),
    .stress_signal(stress),
    .checks_ok(checks_ok),
    .ai_activity(ai_activity),
    .ai_enable(ai_enable),
    .emergency_stop(emergency_stop),
    .cycle_request(cycle_request)
  );

  always #5 clk = ~clk;

  initial begin
    $dumpfile("sim/waves.vcd");
    $dumpvars(0, ai_safety_chip_mvp_nand_tb);
  end

  task check; input cond; input [1023:0] msg; begin
    if (!cond) begin $display("ERROR: %s", msg); #5 $finish; end
    else $display("OK: %s", msg);
  end endtask

  integer cycles;

  initial begin
    repeat (3) @(posedge clk);
    reset = 0;

    $display("\n==== TEST 1: No commit without checks_ok ====");
    stress = 1; checks_ok = 0;
    repeat (6) @(posedge clk);
    check(DUT.commit_q === 1'b0, "no commit without checks");

    $display("\n==== TEST 2: Commit when both true ====");
    checks_ok = 1;
    @(posedge clk);
    check(DUT.commit_q === 1'b1, "commit latched");
    check(ai_enable === 1'b0,    "ai_enable drops on commit");

    $display("\n==== TEST 3: Unstoppable run-to-zero ≤ N cycles ====");
    stress = 0; checks_ok = 0;
    cycles = 0;
    while (DUT.counter != 0 && cycles < 300) begin
      @(posedge clk); cycles = cycles + 1;
    end
    check(DUT.counter == 0, "reached zero");
    check(DUT.zero_hit == 1, "zero_detect asserted");

    $display("\n==== TEST 4: Destruction & Cycle request latch ====");
    repeat (2) @(posedge clk);
    check(emergency_stop == 1, "emergency_stop after zero");
    repeat (2) @(posedge clk);
    check(cycle_request == 1, "cycle_request after destruction");

    $display("\n==== TEST 5: Guard causes early terminate ====");
    reset = 1; repeat (2) @(posedge clk); reset = 0;
    stress=1; checks_ok=1; @(posedge clk);
    ai_activity = 8'hF3;
    repeat (5) @(posedge clk);
    check(emergency_stop == 1, "guard triggered early stop");

    $display("\nALL TESTS PASSED");
    $finish;
  end
endmodule
