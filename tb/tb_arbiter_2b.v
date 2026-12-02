`timescale 1ns/1ps

module tb_arbiter_2b;
    reg  [1:0] req;
    wire [1:0] grant;

    integer tests;
    integer errors;
    integer mutex_glitches;
    integer i, j;
    reg [1:0] expected;
    reg       bbm_saw_deadtime;

    arbiter_2b uut (
        .req   (req),
        .grant (grant)
    );

`ifdef POSTLAYOUT_SDF
    initial begin
        $sdf_annotate("/home/suriya/OpenLane/designs/project_scl_cp8d/arbiter_2b/runs/RUN/results/sta/arbiter_2b_rt.sdf", uut);
    end
`endif

    // Continuous hardware mutual-exclusion monitor (active across all transitions)
    always @(grant) begin
        if (grant === 2'b11) begin
            $display("FAIL (MUTEX VIOLATION): grant=11 observed at t=%0t", $time);
            mutex_glitches = mutex_glitches + 1;
            errors = errors + 1;
        end
    end

    function [1:0] ref_model;
        input [1:0] r;
        begin
            case (r)
                2'b00: ref_model = 2'b00;
                2'b01: ref_model = 2'b01;
                2'b10: ref_model = 2'b10;
                2'b11: ref_model = 2'b01;
                default: ref_model = 2'bxx;
            endcase
        end
    endfunction

    task check_vector;
        input [1:0] vec;
        begin
            req = vec;
            #60; // > 2x DELY00 (~42 ns) settling margin
            expected = ref_model(vec);
            tests = tests + 1;

            if (grant !== expected) begin
                $display("FAIL: req=%b -> grant=%b (expected %b) at t=%0t", vec, grant, expected, $time);
                errors = errors + 1;
            end else if ((grant[0] & grant[1]) !== 1'b0) begin
                $display("FAIL (MUTEX): req=%b -> grant=%b at t=%0t", vec, grant, $time);
                errors = errors + 1;
            end else begin
                $display("PASS: req=%b -> grant=%b (expected %b) at t=%0t", vec, grant, expected, $time);
            end
        end
    endtask

    initial begin
        $dumpfile("tb_arbiter_2b.vcd");
        $dumpvars(0, tb_arbiter_2b);

        tests          = 0;
        errors         = 0;
        mutex_glitches = 0;
        req            = 2'b00;
        #60;

        $display("--- 1. Exhaustive Truth Table (4 vectors) ---");
        for (i = 0; i < 4; i = i + 1) begin
            check_vector(i[1:0]);
        end

        $display("--- 2. Exhaustive All State-to-State Transitions (16 transitions) ---");
        for (i = 0; i < 4; i = i + 1) begin
            for (j = 0; j < 4; j = j + 1) begin
                check_vector(i[1:0]);
                check_vector(j[1:0]);
            end
        end

`ifdef POSTLAYOUT_SDF
        $display("--- 3. Post-Layout SDF EMI Glitch-Suppression Test (10 ns pulse < ~20 ns DELY00) ---");
        req = 2'b00;
        #60;
        // Inject 10 ns spike on req[0]
        req = 2'b01;
        #10;
        req = 2'b00;
        #10;
        tests = tests + 1;
        if (grant !== 2'b00) begin
            $display("FAIL (GLITCH FILTER req[0]): grant=%b after 10 ns spike", grant);
            errors = errors + 1;
        end else begin
            $display("PASS (GLITCH FILTER req[0]): 10 ns EMI spike rejected -> grant=00");
        end
        #40;

        // Inject 10 ns spike on req[1]
        req = 2'b10;
        #10;
        req = 2'b00;
        #10;
        tests = tests + 1;
        if (grant !== 2'b00) begin
            $display("FAIL (GLITCH FILTER req[1]): grant=%b after 10 ns spike", grant);
            errors = errors + 1;
        end else begin
            $display("PASS (GLITCH FILTER req[1]): 10 ns EMI spike rejected -> grant=00");
        end
        #40;

        $display("--- 4. Post-Layout SDF Break-Before-Make (BBM) Dead-Time Test (10 -> 11) ---");
        req = 2'b10;
        #60;
        // Switch higher-priority req[0] ON while req[1] stays ON
        req = 2'b11;
        #35; // After ~20 ns input filter + logic (~26 ns), grant[1] is 0 while output BBM DELY00 (~47 ns) holds grant[0] at 0
        tests = tests + 1;
        bbm_saw_deadtime = (grant === 2'b00);
        if (!bbm_saw_deadtime) begin
            $display("FAIL (BBM DEAD-TIME): expected grant=00 at +35 ns, got %b", grant);
            errors = errors + 1;
        end else begin
            $display("PASS (BBM DEAD-TIME): non-overlapping grant=00 dead-time verified at +35 ns");
        end
        #40;
        tests = tests + 1;
        if (grant !== 2'b01) begin
            $display("FAIL (BBM SETTLE): expected grant=01 after BBM dead-time, got %b", grant);
            errors = errors + 1;
        end else begin
            $display("PASS (BBM SETTLE): clean handover to grant=01 after dead-time");
        end
`endif

        $display("============================================");
        $display("SUMMARY: %0d/%0d checks passed (%0d errors, %0d mutex glitches)",
                 tests - errors, tests, errors, mutex_glitches);
        $display("============================================");
        if (errors != 0) $finish_and_return(1);
        $finish;
    end
endmodule
