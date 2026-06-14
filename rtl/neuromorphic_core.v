`timescale 1ns / 1ps

module neuromorphic_core #(
    parameter [15:0] THRESHOLD = 16'h0FFF,
    parameter [15:0] REST_POTENTIAL = 16'h0000
) (
    input  wire         clk,
    input  wire         rst_n,
    
    // Asynchronous Event Interface (AER-like input)
    input  wire         event_val,
    input  wire [2:0]   event_addr,
    input  wire [7:0]   event_weight,
    
    // Global parameters
    input  wire [7:0]   decay_constant,
    input  wire         leak_en,
    
    // Outputs
    output wire [7:0]   spike_out_bus,
    output wire [127:0] v_memb_bus
);

    // Instantiate the multi-neuron processing layer
    neuron_layer #(
        .THRESHOLD(THRESHOLD),
        .REST_POTENTIAL(REST_POTENTIAL)
    ) u_neuron_layer (
        .clk(clk),
        .rst_n(rst_n),
        .event_val(event_val),
        .event_addr(event_addr),
        .event_weight(event_weight),
        .decay_constant(decay_constant),
        .leak_en(leak_en),
        .spike_out_bus(spike_out_bus),
        .v_memb_bus(v_memb_bus)
    );

endmodule
