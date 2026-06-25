% main.m — CFRP Pyrolysis Rankine WHR
clc; clear; close all;

% XSteam availability
if isempty(which('XSteam'))
    addpath(fullfile(fileparts(mfilename('fullpath')), 'XSteam'));
end

% 1. Initialization & Core Thermodynamics
inp = inputs();
steam = state_points3(inp);
hx = heat_exchanger2(inp, steam);

% 2. Mechanical Design Evaluations
mech  = hx_mechanical_TEMA2(hx, inp);
multi = hx_multishell_TEMA3(hx, inp, mech, steam);
cross = hx_crossflow_bank(hx, inp, steam);
pf    = hx_platefin(hx, inp, steam);

% 3. Parametric Studies
parametric_study();

% 4. Final Decision Output
disp('--- WHR SYSTEM SUMMARY ---');
fprintf('Available Heat: %.2f kW | Recovered: %.2f kW | Net Power: %.2f kW\n', ...
    inp.Q_available, hx.Q_HX, steam.W_net_kW);
fprintf('Thermal Eff: %.2f%% | Total HX Area: %.2f m²\n', steam.eta_thermal*100, hx.A_total);

scores = [mech.feasibility_score, multi.best_design.score, cross.feasibility_score, pf.feasibility_score];
labels = {'Single Shell S&T', 'Multi-Shell S&T', 'Crossflow Bank', 'Plate-Fin'};
[best_score, idx] = max(scores);
fprintf('\nRECOMMENDED DESIGN: %s (Score: %d/100)\n', labels{idx}, best_score);

% FINAL FIGURE INDEX SUMMARY
fprintf('\n  FIGURES GENERATED\n');
fprintf('  Fig 1 : HX Composite Curve — Pinch Diagram\n');
fprintf('  Fig 2 : Temperature Profile Along HX Length\n');
fprintf('  Fig 3 : Zone Heat Duties and Areas\n');
fprintf('  Fig 4 : T-s Diagram (Ideal vs Real Rankine Cycle)\n');
fprintf('  Fig 5 : Sweep — Turbine Inlet Pressure\n');
fprintf('  Fig 6 : Sweep — Steam Temperature T1\n');
fprintf('  Fig 7 : Sweep — Condenser Pressure\n');
fprintf('  Fig 8 : Sweep — Turbine Isentropic Efficiency\n');
fprintf('  Fig 9 : Sweep — HX Pinch ΔT_min\n');
fprintf('  Fig 10: 2D Contour Map η_th and Ẇ_net vs (P_high, T1)\n');

if multi.best_design.N_tot > 1
    fprintf('  Figs 11–14: CLOSED (single-shell rejected)\n');
else
    fprintf('  Fig 11: Tube Bundle Layout — Top View (TEMA)\n');
    fprintf('  Fig 12: Shell Diameter vs Tube Count — Sensitivity\n');
    fprintf('  Fig 13: Shell-Side Velocity vs Tube Count — Safe Region\n');
    fprintf('  Fig 14: Pressure Drop vs Tube Length — Engineering Tradeoff\n');
end
fprintf('  Fig 21: Crossflow Bank — Zukauskas Nu/h vs Re\n');
fprintf('  Fig 22: Crossflow Bank — Tube Layout Front View\n');
fprintf('  Fig 23: Crossflow Bank — Gas ΔP vs Number of Rows\n');
fprintf('  Fig 24: Crossflow Bank — U and Area Coverage vs N_rows\n');
fprintf('  Fig 25: PFHE — Manglik-Bergles j and f vs Re\n');
fprintf('  Fig 26: PFHE — Exploded Layer Stack (Isometric)\n');
fprintf('  Fig 27: PFHE — Gas ΔP and Volume vs N_layers\n');
fprintf('  Fig 28: PFHE — U and NTU vs Flow Length\n');
disp('Done.');