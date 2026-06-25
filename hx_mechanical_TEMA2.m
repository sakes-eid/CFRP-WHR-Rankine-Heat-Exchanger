function mech = hx_mechanical_TEMA2(hx, inp)
% Geometry & Properties
Do = 0.01905; t_w = 0.00165; Di = Do - 2*t_w; Pt = 1.25 * Do; N_passes = 2;
T_g_m = (inp.T_gas_in + 200) / 2;
rho_g = 101325 / (287 * (T_g_m + 273.15));
mu_g = (1.458e-6 * (T_g_m+273.15)^1.5) / ((T_g_m+273.15) + 110.4);
rho_s = 25.0; mu_s = 2.5e-5;

L_cands = 3.0:0.5:12.0; results = struct(); n_v = 0;
try dh = XSteam('h_pT', inp.P_high, inp.T_steam_in) - XSteam('hL_p', inp.P_high) + 200; catch, dh=2500; end
m_s = hx.Q_total / max(dh,100);

for L = L_cands
    Nt = ceil(hx.A_total / (pi * Do * L));
    Nb = ceil(sqrt(Nt)); Nr = ceil(Nt / Nb);
    bw = (Nb - 1)*Pt + Do; bh = (Nr - 1)*Pt*sin(pi/3) + Do;
    Ds = ceil((sqrt(bw^2 + bh^2) + 2*(0.025 + 0.015*sqrt(bw^2 + bh^2))) / 0.05) * 0.05;
    Lb = max(0.50 * Ds, 0.10);
    v_sh = inp.m_dot_gas / (rho_g * (Ds * Lb * (Pt - Do) / Pt));

    Re_sh = rho_g * v_sh * Do / mu_g;
    f_sh = (Re_sh > 1000) * 0.72 + (Re_sh <= 1000) * (6.0 / max(Re_sh, 1)^0.5);
    dp_sh = f_sh * (Ds/Do) * (max(round(L/Lb)-1, 1)+1) * (rho_g * v_sh^2 / 2);

    v_t = m_s / (rho_s * ((Nt/N_passes) * pi * Di^2 / 4));
    Re_t = rho_s * v_t * Di / mu_s;
    f_t = (Re_t > 4000) * (0.316 / max(Re_t,1)^0.25) + (Re_t <= 4000) * (64 / max(Re_t, 1));
    dp_t = f_t * (N_passes * L / Di) * (rho_s * v_t^2 / 2);

    score = 100 - (v_sh>30)*25 - (v_sh>25)*20 - (v_sh<3)*15 - (Ds>2.5)*20 - (Ds>2.0)*10 ...
        - (Nt>2000)*15 - (dp_sh>5000)*20 - (dp_sh>2000)*10 - (L/Ds<3)*10 - (L/Ds>15)*10;

    n_v = n_v + 1;
    results(n_v).L = L; results(n_v).Nt = Nt; results(n_v).Ds = Ds;
    results(n_v).v_sh = v_sh; results(n_v).dp_sh = dp_sh; results(n_v).score = max(score,0);
    results(n_v).Lb=Lb; results(n_v).bw=bw; results(n_v).bh=bh; results(n_v).Nb=Nb; 
    results(n_v).Nrows=Nr; results(n_v).v_t=v_t; results(n_v).dp_t=dp_t; results(n_v).LD=L/Ds;
end
[~, best_idx] = max([results.score]); best = results(best_idx);

mech = best; mech.Do = Do; mech.Di = Di; mech.t_wall = t_w; mech.Pt = Pt; 
mech.N_passes = N_passes; mech.feasibility_score = best.score; 
mech.rho_gas = rho_g; mech.mu_gas = mu_g; mech.all_results = results;
mech.dp_shell = best.dp_sh; mech.dp_tube = best.dp_t; mech.vel_shell = best.v_sh;
mech.Re_shell = rho_g * best.v_sh * Do / mu_g;

% Plots
plot_sensitivity_Ds_vs_Nt(hx, Do, Pt, results);
plot_velocity_vs_Nt(inp, Do, Pt, rho_g, results);
plot_dp_vs_length(hx, inp, Do, Di, Pt, rho_g, mu_g, mech, m_s);
end

% Plot functions condensed using vectorization
function plot_sensitivity_Ds_vs_Nt(hx, Do, Pt, results)
figure(12); clf; hold on; Nt_v = 50:10:3000; Nb = ceil(sqrt(Nt_v)); Nr = ceil(Nt_v./Nb);
bw = (Nb-1)*Pt+Do; bh = (Nr-1)*Pt*sin(pi/3)+Do; d = sqrt(bw.^2+bh.^2); 
Ds_v = ceil((d+2*(0.025+0.015*d))/0.05)*0.05;
plot(Nt_v, Ds_v*1000,'b-','LineWidth',2);
scatter([results.Nt], [results.Ds]*1000, 90, [results.score],'filled','MarkerEdgeColor','k');
colormap(jet); clim([0 100]); colorbar;
[~,bi]=max([results.score]); plot(results(bi).Nt, results(bi).Ds*1000,'r*','MarkerSize',14,'LineWidth',2.5);
title('Shell Diameter vs Tube Count'); xlabel('N_t'); ylabel('D_s [mm]'); grid on;
end
function plot_velocity_vs_Nt(inp, Do, Pt, rho_g, results)
figure(13); clf; hold on; Nt_v = 50:10:3000; Nb = ceil(sqrt(Nt_v)); Nr = ceil(Nt_v./Nb);
bw = (Nb-1)*Pt+Do; bh = (Nr-1)*Pt*sin(pi/3)+Do; d = sqrt(bw.^2+bh.^2); Ds = ceil((d+2*(0.025+0.015*d))/0.05)*0.05;
v_v = inp.m_dot_gas ./ (rho_g .* (Ds .* max(0.5*Ds,0.1) .* (Pt-Do)/Pt));
fill([Nt_v,fliplr(Nt_v)],[repmat(5,1,length(Nt_v)),repmat(25,1,length(Nt_v))],[0.7 1.0 0.7],'FaceAlpha',0.3,'EdgeColor','none');
plot(Nt_v, v_v,'b-','LineWidth',2.5); scatter([results.Nt],[results.v_sh],80,[results.score],'filled','MarkerEdgeColor','k');
[~,bi]=max([results.score]); plot(results(bi).Nt,results(bi).v_sh,'r*','MarkerSize',14,'LineWidth',2);
title('Shell-Side Velocity vs Tube Count'); xlabel('N_t'); ylabel('Velocity [m/s]'); grid on; ylim([0 50]);
end
function plot_dp_vs_length(hx, inp, Do, Di, Pt, rho_g, mu_g, mech, m_s)
figure(14); clf; L_v = linspace(3, 12, 80);
Nt = ceil(hx.A_total./(pi*Do*L_v)); Nb = ceil(sqrt(Nt)); Nr=ceil(Nt./Nb);
d = sqrt(((Nb-1)*Pt+Do).^2 + ((Nr-1)*Pt*sin(pi/3)+Do).^2); Ds = ceil((d+2*(0.025+0.015*d))/0.05)*0.05;
Lb = max(0.50*Ds, 0.10); v_sh = inp.m_dot_gas./(rho_g*(Ds.*Lb*(Pt-Do)/Pt));
Re_sh = rho_g.*v_sh*Do/mu_g; f_sh = (Re_sh>1000)*0.72 + (Re_sh<=1000).*(6.0./max(Re_sh,1).^0.5);
dp_sh = f_sh.*(Ds/Do).*(max(round(L_v./Lb)-1,1)+1).*(rho_g.*v_sh.^2/2);
v_t = m_s./(25.0.*((Nt/mech.N_passes)*(pi*Di^2/4))); Re_t = 25.0.*v_t*Di/2.5e-5;
f_t = (Re_t>4000).*(0.316./max(Re_t,1).^0.25) + (Re_t<=4000).*(64./max(Re_t,1));
dp_t = f_t.*(mech.N_passes.*L_v/Di).*(25.0.*v_t.^2/2);
yyaxis left; plot(L_v, dp_sh/1000,'r-','LineWidth',2.5); ylabel('Shell ΔP [kPa]');
yyaxis right; plot(L_v, dp_t/1000,'b-','LineWidth',2.5); ylabel('Tube ΔP [kPa]');
xline(mech.L,'k-','LineWidth',2); title('Pressure Drop vs Tube Length'); xlabel('L [m]'); grid on;
end