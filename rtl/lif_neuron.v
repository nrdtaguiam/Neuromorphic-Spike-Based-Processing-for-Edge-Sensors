`timescale 1ns / 1ps

module lif_neuron #(
    parameter [15:0] THRESHOLD = 16'h0FFF,
    parameter [15:0] REST_POTENTIAL = 16'h0000
) (
    input  wire        clk,
    input  wire        rst_n,
    input  wire        spike_in,
    input  wire [7:0]  weight,
    input  wire [7:0]  decay_constant,
    input  wire        leak_en,
    output reg         spike_out,
    output reg  [15:0] V_memb
);

    // Sign-extended weight to 16 bits
    wire signed [15:0] weight_ext = {{8{weight[7]}}, weight};
    
    // 17-bit signed arithmetic to prevent overflow/underflow wrap-around
    wire signed [16:0] v_memb_signed = $signed({1'b0, V_memb});
    wire signed [16:0] v_integrated = v_memb_signed + $signed({{1{weight_ext[15]}}, weight_ext});
    
    // Leakage subtraction (decay is unsigned, so we do unsigned subtraction)
    wire [15:0] decay_ext = {8'b0, decay_constant};

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            V_memb    <= REST_POTENTIAL;
            spike_out <= 1'b0;
        end else begin
            if (spike_out) begin
                // One clock cycle after firing, we ensure we are back at the rest potential
                // and clear the spike output. This acts as a 1-cycle refractory period.
                V_memb    <= REST_POTENTIAL;
                spike_out <= 1'b0;
            end else if (spike_in) begin
                // Integrate the incoming event spike weight
                if (v_integrated >= $signed({1'b0, THRESHOLD})) begin
                    // Firing condition: Reset membrane potential instantly and emit spike
                    V_memb    <= REST_POTENTIAL;
                    spike_out <= 1'b1;
                end else if (v_integrated < $signed({1'b0, REST_POTENTIAL})) begin
                    // Clamp to rest potential to prevent negative runaway state
                    V_memb    <= REST_POTENTIAL;
                    spike_out <= 1'b0;
                end else begin
                    V_memb    <= v_integrated[15:0];
                    spike_out <= 1'b0;
                end
            end else if (leak_en) begin
                // Leakage decay: decrease membrane potential if no spike occurs
                if (V_memb > decay_ext) begin
                    if ((V_memb - decay_ext) < REST_POTENTIAL) begin
                        V_memb <= REST_POTENTIAL;
                    end else begin
                        V_memb <= V_memb - decay_ext;
                    end
                end else begin
                    V_memb    <= REST_POTENTIAL;
                end
                spike_out <= 1'b0;
            end else begin
                // Hold potential
                spike_out <= 1'b0;
            end
        end
    end

endmodule
