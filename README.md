\# CFRP Pyrolysis Waste Heat Recovery Using Rankine Cycle and Heat Exchanger Comparison



\## Project Overview



This project simulates a waste heat recovery system for a CFRP pyrolysis process. The objective is to recover part of the thermal energy available in the hot exhaust gas and reuse it through a Rankine cycle.



The MATLAB model estimates the available exhaust heat, recovered heat, Rankine cycle net power, and compares four heat exchanger configurations using the same performance and feasibility criteria.



\## Objective



The main goal is to reduce wasted energy from the CFRP pyrolysis exhaust stream by integrating a heat exchanger with a Rankine cycle.



The model evaluates:



\* Available heat in the exhaust gas

\* Recovered heat transferred to the Rankine cycle

\* Net useful power from the Rankine cycle

\* Required heat exchanger area

\* Pressure drop

\* Flow velocity or mass velocity

\* Heat exchanger size

\* Overall feasibility of each exchanger design



\## System Description



The waste heat recovery system uses a hot exhaust gas stream from CFRP pyrolysis. This hot stream transfers heat to the Rankine working fluid through a heat exchanger. The Rankine cycle then converts part of the recovered heat into useful mechanical power.



The exhaust gas inlet temperature used in the current model is approximately:



```text

509.13 °C

```



The model estimates the exhaust gas outlet temperature after heat recovery and calculates the Rankine cycle performance.



\## Heat Exchanger Designs Compared



The MATLAB code compares four heat exchanger configurations:



1\. Single Shell-and-Tube Heat Exchanger

2\. Multi-Shell Shell-and-Tube Heat Exchanger

3\. Crossflow Tube Bank Heat Exchanger

4\. Plate-Fin Heat Exchanger



Each design is evaluated using the same general criteria:



\* Heat transfer area coverage

\* Gas-side pressure drop

\* Tube/steam-side pressure drop

\* Gas velocity or mass velocity

\* Estimated size or volume

\* Practical feasibility

\* Final decision score



\## Main MATLAB Files



| File                    | Purpose                                                                                           |

| ----------------------- | ------------------------------------------------------------------------------------------------- |

| `MAIN.m`                | Runs the full waste heat recovery model and final comparison                                      |

| `inputs.m`              | Defines input parameters for exhaust gas, Rankine cycle, and heat exchanger assumptions           |

| `state\_points3.m`       | Calculates Rankine cycle state points and cycle performance                                       |

| `heat\_exchanger2.m`     | Calculates recovered heat, gas outlet temperature, heat exchanger duties, LMTD, and required area |

| `hx\_mechanical\_TEMA2.m` | Evaluates a single shell-and-tube heat exchanger design                                           |

| `hx\_multishell\_TEMA3.m` | Evaluates a multi-shell shell-and-tube design                                                     |

| `hx\_crossflow\_bank.m`   | Evaluates a crossflow tube bank heat exchanger                                                    |

| `hx\_platefin.m`         | Evaluates a compact plate-fin heat exchanger                                                      |

| `parametric\_study.m`    | Runs parameter sweeps for Rankine cycle pressure, temperature, and condenser pressure             |

| `XSteam.m`              | Provides water and steam property calculations                                                    |



\## Current Simulation Results



The current model gives the following main system results:



```text

Available Heat: 11116.65 kW

Recovered Heat: 9449.15 kW

Net Power: 2783.66 kW

Thermal Efficiency: 29.46%

Required Total Heat Exchanger Area: 1351.16 m²

Estimated Gas Outlet Temperature: 246.37 °C

Minimum Pinch Estimate: 59.13 °C

```



\## Final Heat Exchanger Selection



After applying feasibility screening, the recommended design from the current model is:



```text

Multi-Shell Shell-and-Tube Heat Exchanger

```



This design was selected because it satisfies the required heat transfer area while keeping gas velocity and pressure drop within acceptable limits.



The screening result can be summarized as:



| Design                     | Result                          | Main Reason                                                                          |

| -------------------------- | ------------------------------- | ------------------------------------------------------------------------------------ |

| Single Shell-and-Tube      | Rejected                        | Excessive gas-side pressure drop and gas velocity                                    |

| Multi-Shell Shell-and-Tube | Selected / feasible with review | Meets area, velocity, and pressure-drop requirements, but has large installed volume |

| Crossflow Tube Bank        | Rejected                        | Insufficient heat transfer area                                                      |

| Plate-Fin                  | Feasible with review            | Compact, but geometry requires practical redesign                                    |



\## Generated Outputs



The model generates several figures, including:



\* Rankine cycle parameter sweeps

\* Shell-and-tube sizing plots

\* Crossflow heat exchanger plots

\* Plate-fin heat exchanger correlation plot

\* Final heat exchanger score comparison

\* Waste heat recovery summary

\* Pressure drop comparison



The code also exports a comparison table:



```text

hx\_comparison\_results.csv

```



\## How to Run



1\. Open MATLAB.

2\. Set the current folder to the project folder.

3\. Make sure all `.m` files are in the same folder.

4\. Run:



```matlab

MAIN

```



The program will calculate the Rankine cycle, evaluate the four heat exchanger designs, print the final comparison table, generate figures, and export the CSV results.



\## Limitations



This is a preliminary academic simulation, not a final industrial design.



Important limitations include:



\* The heat exchanger sizing is based on simplified engineering correlations.

\* Exhaust gas properties are approximated.

\* Fouling, tar formation, and particulate blockage from pyrolysis exhaust are not fully modeled.

\* Detailed mechanical design, material selection, thermal stress, cleaning access, and manufacturing constraints are not fully included.

\* Economic cost optimization is not yet included.

\* The plate-fin exchanger shows compact potential, but its geometry requires further modular redesign.

\* The multi-shell exchanger is technically feasible in the model, but its installed volume is large and should be reviewed for cost and layout practicality.



\## Conclusion



The MATLAB model shows that significant waste heat can be recovered from the CFRP pyrolysis exhaust stream. The recovered heat can be used in a Rankine cycle to produce useful power.



Among the four heat exchanger configurations tested, the multi-shell shell-and-tube exchanger is the safest conservative option in the current model because it meets the main thermal and hydraulic feasibility checks. However, the design is bulky, and compact alternatives such as plate-fin heat exchangers should be studied further with more detailed geometry, fouling, manufacturability, and cost constraints.



