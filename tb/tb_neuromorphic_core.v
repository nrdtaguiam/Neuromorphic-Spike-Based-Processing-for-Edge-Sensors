`timescale 1ns / 1ps

module tb_neuromorphic_core;

    // Parameters
    localparam THRESHOLD = 16'h0FFF; // 4095
    localparam REST_POTENTIAL = 16'h0000;
    
    // Inputs to DUT
    reg         clk;
    reg         rst_n;
    reg         event_val;
    reg [2:0]   event_addr;
    reg [7:0]   event_weight;
    reg [7:0]   decay_constant;
    reg         leak_en;
    
    // Outputs from DUT
    wire [7:0]   spike_out_bus;
    wire [127:0] v_memb_bus;
    
    // Instantiate DUT
    neuromorphic_core #(
        .THRESHOLD(THRESHOLD),
        .REST_POTENTIAL(REST_POTENTIAL)
    ) dut (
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
    
    // Clock generation (50 MHz, 20ns period)
    always #10 clk = ~clk;
    
    // Helper function to extract membrane potential for monitoring
    function [15:0] get_v_memb(input [2:0] index);
        case (index)
            3'd0: get_v_memb = v_memb_bus[15:0];
            3'd1: get_v_memb = v_memb_bus[31:16];
            3'd2: get_v_memb = v_memb_bus[47:32];
            3'd3: get_v_memb = v_memb_bus[63:48];
            3'd4: get_v_memb = v_memb_bus[79:64];
            3'd5: get_v_memb = v_memb_bus[95:80];
            3'd6: get_v_memb = v_memb_bus[111:96];
            3'd7: get_v_memb = v_memb_bus[127:112];
        endcase
    endfunction
    
    // Spike counter for verification
    reg [7:0] spike_count_5;
    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            spike_count_5 <= 8'd0;
        end else begin
            if (spike_out_bus[5]) begin
                spike_count_5 <= spike_count_5 + 8'd1;
            end
        end
    end
    
    integer i;
    integer timeout_cnt;
    
    initial begin
        // Initialize inputs
        clk = 0;
        rst_n = 0;
        event_val = 0;
        event_addr = 0;
        event_weight = 0;
        decay_constant = 8'd20; // Decay by 20 units per tick
        leak_en = 0;
        
        // VCD file dump
        $dumpfile("simulation.vcd");
        $dumpvars(0, tb_neuromorphic_core);
        
        $display("[TB] Starting Neuromorphic Core Testbench Simulation...");
        
        // Apply reset
        #100;
        rst_n = 1;
        $display("[TB] Reset released at time %t", $time);
        #40;
        
        // ==========================================
        // PHASE 1: Low-activity background events
        // ==========================================
        $display("\n--- PHASE 1: Low-activity Background Events ---");
        
        // Inject sparse spikes on neuron 0 and 3
        // Since there is a leakage step, they should decay
        // Event 1: Neuron 0 gets +100
        @(posedge clk);
        event_val = 1; event_addr = 3'd0; event_weight = 8'd100;
        @(posedge clk);
        event_val = 0;
        #1;
        $display("[TB] t=%t: Injected spike to Neuron 0 (weight=+100). V_memb[0]=%d", $time, get_v_memb(3'd0));
        
        // Wait 100ns (5 cycles), trigger leakage
        repeat(4) @(posedge clk);
        leak_en = 1;
        @(posedge clk);
        leak_en = 0;
        #1;
        $display("[TB] t=%t: Triggered leakage. V_memb[0]=%d (after decay)", $time, get_v_memb(3'd0));
        
        // Event 2: Neuron 3 gets +50
        @(posedge clk);
        event_val = 1; event_addr = 3'd3; event_weight = 8'd50;
        @(posedge clk);
        event_val = 0;
        #1;
        $display("[TB] t=%t: Injected spike to Neuron 3 (weight=+50). V_memb[3]=%d", $time, get_v_memb(3'd3));
        
        // Wait 100ns (5 cycles), trigger leakage
        repeat(4) @(posedge clk);
        leak_en = 1;
        @(posedge clk);
        leak_en = 0;
        #1;
        $display("[TB] t=%t: Triggered leakage. V_memb[3]=%d, V_memb[0]=%d", $time, get_v_memb(3'd3), get_v_memb(3'd0));

        // Inject negative weight to Neuron 1 to show clamping at REST_POTENTIAL (0)
        @(posedge clk);
        event_val = 1; event_addr = 3'd1; event_weight = -8'd50; // -50
        @(posedge clk);
        event_val = 0;
        #1;
        $display("[TB] t=%t: Injected negative weight to Neuron 1 (weight=-50). V_memb[1]=%d (should clamp to 0)", $time, get_v_memb(3'd1));

        #200;
        
        // ==========================================
        // PHASE 2: High-frequency target detection
        // ==========================================
        $display("\n--- PHASE 2: High-frequency Active Target Detection Burst on Neuron 5 ---");
        // We will send 36 consecutive positive spikes with weight +120 to Neuron 5
        // 36 * 120 = 4320, which exceeds THRESHOLD (4095).
        // Since there is no leak_en during this phase, it should fire.
        spike_count_5 = 0;
        for (i = 0; i < 36; i = i + 1) begin
            @(posedge clk);
            event_val = 1; event_addr = 3'd5; event_weight = 8'd120;
            #1; // Wait for update
            if (i % 5 == 0) begin
                $display("[TB] t=%t: Step %0d: Injected weight +120. V_memb[5]=%d, spike_out[5]=%b", $time, i, get_v_memb(3'd5), spike_out_bus[5]);
            end
        end
        @(posedge clk);
        event_val = 0;
        
        // Let it run a few cycles to capture spike output propagation
        repeat(5) @(posedge clk);
        #1;
        
        if (spike_count_5 > 0) begin
            $display("[TB] SUCCESS: Spike detected on Neuron 5! Total spikes counted: %0d", spike_count_5);
            $display("[TB] Post-spike state: V_memb[5]=%d (should be 0), spike_out[5]=%b", get_v_memb(3'd5), spike_out_bus[5]);
        end else begin
            $display("[TB] ERROR: No spike detected on Neuron 5 during first burst!");
        end
        
        // Let's do another target detection cycle to show repeated firing
        $display("\n--- SECOND BURST on Neuron 5 ---");
        spike_count_5 = 0;
        for (i = 0; i < 36; i = i + 1) begin
            @(posedge clk);
            event_val = 1; event_addr = 3'd5; event_weight = 8'd120;
        end
        @(posedge clk);
        event_val = 0;
        
        repeat(5) @(posedge clk);
        #1;
        
        if (spike_count_5 > 0) begin
            $display("[TB] SUCCESS: Second spike detected on Neuron 5! Total spikes counted: %0d", spike_count_5);
            $display("[TB] Post-spike state 2: V_memb[5]=%d, spike_out[5]=%b", get_v_memb(3'd5), spike_out_bus[5]);
        end else begin
            $display("[TB] ERROR: No spike detected on second burst!");
        end

        // ==========================================
        // PHASE 3: Relaxation and Decay
        // ==========================================
        $display("\n--- PHASE 3: Relaxation and Decay ---");
        // Neuron 0 still has some charge. Let's decay it to 0.
        $display("[TB] Pre-decay V_memb[0]=%d", get_v_memb(3'd0));
        timeout_cnt = 0;
        while (get_v_memb(3'd0) > 0 && timeout_cnt < 100) begin
            @(posedge clk);
            leak_en = 1;
            @(posedge clk);
            leak_en = 0;
            #1; // Wait for update
            $display("[TB] Decay step. V_memb[0]=%d", get_v_memb(3'd0));
            timeout_cnt = timeout_cnt + 1;
        end
        
        if (timeout_cnt >= 100) begin
            $display("[TB] ERROR: Timeout in decay loop!");
        end else begin
            $display("[TB] Neuron 0 fully decayed to %d", get_v_memb(3'd0));
        end
        
        #200;
        $display("[TB] Simulation completed successfully!");
        $finish;
    end

endmodule
