// ============================================================
// Testbench: fault_detector
// 5-class electrical fault detection
// ============================================================
`timescale 1ns/1ps

module tb_fault_detector;

    reg         clk, reset;
    reg  [15:0] power_in, voltage_in, current_in;
    wire [2:0]  fault_class;
    wire        valid_out;

    // Class names for display
    // 0=Normal, 1=Peak Load, 2=Voltage Drop,
    // 3=Phase Imbalance, 4=Overheating Risk

    fault_detector uut (
        .clk(clk), .reset(reset),
        .power_in(power_in),
        .voltage_in(voltage_in),
        .current_in(current_in),
        .fault_class(fault_class),
        .valid_out(valid_out)
    );

    initial clk = 0;
    always #5 clk = ~clk;

    // Task to apply input and check output
    // Q8.8: multiply real value by 256
    task apply_test;
        input [15:0] p, v, c;
        input [2:0]  expected;
        input [8*20:1] label;
        begin
            power_in   = p;
            voltage_in = v;
            current_in = c;
            repeat(12) @(posedge clk);
            $display("%-20s | P=%4d V=%5d I=%4d | Got=%0d Exp=%0d | %s",
                label, p>>8, v>>8, c>>8,
                fault_class, expected,
                (fault_class===expected) ? "PASS ✓" : "FAIL ✗");
        end
    endtask

    initial begin
        $dumpfile("dump.vcd");
        $dumpvars(0, tb_fault_detector);

        reset=1; power_in=0; voltage_in=0; current_in=0;
        repeat(3) @(posedge clk);
        reset=0;

        $display("\n====== Smart Home Fault Detector Testbench ======");
        $display("%-20s | %-20s | %-15s | %s",
                 "Test Case","Inputs","Result","Status");
        $display("─────────────────────────────────────────────────────────");

        // Test 1: Normal (P=1.5kW, V=238V, I=7A)
        // Q8.8: 1.5*256=384, 238*256=60928, 7*256=1792
        apply_test(16'd384,  16'd60928, 16'd1792, 3'd0, "Normal");

        // Test 2: Peak Load (P=4.0kW, V=242V, I=17A)
        // Q8.8: 4*256=1024, 242*256=61952, 17*256=4352
        apply_test(16'd1024, 16'd61952, 16'd4352, 3'd1, "Peak Load");

        // Test 3: Voltage Drop (P=2.0kW, V=230V, I=9A)
        // Q8.8: 2*256=512, 230*256=58880, 9*256=2304
        apply_test(16'd512,  16'd58880, 16'd2304, 3'd2, "Voltage Drop");

        // Test 4: Phase Imbalance (P=2.5kW, V=248V, I=12A)
        // Q8.8: 2.5*256=640, 248*256=63488, 12*256=3072
        apply_test(16'd640,  16'd63488, 16'd3072, 3'd3, "Phase Imbalance");

        // Test 5: Overheating Risk (P=2.8kW, V=238V, I=16A)
        // Q8.8: 2.8*256=717, 238*256=60928, 16*256=4096
        apply_test(16'd717,  16'd60928, 16'd4096, 3'd4, "Overheating Risk");

        // Test 6: Another Normal case (P=0.5kW, V=240V, I=2A)
        apply_test(16'd128,  16'd61440, 16'd512,  3'd0, "Normal (low load)");

        // Test 7: High Peak Load (P=6.0kW, V=243V, I=25A)
        apply_test(16'd1536, 16'd62208, 16'd6400, 3'd1, "High Peak Load");

        $display("─────────────────────────────────────────────────────────");
        $display("Simulation Complete!");
        #100 $finish;
    end

endmodule
