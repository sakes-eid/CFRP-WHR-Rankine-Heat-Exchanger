function parametric_study()
inp_base = inputs();

% Helper inline for silent state execution
run_state = @(i) state_points_silent(i);

% Sweep 1: Turbine Inlet Pressure
P_v = linspace(20, 80, 10); eta_P=zeros(1,10); Wnet_P=zeros(1,10);
for i=1:10, inp=inp_base; inp.P_high=P_v(i); st=run_state(inp); eta_P(i)=st.eta_thermal*100; Wnet_P(i)=st.W_net_kW; end
figure(5); clf; tiledlayout(1,2); 
nexttile; plot(P_v, eta_P, 'b-', 'LineWidth',2); title('Efficiency vs P_{high}'); grid on;
nexttile; plot(P_v, Wnet_P, 'r-', 'LineWidth',2); title('Net Power vs P_{high}'); grid on;

% Sweep 2: Steam Temperature
T_v = linspace(350, 500, 15); eta_T=zeros(1,15); Wnet_T=zeros(1,15);
for i=1:15, inp=inp_base; inp.T_steam_in=T_v(i); st=run_state(inp); eta_T(i)=st.eta_thermal*100; Wnet_T(i)=st.W_net_kW; end
figure(6); clf; tiledlayout(1,2);
nexttile; plot(T_v, eta_T, 'b-', 'LineWidth',2); title('Efficiency vs T_1'); grid on;
nexttile; plot(T_v, Wnet_T, 'r-', 'LineWidth',2); title('Net Power vs T_1'); grid on;

% Sweep 3: Condenser Pressure
Pl_v = linspace(0.05, 2.0, 15); eta_Pl=zeros(1,15); Wnet_Pl=zeros(1,15);
for i=1:15, inp=inp_base; inp.P_low=Pl_v(i); st=run_state(inp); eta_Pl(i)=st.eta_thermal*100; Wnet_Pl(i)=st.W_net_kW; end
figure(7); clf; tiledlayout(1,2);
nexttile; plot(Pl_v, eta_Pl, 'b-', 'LineWidth',2); title('Efficiency vs P_{low}'); grid on;
nexttile; plot(Pl_v, Wnet_Pl, 'r-', 'LineWidth',2); title('Net Power vs P_{low}'); grid on;

% Sweep 4: 2D Contour
[P_grid, T_grid] = meshgrid(linspace(20,80,15), linspace(350,500,25));
ETA = zeros(size(P_grid)); WNET = zeros(size(P_grid));
for i=1:numel(P_grid)
    inp=inp_base; inp.P_high=P_grid(i); inp.T_steam_in=T_grid(i); 
    st=run_state(inp); ETA(i)=st.eta_thermal*100; WNET(i)=st.W_net_kW;
end
figure(10); clf; tiledlayout(1,2);
nexttile; contourf(P_grid, T_grid, ETA, 20, 'LineColor','none'); colorbar; title('Efficiency [%]');
nexttile; contourf(P_grid, T_grid, WNET, 20, 'LineColor','none'); colorbar; title('Net Power [kW]');
end

function st = state_points_silent(inp)
h1 = XSteam('h_pT', inp.P_high, inp.T_steam_in); 
s1 = XSteam('s_pT', inp.P_high, inp.T_steam_in);
sg2 = XSteam('sV_p', inp.P_low); hf2 = XSteam('hL_p', inp.P_low); hg2 = XSteam('hV_p', inp.P_low);
if s1 >= sg2
    T_lo=XSteam('Tsat_p',inp.P_low); T_hi=700; for k=1:60, Tm=(T_lo+T_hi)/2; if XSteam('s_pT',inp.P_low,Tm)<s1, T_lo=Tm; else, T_hi=Tm; end; end
    h2s = XSteam('h_pT', inp.P_low, (T_lo+T_hi)/2);
else
    h2s = hf2 + ((s1 - XSteam('sL_p', inp.P_low))/(sg2 - XSteam('sL_p', inp.P_low)))*(hg2 - hf2);
end
h2 = h1 - inp.eta_turbine*(h1 - h2s); h3 = hf2;
w_pump = (XSteam('vL_p', inp.P_low) * (inp.P_high - inp.P_low) * 100) / inp.eta_pump; h4 = h3 + w_pump;
st.w_net = (h1 - h2) - w_pump; st.q_in = h1 - h4; st.eta_thermal = st.w_net / st.q_in;
st.W_net_kW = (0.85 * inp.m_dot_gas * inp.Cp_gas * (inp.T_gas_in - inp.T_gas_out_min) / st.q_in) * st.w_net;
end