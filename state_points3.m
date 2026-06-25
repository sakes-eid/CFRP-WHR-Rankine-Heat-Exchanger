function steam = state_points3(inp)
% State 1: Turbine Inlet
steam.h1 = XSteam('h_pT', inp.P_high, inp.T_steam_in);
steam.s1 = XSteam('s_pT', inp.P_high, inp.T_steam_in);
steam.T1 = inp.T_steam_in;

% State 2: Turbine Exit
sg2 = XSteam('sV_p', inp.P_low);
hf2 = XSteam('hL_p', inp.P_low);
hg2 = XSteam('hV_p', inp.P_low);
T_sat_low = XSteam('Tsat_p', inp.P_low);

steam.s2s = steam.s1;
if steam.s2s >= sg2
    steam.T2s = find_T_from_s_p(steam.s2s, inp.P_low, T_sat_low, 700);
    steam.h2s = XSteam('h_pT', inp.P_low, steam.T2s);
else
    x2s = (steam.s2s - XSteam('sL_p', inp.P_low)) / (sg2 - XSteam('sL_p', inp.P_low));
    steam.h2s = hf2 + x2s*(hg2 - hf2);
    steam.T2s = T_sat_low;
end

steam.h2 = steam.h1 - inp.eta_turbine*(steam.h1 - steam.h2s);
steam.x2 = (steam.h2 - hf2) / (hg2 - hf2);
if steam.x2 > 1, steam.x2 = 1; end

% State 3 & 4: Condenser & Pump
steam.h3 = hf2; steam.T3 = T_sat_low;
v3 = XSteam('vL_p', inp.P_low);
w_pump_s = v3 * (inp.P_high - inp.P_low) * 100;
steam.w_pump = w_pump_s / inp.eta_pump;
steam.h4 = steam.h3 + steam.w_pump;

% Performance Metrics
steam.q_in = steam.h1 - steam.h4;
steam.w_turbine = steam.h1 - steam.h2;
steam.w_net = steam.w_turbine - steam.w_pump;
steam.eta_thermal = steam.w_net / steam.q_in;

Q_HX = 0.85 * inp.m_dot_gas * inp.Cp_gas * (inp.T_gas_in - inp.T_gas_out_min);
steam.m_dot = Q_HX / steam.q_in;
steam.W_net_kW = steam.m_dot * steam.w_net;

% Note: T-s plotting logic removed for brevity; keep in separate visualizer function if needed.
end

% Bisection helper
function T = find_T_from_s_p(s_target, P, Tmin, Tmax)
for k = 1:80
    Tmid = 0.5*(Tmin+Tmax);
    if XSteam('s_pT', P, Tmid) < s_target, Tmin = Tmid; else, Tmax = Tmid; end
end
T = 0.5*(Tmin+Tmax);
end