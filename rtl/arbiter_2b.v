`timescale 1ns/1ps

// =============================================================================
// Application-Oriented 2-Bit Radiation-Hardened, Glitch-Filtered,
// Break-Before-Make (BBM) Bus Arbiter
//
// 100% Combinational | Zero Clock | Zero Reset | Zero Load Button
//
// Architecture:
//   Stage 1: Asymmetric Input EMI/Glitch Filter (x & DELY00(x)) ~20 ns
//   Stage 2: Triple Modular Redundancy (TMR) Arbitration Lanes (A, B, C)
//   Stage 3: Bitwise 3-of-3 Majority Voters (masks single-lane SET faults)
//   Stage 4: Hardware Mutual-Exclusion Interlock & Break-Before-Make (~20 ns)
// =============================================================================

(* keep_hierarchy = "yes" *)
module arbiter_lane_and (
    input  wire [1:0] req_in,
    output wire [1:0] g_out
);
    assign g_out[0] = req_in[0];
    assign g_out[1] = req_in[1] & ~req_in[0];
endmodule

(* keep_hierarchy = "yes" *)
module arbiter_lane_nor (
    input  wire [1:0] req_in,
    output wire [1:0] g_out
);
    assign g_out[0] = ~(~req_in[0]);
    assign g_out[1] = ~(req_in[0] | ~req_in[1]);
endmodule

(* keep_hierarchy = "yes" *)
module arbiter_lane_nand (
    input  wire [1:0] req_in,
    output wire [1:0] g_out
);
    wire n_r0 = ~req_in[0];
    wire n_g1 = ~(req_in[1] & n_r0);
    assign g_out[0] = ~n_r0;
    assign g_out[1] = ~n_g1;
endmodule

(* keep_hierarchy = "yes" *)
module tmr_voter_1b (
    input  wire a,
    input  wire b,
    input  wire c,
    output wire y
);
    assign y = (a & b) | (b & c) | (a & c);
endmodule

(* keep_hierarchy = "yes" *)
module mutex_interlock_2b (
    input  wire [1:0] in_g,
    output wire [1:0] out_g
);
    assign out_g[0] = in_g[0] & ~in_g[1];
    assign out_g[1] = in_g[1] & ~in_g[0];
endmodule

module arbiter_2b (
    input  wire [1:0] req,
    output wire [1:0] grant
);
    // Stage 1: Input Glitch-Suppression Filter (rejects positive EMI pulses < ~20 ns)
    wire [1:0] req_dly;
    wire [1:0] req_filt;

    DELY00 u_in_dly0 (.IN1(req[0]), .OUT1(req_dly[0]));
    DELY00 u_in_dly1 (.IN1(req[1]), .OUT1(req_dly[1]));

    assign req_filt[0] = req[0] & req_dly[0];
    assign req_filt[1] = req[1] & req_dly[1];

    // Stage 2: Three Independent Redundant Arbitration Lanes (TMR)
    wire [1:0] lane_a_g;
    wire [1:0] lane_b_g;
    wire [1:0] lane_c_g;

    arbiter_lane_and  u_lane_a (.req_in(req_filt), .g_out(lane_a_g));
    arbiter_lane_nor  u_lane_b (.req_in(req_filt), .g_out(lane_b_g));
    arbiter_lane_nand u_lane_c (.req_in(req_filt), .g_out(lane_c_g));

    // Stage 3: Bitwise TMR Majority Voters
    wire [1:0] voted_g;

    tmr_voter_1b u_voter0 (.a(lane_a_g[0]), .b(lane_b_g[0]), .c(lane_c_g[0]), .y(voted_g[0]));
    tmr_voter_1b u_voter1 (.a(lane_a_g[1]), .b(lane_b_g[1]), .c(lane_c_g[1]), .y(voted_g[1]));

    // Stage 4: Hardware Mutual-Exclusion Interlock & Break-Before-Make Output Guard
    wire [1:0] mutex_g;
    wire [1:0] grant_dly;

    mutex_interlock_2b u_mutex (.in_g(voted_g), .out_g(mutex_g));

    DELY00 u_out_dly0 (.IN1(mutex_g[0]), .OUT1(grant_dly[0]));
    DELY00 u_out_dly1 (.IN1(mutex_g[1]), .OUT1(grant_dly[1]));

    assign grant[0] = mutex_g[0] & grant_dly[0];
    assign grant[1] = mutex_g[1] & grant_dly[1];
endmodule
