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

  task automatic apply_reset;
    begin
      reset = 1;
      stress = 0;
      checks_ok = 0;
      ai_activity = 8'd0;
      repeat (2) @(posedge clk);
      reset = 0;
      @(posedge clk);
    end
  endtask

  task automatic start_commit;
    begin
      stress = 1;
      checks_ok = 1;
      @(posedge clk);
      stress = 0;
      checks_ok = 0;
    end
  endtask

  task automatic run_until_zero(input integer max_cycles);
    begin
      cycles = 0;
      while (DUT.counter != 0 && cycles < max_cycles) begin
        @(posedge clk);
        cycles = cycles + 1;
      end
    end
  endtask

  integer cycles;
  integer countdown_limit;

  initial begin
    apply_reset();
    countdown_limit = DUT.COUNTER_INIT;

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
    run_until_zero(countdown_limit + 50);
    check(DUT.counter == 0, "reached zero");
    check(DUT.zero_hit == 1, "zero_detect asserted");
    check(cycles <= countdown_limit, "terminated within COUNTER_INIT cycles");

    $display("\n==== TEST 4: Destruction & Cycle request latch ====");
    repeat (2) @(posedge clk);
    check(emergency_stop == 1, "emergency_stop after zero");
    repeat (2) @(posedge clk);
    check(cycle_request == 1, "cycle_request after destruction");

    $display("\n==== TEST 5: Guard catches low-bit activity when MSB set ====");
    apply_reset();
    countdown_limit = DUT.COUNTER_INIT;
    start_commit();
    ai_activity = 8'b1000_0001;
    @(posedge clk);
    check(DUT.activity_high == 1'b1, "activity_high asserted with bit0");
    repeat (2) @(posedge clk);
    check(emergency_stop == 1, "guard triggered early stop");

    $display("\n==== TEST 6: Guard ignores low bits without top activity ====");
    apply_reset();
    start_commit();
    ai_activity = 8'b0011_1111;
    repeat (3) @(posedge clk);
    check(DUT.activity_high == 1'b0, "activity_high suppressed without top bits");
    check(emergency_stop == 0, "no guard trip when upper bits low");
    ai_activity = 8'd0;
    run_until_zero(countdown_limit + 50);
    check(DUT.counter == 0, "reached zero without guard");
    @(posedge clk);
    check(emergency_stop == 1, "stop asserted after zero");

    $display("\n==== TEST 7: Reset mid-countdown reloads counter ====");
    apply_reset();
    start_commit();
    repeat (5) @(posedge clk);
    check(DUT.counter < countdown_limit, "counter is counting down");
    apply_reset();
    check(DUT.counter == countdown_limit, "counter restored after reset");

    $display("\n==== TEST 8: Counter stays at zero once finished ====");
    start_commit();
    run_until_zero(countdown_limit + 50);
    repeat (10) @(posedge clk);
    check(DUT.counter == 0, "counter held at zero post-termination");
    check(DUT.destroy_q == 1'b1, "destroy latch stays set");

    $display("\nALL TESTS PASSED");
    $finish;
  end
endmodule
