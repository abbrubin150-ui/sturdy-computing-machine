// Board-agnostic top for FPGA demo (sticky-FF commit)
module fpga_top_demo (
  input  wire clk,
  input  wire rst_btn,
  input  wire btn_stress,
  input  wire btn_checks_ok,
  input  wire [7:0] ai_activity_sw,
  output wire led_run,
  output wire led_commit,
  output wire led_stop,
  output wire led_cycle
);
  wire reset = rst_btn;

  wire ai_en, stop, req;
  ai_safety_chip_mvp_nand CORE(
    .clk(clk), .reset(reset),
    .stress_signal(btn_stress),
    .checks_ok(btn_checks_ok),
    .ai_activity(ai_activity_sw),
    .ai_enable(ai_en),
    .emergency_stop(stop),
    .cycle_request(req)
  );

  // Simple LED mapping
  assign led_run    = ai_en;
  assign led_commit = CORE.commit_q;
  assign led_stop   = stop;
  assign led_cycle  = req;
endmodule
