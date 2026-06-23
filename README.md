# Smart-Traffic-Control-using-CTM-and-ALINEA
MATLAB traffic simulation project comparing a no-control Cell Transmission Model with an ALINEA ramp metering strategy, including density, flow, queue, emissions, congestion, and speed visualizations.
# Project Description

This project implements a macroscopic traffic flow simulation using the Cell Transmission Model (CTM). The system divides a road segment into discrete cells and simulates the evolution of traffic density, flow, queues, and congestion over time.

The project also includes an ALINEA ramp metering controller, which adjusts the admitted on-ramp flow based on the measured traffic density. This allows the user to compare uncontrolled traffic behavior against a feedback-controlled traffic management strategy.

A pop-up interface allows users to configure the simulation parameters, including the number of road cells, on-ramp locations, off-ramp location, cell length, and optional traffic affectation conditions. The simulation generates plots for density, flow, queue length, speed, fuel consumption, CO2 emissions, congestion exposure, and an optional animated visualization of traffic evolution.

## Features

- Interactive MATLAB pop-up input window
- Configurable number of road cells
- Support for up to three on-ramps
- Support for one off-ramp
- Optional affected traffic cell with severity factor
- Baseline CTM simulation without control
- ALINEA ramp metering control simulation
- Total Time Spent (TTS) performance comparison
- Queue length analysis
- Density and flow visualization
- Speed maps
- Fuel consumption and CO2 emission indicators
- Optional animated traffic visualization

## Project Structure

```text
.
├── main_ctm_popup.m
├── run_ctm_alinea_project.m
├── simulate_ctm_traffic.m
└── README.md
```

### `main_ctm_popup.m`

Main entry point of the project. It opens a pop-up window where the user can define simulation parameters such as:

- Number of cells
- On-ramp positions
- Off-ramp position
- Cell length
- Affected cell
- Affectation start and end time
- Affectation severity

After validating the inputs, it calls the main simulation function.

### `run_ctm_alinea_project.m`

Core simulation file. It runs the traffic model in two scenarios:

1. No Control: standard CTM behavior without ramp metering.
2. ALINEA Control: CTM with feedback-based ramp metering.

It also computes and plots performance indicators such as:

- Mainline Total Time Spent
- Queue Total Time Spent
- Total system TTS
- Fuel consumption
- CO2 emissions
- Congestion exposure
- Speed distribution

### `simulate_ctm_traffic.m`

Optional visualization module. It animates the road cells over time and shows:

- Traffic density by cell
- On-ramp positions
- Off-ramp positions
- Ramp metering status
- Affected traffic cell, if configured
- Comparison between CTM and ALINEA control

## Requirements

- MATLAB
- No external MATLAB toolboxes are required for the basic simulation

## How to Run

1. Open MATLAB.
2. Place all project files in the same folder.
3. Run the following script:

```matlab
main_ctm_popup
```

4. Enter the desired parameters in the pop-up window.
5. Review the generated plots and choose whether to run the animation.

## Example Parameters

```matlab
Number of cells: 15
ON-ramp positions: [4 8 12]
OFF-ramp position: [10]
Cell length: 0.5
Affected cell: 0
Affectation start: 0
Affectation end: 0
Affectation severity: 1
```

To simulate an affected road segment, use an affected cell between `1` and `N`, define a start and end time step, and use a severity factor between `0` and `1`.

Example:

```matlab
Affected cell: 11
Affectation start: 40
Affectation end: 220
Affectation severity: 0.25
```

A lower severity factor represents a stronger reduction in receiving capacity.

## Methodology

The Cell Transmission Model represents the freeway as a sequence of cells. At each time step, traffic density is updated according to inflow, outflow, ramp inflow, and off-ramp flow.

The ALINEA controller uses a feedback law to regulate ramp inflow based on the difference between a desired density and the current measured density:

```matlab
r(k) = r(k-1) + Kr * (rho_star - rho(k))
```

This allows the ramp inflow to be restricted when the mainline becomes congested and increased when traffic conditions allow it.

## Outputs

The simulation produces:

- Density mesh plots
- Flow mesh plots
- Queue length comparison
- CO2 emission curves
- Fuel consumption curves
- Congestion exposure plots
- Speed heat maps
- Optional animated road-cell visualization

The command window also displays the Total Time Spent results for both scenarios.

## Possible Applications

- Smart traffic light and ramp metering studies
- Intelligent transportation systems
- Freeway congestion analysis
- Traffic control education
- MATLAB-based transportation modeling
- Comparison of controlled and uncontrolled traffic scenarios


## Future Improvements

- Add real traffic data calibration
- Include multiple off-ramps
- Add graphical user interface improvements
- Export simulation results to CSV or Excel
- Implement additional controllers such as PI, MPC, or reinforcement learning
- Add comparison with METANET or other traffic flow models
- Improve emission modeling with standard vehicle emission factors

## Author

Camila Andrea Martínez Montes 
// Miguel Angel Gonzalez Guevara
// Raghad Sleiman

## License

This project is intended for academic and educational purposes. Add a license file if you plan to publish or distribute it publicly.
