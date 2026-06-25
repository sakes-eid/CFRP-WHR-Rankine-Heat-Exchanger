function hx = heat_exchanger2(inp, steam)
% Energy Balance
hx.Q_available = inp.Q_available;
hx.Q_HX = steam.m_dot * (steam.h1 - steam.h4);
hx.T_gas_out = inp.T_gas_in - hx.Q_HX / (inp.m_dot_gas * inp.Cp_gas);
hx.phi_recovery = hx.Q_HX / hx.Q_available;

% Zone Definitions
hf = XSteam('hL_p', inp.P_high);
hg = XSteam('hV_p', inp.P_high);
T_sat = XSteam('Tsat_p', inp.P_high);

hx.Q_eco = steam.m_dot * (hf - steam.h4);
hx.Q_evap = steam.m_dot * (hg - hf);
hx.Q_sup = steam.m_dot * (steam.h1 - hg);
hx.Q_total = hx.Q_eco + hx.Q_evap + hx.Q_sup;

% Temperature Profiles
T_gas_at_eco_start = inp.T_gas_in - (hx.Q_total) / (inp.m_dot_gas*inp.Cp_gas);
T_gas_at_evap_start = inp.T_gas_in - (hx.Q_sup+hx.Q_evap) / (inp.m_dot_gas*inp.Cp_gas);
T_gas_at_sup_start = inp.T_gas_in - hx.Q_sup / (inp.m_dot_gas*inp.Cp_gas);

% Pinch Evaluation
all_dTs = [T_gas_at_eco_start - steam.T3, ...
    T_gas_at_evap_start - T_sat, ...
    T_gas_at_sup_start - T_sat, ...
    inp.T_gas_in - steam.T1];
hx.dT_pinch_actual = min(all_dTs);

% LMTD & Area Sizing
LMTD_sup = lmtd(inp.T_gas_in - steam.T1, T_gas_at_sup_start - T_sat);
LMTD_evap = lmtd(T_gas_at_sup_start - T_sat, T_gas_at_evap_start - T_sat);
LMTD_eco = lmtd(T_gas_at_evap_start - T_sat, T_gas_at_eco_start - steam.T3);

hx.A_sup = (hx.Q_sup * 1000) / (inp.U_sup * LMTD_sup);
hx.A_evap = (hx.Q_evap * 1000) / (inp.U_evap * LMTD_evap);
hx.A_eco = (hx.Q_eco * 1000) / (inp.U_eco * LMTD_eco);
hx.A_total = hx.A_eco + hx.A_evap + hx.A_sup;
hx.LMTD = LMTD_eco + LMTD_evap + LMTD_sup;
end

function L = lmtd(dT1, dT2)
if dT1 <= 0 || dT2 <= 0
    L = max(abs(0.5*(dT1+dT2)), 0.1);
elseif abs(dT1-dT2) < 1e-6
    L = dT1;
else
    L = (dT1-dT2) / log(dT1/dT2);
end
end