function inp = inputs()
% Hot Side: Pyrolysis Exhaust (air+CO2)
inp.T_gas_in = 509.13;       
inp.T_gas_out_min = 200.0;   
inp.P_gas = 101.325;         
inp.m_dot_gas = 33.2973;     
inp.Cp_gas = 1.08;           
inp.Q_available = inp.m_dot_gas * inp.Cp_gas * (inp.T_gas_in - inp.T_gas_out_min);

% Rankine Cycle Parameters
inp.P_high = 50.0;       
inp.P_low = 0.1;         
inp.T_steam_in = 450.0;  
inp.eta_turbine = 0.80;  
inp.eta_pump = 0.75;     

% HX Parameters & Dead State
inp.dT_pinch = 40.0;	
inp.U_eco = 50.0; inp.U_evap = 80.0; inp.U_sup = 40.0;
inp.T0 = 25.0; inp.P0 = 1.013; inp.T0_K = inp.T0 + 273.15;
end