`timescale 1ns / 1ps

module neuron_layer #(
    parameter [15:0] THRESHOLD = 16'h0FFF,
    parameter [15:0] REST_POTENTIAL = 16'h0000
) (
    input  wire         clk,
    input  wire         rst_n,
    
    // Event Input Stream
    input  wire         event_val,
    input  wire [2:0]   event_addr,
    input  wire [7:0]   event_weight,
    
    // Global leakage parameters
    input  wire [7:0]   decay_constant,
    input  wire         leak_en,
    
    // Outputs
    output wire [7:0]   spike_out_bus,
    output wire [127:0] v_memb_bus
);

    // Decode event validation and address to target correct neuron
    wire [7:0] neuron_spike_in;
    wire [7:0] neuron_weight [0:7];

    assign neuron_spike_in[0] = event_val && (event_addr == 3'd0);
    assign neuron_spike_in[1] = event_val && (event_addr == 3'd1);
    assign neuron_spike_in[2] = event_val && (event_addr == 3'd2);
    assign neuron_spike_in[3] = event_val && (event_addr == 3'd3);
    assign neuron_spike_in[4] = event_val && (event_addr == 3'd4);
    assign neuron_spike_in[5] = event_val && (event_addr == 3'd5);
    assign neuron_spike_in[6] = event_val && (event_addr == 3'd6);
    assign neuron_spike_in[7] = event_val && (event_addr == 3'd7);

    assign neuron_weight[0] = neuron_spike_in[0] ? event_weight : 8'd0;
    assign neuron_weight[1] = neuron_spike_in[1] ? event_weight : 8'd0;
    assign neuron_weight[2] = neuron_spike_in[2] ? event_weight : 8'd0;
    assign neuron_weight[3] = neuron_spike_in[3] ? event_weight : 8'd0;
    assign neuron_weight[4] = neuron_spike_in[4] ? event_weight : 8'd0;
    assign neuron_weight[5] = neuron_spike_in[5] ? event_weight : 8'd0;
    assign neuron_weight[6] = neuron_spike_in[6] ? event_weight : 8'd0;
    assign neuron_weight[7] = neuron_spike_in[7] ? event_weight : 8'd0;

    // Instantiate the 8 LIF neurons in parallel
    genvar g;
    generate
        for (g = 0; g < 8; g = g + 1) begin: neuron_inst
            lif_neuron #(
                .THRESHOLD(THRESHOLD),
                .REST_POTENTIAL(REST_POTENTIAL)
            ) u_lif (
                .clk(clk),
                .rst_n(rst_n),
                .spike_in(neuron_spike_in[g]),
                .weight(neuron_weight[g]),
                .decay_constant(decay_constant),
                .leak_en(leak_en),
                .spike_out(spike_out_bus[g]),
                .V_memb(v_memb_bus[16*g +: 16])
            );
        end
    endgenerate

endmodule
