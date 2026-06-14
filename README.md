# Neuromorphic Spike Processor

A parametrizable, edge-processing Leaky Integrate-and-Fire (LIF) hardware neuron accelerator cluster implemented in Verilog. This project is structured for easy synthesis using the SkyWater 130nm PDK and cross-environment simulation using Icarus Verilog under Windows + WSL.

## 📂 Directory Structure

```txt
neuromorphic_spike_processor/
├── README.md               # Project documentation & execution guide
├── rtl/
│   ├── lif_neuron.v        # Parametrizable LIF neuron block (16-bit)
│   ├── neuron_layer.v      # Array of 8 neurons with digital routing matrix
│   └── neuromorphic_core.v # Top-level hardware wrapper
└── tb/
    ├── Makefile            # Cross-environment simulation Makefile
    └── tb_neuromorphic_core.v # Event-based verification testbench
```

## 🧠 Hardware Architecture

### 1. LIF Neuron Block (`lif_neuron.v`)
Models a Leaky Integrate-and-Fire neuron:
- **Parameters**: `THRESHOLD` (Default `16'h0FFF`) and `REST_POTENTIAL` (Default `16'h0000`).
- **Internal Potential**: Maintained inside a 16-bit register `V_memb`.
- **Signed Inputs**: Integrates 8-bit signed event `weight`. Clamps potential at `REST_POTENTIAL` to prevent runaway negative potentials during inhibitory synaptic events.
- **Leakage Decay**: Integrates `decay_constant` on active leakage steps (`leak_en`) when no spike occurs, clamping at rest potential.
- **Threshold Fire**: Instantaneously resets potential to `REST_POTENTIAL` and outputs a 1-bit `spike_out` pulse for exactly 1 clock cycle upon threshold crossing.

### 2. Multi-Neuron Layer (`neuron_layer.v`)
Integrates 8 LIF neurons in parallel. It includes a digital input routing system (demultiplexer) that parses incoming asynchronous event streams (`event_val`, `event_addr`, `event_weight`) and routes the incoming spikes to the correct neuron target.

---

## 🛠️ Verification & Simulation

A comprehensive testbench (`tb_neuromorphic_core.v`) stimulates the core through three distinct event phases:
1. **Low-Activity Background States**: Sparse spikes with leakage steps to verify charge decay.
2. **Inhibitory Clamping**: Verifies that negative weights are safely clamped to `REST_POTENTIAL`.
3. **High-Frequency Target Detection Burst**: Rapid, successive spikes targeting a single neuron to trigger firing, output spikes, and instant potential reset.

### Running the Simulation

The simulation is configured with a cross-environment Makefile located inside `tb/`. It automatically detects the host environment and prefixes Linux compiler calls with `wsl ` when executed from a Windows environment.

To run compilation and execute simulation from your terminal:

```bash
# Navigate to the testbench folder
cd tb

# Compile and run the simulation using make
# (Under Windows, this uses WSL automatically)
make
```

### Outputs
- **Standard Output**: Detailed print statement log documenting simulation time, injected weights, leakage steps, and neuron spike checks.
- **Waveform File**: A lightweight `simulation.vcd` is generated to inspect individual neuron membrane potentials over time in GTKWave.

To clean up compilation files:
```bash
make clean
```
