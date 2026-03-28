// ============================================================
// Edge AI Smart Home Electrical Fault Detector
// Fixed-Point Q8.8 MLP Hardware Accelerator
// Architecture: 3 -> 16 -> 8 -> 5 (5-class output)
// Classes: 0=Normal, 1=Peak Load, 2=Voltage Drop,
//          3=Phase Imbalance, 4=Overheating Risk
// ============================================================
`timescale 1ns/1ps

module fault_detector (
    input  wire        clk,
    input  wire        reset,
    input  wire [15:0] power_in,
    input  wire [15:0] voltage_in,
    input  wire [15:0] current_in,
    output reg  [2:0]  fault_class,
    output reg         valid_out
);

reg signed [15:0] p_n, v_n, c_n;
reg signed [31:0] h1_0,h1_1,h1_2,h1_3,h1_4,h1_5,h1_6,h1_7,
                  h1_8,h1_9,h1_10,h1_11,h1_12,h1_13,h1_14,h1_15;
reg signed [15:0] r1_0,r1_1,r1_2,r1_3,r1_4,r1_5,r1_6,r1_7,
                  r1_8,r1_9,r1_10,r1_11,r1_12,r1_13,r1_14,r1_15;
reg signed [31:0] h2_0,h2_1,h2_2,h2_3,h2_4,h2_5,h2_6,h2_7;
reg signed [15:0] r2_0,r2_1,r2_2,r2_3,r2_4,r2_5,r2_6,r2_7;
reg signed [31:0] h3_0,h3_1,h3_2,h3_3,h3_4;
reg valid_s1,valid_s2,valid_s3,valid_s4,valid_s5,valid_s6;
reg signed [31:0] mx;
reg [2:0] mi;

// ── STAGE 1: Normalise ────────────────────────────────────────────────────
always @(posedge clk or posedge reset) begin
    if (reset) begin p_n<=0;v_n<=0;c_n<=0;valid_s1<=0; end
    else begin
        p_n <= (($signed({1'b0,power_in})   - 16'sd280)  * 16'sd242) >>> 8;
        v_n <= (($signed({1'b0,voltage_in}) - 16'sd61655)* 16'sd79)  >>> 8;
        c_n <= (($signed({1'b0,current_in}) - 16'sd1185) * 16'sd58)  >>> 8;
        valid_s1 <= 1;
    end
end

// ── STAGE 2: Layer 1 MAC ──────────────────────────────────────────────────
always @(posedge clk or posedge reset) begin
    if (reset) begin
        h1_0<=0;h1_1<=0;h1_2<=0;h1_3<=0;h1_4<=0;h1_5<=0;h1_6<=0;h1_7<=0;
        h1_8<=0;h1_9<=0;h1_10<=0;h1_11<=0;h1_12<=0;h1_13<=0;h1_14<=0;h1_15<=0;
        valid_s2<=0;
    end else begin
        h1_0  <= (-16'sd154*p_n)+(-16'sd273*v_n)+(-16'sd223*c_n)+(32'sd37  <<< 8);
        h1_1  <= ( 16'sd158*p_n)+(-16'sd111*v_n)+( 16'sd286*c_n)+(-32'sd608<<< 8);
        h1_2  <= (-16'sd7  *p_n)+( 16'sd101*v_n)+(-16'sd14 *c_n)+(32'sd658 <<< 8);
        h1_3  <= (-16'sd44 *p_n)+(-16'sd333*v_n)+( 16'sd70 *c_n)+(32'sd538 <<< 8);
        h1_4  <= (-16'sd75 *p_n)+( 16'sd229*v_n)+( 16'sd74 *c_n)+(32'sd563 <<< 8);
        h1_5  <= (-16'sd202*p_n)+(-16'sd318*v_n)+(-16'sd169*c_n)+(-32'sd3  <<< 8);
        h1_6  <= ( 16'sd36 *p_n)+( 16'sd141*v_n)+(-16'sd405*c_n)+(32'sd66  <<< 8);
        h1_7  <= ( 16'sd242*p_n)+(-16'sd64 *v_n)+(-16'sd340*c_n)+(32'sd562 <<< 8);
        h1_8  <= (-32'sd118 <<< 8);
        h1_9  <= ( 16'sd319*p_n)+(-16'sd1  *v_n)+(-16'sd45 *c_n)+(-32'sd480<<< 8);
        h1_10 <= (-32'sd135 <<< 8);
        h1_11 <= ( 16'sd312*p_n)+( 16'sd147*v_n)+( 16'sd252*c_n)+(-32'sd428<<< 8);
        h1_12 <= ( 16'sd393*p_n)+(-16'sd29 *v_n)+( 16'sd62 *c_n)+(-32'sd457<<< 8);
        h1_13 <= (-16'sd65 *p_n)+(-16'sd73 *v_n)+(-16'sd9  *c_n)+(32'sd328 <<< 8);
        h1_14 <= (-16'sd73 *p_n)+( 16'sd9  *v_n)+( 16'sd313*c_n)+(-32'sd467<<< 8);
        h1_15 <= (-16'sd4  *p_n)+(-16'sd238*v_n)+(-16'sd24 *c_n)+(-32'sd289<<< 8);
        valid_s2 <= valid_s1;
    end
end

// ── STAGE 3: ReLU L1 ─────────────────────────────────────────────────────
always @(posedge clk or posedge reset) begin
    if (reset) begin
        r1_0<=0;r1_1<=0;r1_2<=0;r1_3<=0;r1_4<=0;r1_5<=0;r1_6<=0;r1_7<=0;
        r1_8<=0;r1_9<=0;r1_10<=0;r1_11<=0;r1_12<=0;r1_13<=0;r1_14<=0;r1_15<=0;
        valid_s3<=0;
    end else begin
        r1_0  <= h1_0[31]  ? 16'sd0 : h1_0[23:8];
        r1_1  <= h1_1[31]  ? 16'sd0 : h1_1[23:8];
        r1_2  <= h1_2[31]  ? 16'sd0 : h1_2[23:8];
        r1_3  <= h1_3[31]  ? 16'sd0 : h1_3[23:8];
        r1_4  <= h1_4[31]  ? 16'sd0 : h1_4[23:8];
        r1_5  <= h1_5[31]  ? 16'sd0 : h1_5[23:8];
        r1_6  <= h1_6[31]  ? 16'sd0 : h1_6[23:8];
        r1_7  <= h1_7[31]  ? 16'sd0 : h1_7[23:8];
        r1_8  <= h1_8[31]  ? 16'sd0 : h1_8[23:8];
        r1_9  <= h1_9[31]  ? 16'sd0 : h1_9[23:8];
        r1_10 <= h1_10[31] ? 16'sd0 : h1_10[23:8];
        r1_11 <= h1_11[31] ? 16'sd0 : h1_11[23:8];
        r1_12 <= h1_12[31] ? 16'sd0 : h1_12[23:8];
        r1_13 <= h1_13[31] ? 16'sd0 : h1_13[23:8];
        r1_14 <= h1_14[31] ? 16'sd0 : h1_14[23:8];
        r1_15 <= h1_15[31] ? 16'sd0 : h1_15[23:8];
        valid_s3 <= valid_s2;
    end
end

// ── STAGE 4: Layer 2 MAC ──────────────────────────────────────────────────
always @(posedge clk or posedge reset) begin
    if (reset) begin
        h2_0<=0;h2_1<=0;h2_2<=0;h2_3<=0;h2_4<=0;h2_5<=0;h2_6<=0;h2_7<=0;
        valid_s4<=0;
    end else begin
        h2_0 <= -16'sd107*r1_0 + -16'sd223*r1_1 +  16'sd371*r1_2 +  16'sd413*r1_3 +
                 16'sd624*r1_4 +  16'sd209*r1_5  +  16'sd144*r1_6 +  16'sd33*r1_7  +
                -16'sd670*r1_9 + -16'sd129*r1_11 + -16'sd593*r1_12+ -16'sd145*r1_13+
                (-32'sd154<<<8);
        h2_1 <=  16'sd272*r1_0 +  16'sd259*r1_1 + -16'sd77*r1_2  + -16'sd42*r1_3  +
                -16'sd681*r1_4 +  16'sd121*r1_5  +  16'sd77*r1_6  +  16'sd210*r1_7 +
                 16'sd1508*r1_9+  16'sd201*r1_11 +  16'sd950*r1_12+  16'sd488*r1_13+
                (32'sd201<<<8);
        h2_2 <=  16'sd185*r1_0 +  16'sd157*r1_1 +  16'sd15*r1_2  +  16'sd7*r1_3   +
                -16'sd337*r1_4 +  16'sd167*r1_5  +  16'sd64*r1_6  +  16'sd260*r1_7 +
                 16'sd701*r1_9 +  16'sd327*r1_11 +  16'sd669*r1_12+  16'sd185*r1_13+
                (32'sd134<<<8);
        h2_3 <=  16'sd354*r1_0 + -16'sd28*r1_1  + -16'sd243*r1_2 +  16'sd142*r1_3 +
                -16'sd2975*r1_4+  16'sd362*r1_5  +  16'sd86*r1_6  + -16'sd181*r1_7 +
                 16'sd9*r1_9   + -16'sd85*r1_11  + -16'sd44*r1_12 +  16'sd759*r1_13+
                (-32'sd531<<<8);
        h2_4 <= -16'sd256*r1_0 + -16'sd82*r1_1  +  16'sd87*r1_2  +  16'sd535*r1_3 +
                -16'sd113*r1_4 + -16'sd124*r1_5  +  16'sd642*r1_6 +  16'sd100*r1_7 +
                -16'sd357*r1_9 +  16'sd394*r1_11 + -16'sd214*r1_12+ -16'sd509*r1_13+
                (-32'sd89<<<8);
        h2_5 <=  16'sd170*r1_0 + -16'sd71*r1_1  +  16'sd228*r1_2 + -16'sd162*r1_3 +
                 16'sd601*r1_4 + -16'sd69*r1_5   + -16'sd626*r1_6 +  16'sd123*r1_7 +
                 16'sd26*r1_9  + -16'sd49*r1_11  +  16'sd230*r1_12+ -16'sd786*r1_13+
                (-32'sd94<<<8);
        h2_6 <=  16'sd21*r1_0  + -16'sd451*r1_1 +  16'sd328*r1_2 +  16'sd358*r1_3 +
                 16'sd63*r1_4  + -16'sd72*r1_5   +  16'sd243*r1_6 +  16'sd911*r1_7 +
                -16'sd319*r1_9 + -16'sd190*r1_11 + -16'sd241*r1_12+ -16'sd20*r1_13 +
                (32'sd27<<<8);
        h2_7 <= -16'sd127*r1_0 + -16'sd536*r1_1 +  16'sd265*r1_2 +  16'sd226*r1_3 +
                 16'sd158*r1_4 + -16'sd60*r1_5   +  16'sd90*r1_6  +  16'sd756*r1_7 +
                -16'sd624*r1_9 + -16'sd119*r1_11 + -16'sd478*r1_12+ -16'sd31*r1_13 +
                (-32'sd99<<<8);
        valid_s4 <= valid_s3;
    end
end

// ── STAGE 5: ReLU L2 ─────────────────────────────────────────────────────
always @(posedge clk or posedge reset) begin
    if (reset) begin
        r2_0<=0;r2_1<=0;r2_2<=0;r2_3<=0;r2_4<=0;r2_5<=0;r2_6<=0;r2_7<=0;
        valid_s5<=0;
    end else begin
        r2_0 <= h2_0[31] ? 16'sd0 : h2_0[23:8];
        r2_1 <= h2_1[31] ? 16'sd0 : h2_1[23:8];
        r2_2 <= h2_2[31] ? 16'sd0 : h2_2[23:8];
        r2_3 <= h2_3[31] ? 16'sd0 : h2_3[23:8];
        r2_4 <= h2_4[31] ? 16'sd0 : h2_4[23:8];
        r2_5 <= h2_5[31] ? 16'sd0 : h2_5[23:8];
        r2_6 <= h2_6[31] ? 16'sd0 : h2_6[23:8];
        r2_7 <= h2_7[31] ? 16'sd0 : h2_7[23:8];
        valid_s5 <= valid_s4;
    end
end

// ── STAGE 6: Layer 3 MAC (8->5) ──────────────────────────────────────────
always @(posedge clk or posedge reset) begin
    if (reset) begin
        h3_0<=0;h3_1<=0;h3_2<=0;h3_3<=0;h3_4<=0;valid_s6<=0;
    end else begin
        h3_0 <=  16'sd150*r2_0  + -16'sd1343*r2_1 + -16'sd401*r2_2 +
                -16'sd866*r2_3  +  16'sd267*r2_4   + -16'sd379*r2_5 +
                 16'sd219*r2_6  +  16'sd330*r2_7   + (32'sd142<<<8);
        h3_1 <= -16'sd721*r2_0  +  16'sd116*r2_1  +  16'sd245*r2_2 +
                -16'sd727*r2_3  + -16'sd119*r2_4   + -16'sd53*r2_5  +
                 16'sd505*r2_6  +  16'sd102*r2_7   + (-32'sd126<<<8);
        h3_2 <= -16'sd402*r2_0  +  16'sd195*r2_1  +  16'sd119*r2_2 +
                 16'sd835*r2_3  + -16'sd258*r2_4   + -16'sd618*r2_5 +
                 16'sd135*r2_6  + -16'sd89*r2_7    + (32'sd52<<<8);
        h3_3 <= -16'sd46*r2_0   +  16'sd483*r2_1  + -16'sd425*r2_2 +
                 16'sd0*r2_3    + -16'sd2200*r2_4  +  16'sd453*r2_5 +
                -16'sd180*r2_6  +  16'sd110*r2_7   + (-32'sd171<<<8);
        h3_4 <=  16'sd1182*r2_0 + -16'sd237*r2_1  +  16'sd126*r2_2 +
                 16'sd180*r2_3  +  16'sd307*r2_4   +  16'sd344*r2_5 +
                -16'sd2512*r2_6 + -16'sd3308*r2_7  + (32'sd339<<<8);
        valid_s6 <= valid_s5;
    end
end

// ── STAGE 7: Argmax ───────────────────────────────────────────────────────
always @(posedge clk or posedge reset) begin
    if (reset) begin fault_class<=0; valid_out<=0; mx<=0; mi<=0; end
    else begin
        mx = h3_0; mi = 3'd0;
        if (h3_1 > mx) begin mx = h3_1; mi = 3'd1; end
        if (h3_2 > mx) begin mx = h3_2; mi = 3'd2; end
        if (h3_3 > mx) begin mx = h3_3; mi = 3'd3; end
        if (h3_4 > mx) begin mx = h3_4; mi = 3'd4; end
        fault_class <= mi;
        valid_out   <= valid_s6;
    end
end

endmodule
