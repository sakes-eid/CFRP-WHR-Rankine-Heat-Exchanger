function pf = hx_platefin(hx, inp, steam)
%HX_PLATEFIN
% Plate-fin compact heat exchanger sizing and scoring.
%
% Hot side: CFRP pyrolysis exhaust gas
% Cold/tube side: Rankine working fluid / steam-side stream
%
% The function tests different numbers of layers and core lengths,
% calculates heat transfer performance, pressure drop, compactness,
% and gives each design a feasibility score.

%% Plate-fin geometry assumptions
s   = 3e-3;       % fin spacing [m]
h_f = 8e-3;       % fin height [m]
t   = 0.3e-3;     % fin thickness [m]
l   = 6e-3;       % fin length [m]
k_f = 16.0;       % fin thermal conductivity [W/m.K]
t_w = 0.5e-3;     % wall thickness [m]

a = s / h_f;
d = t / l;
g = t / s;

Dh  = 4*s*h_f / (2*(s+h_f) + 2*t*(s/l));             % hydraulic diameter [m]
sig = s*h_f / ((s+t)*(h_f+t_w));                      % free-flow area ratio

%% Gas-side properties
Tg = (inp.T_gas_in + 200) / 2;                        % average gas temp [degC]

rho_g = 101325 / (287 * (Tg + 273.15));               % gas density [kg/m3]
mu_g  = (1.458e-6 * (Tg + 273.15)^1.5) / ...
        ((Tg + 273.15) + 110.4);                      % gas viscosity [Pa.s]

cp_g = 1050;                                          % [J/kg.K]
k_g  = 0.0425;                                        % [W/m.K]
Pr_g = mu_g * cp_g / k_g;

%% Steam-side / Rankine-side estimate
m_s = hx.Q_total / (steam.h1 - steam.h4);              % estimated steam mass flow [kg/s]

rho_s = 25.0;                                         % assumed steam density [kg/m3]
mu_s  = 2.5e-5;                                       % assumed steam viscosity [Pa.s]
cp_s  = 2200;                                         % [J/kg.K]
k_s   = 0.065;                                        % [W/m.K]
Pr_s  = mu_s * cp_s / k_s;

%% Manglik and Bergles style correlations
j_mb = @(Re) 0.6522 .* Re.^(-0.5403) .* a^(-0.1541) .* d^(0.1499) .* g^(-0.0678) .* ...
             (1 + 5.269e-5 .* Re.^(1.340) .* a^(0.504) .* d^(0.456) .* g^(-1.055)).^0.1;

f_mb = @(Re) 9.6243 .* Re.^(-0.7422) .* a^(-0.1856) .* d^(0.3053) .* g^(-0.2659) .* ...
             (1 + 7.669e-8 .* Re.^(4.429) .* a^(0.920) .* d^(3.767) .* g^(0.236)).^0.1;

%% Search space
layer_list = [10 20 30 40 50 60 80 100 120 150];
length_list = 0.5:0.25:3.0;

iter_res = [];
n_v = 0;

for Nl = layer_list
    for L = length_list

        %% Core dimensions
        Hc = Nl * 2 * (h_f + t_w);                    % core height [m]

        Wc = ceil((inp.m_dot_gas / (10.0 * sig)) / Hc / 0.05) * 0.05;
        Wc = max(Wc, 0.10);                           % minimum core width [m]

        vol = Wc * Hc * L;                            % core volume [m3]

        %% Gas-side calculations
        G = inp.m_dot_gas / (sig * Wc * Hc);          % mass velocity [kg/m2.s]
        Re_g = G * Dh / mu_g;

        h_g = j_mb(Re_g) * G * cp_g / Pr_g^(2/3);     % gas-side h [W/m2.K]

        %% Fin efficiency
        m_f = sqrt(2 * h_g / (k_f * t));

        eta = 1 - (2*h_f*l / (2*(s*l + h_f*l + t*h_f))) * ...
              (1 - tanh(m_f*h_f/2) / max(m_f*h_f/2, 1e-9));

        eta = min(max(eta, 0.05), 1.0);               % keep physically reasonable

        %% Steam-side calculations
        channel_width = 2e-3;
        steam_Dh = 4 * channel_width * h_f / (2 * (channel_width + h_f));

        n_channels = max(floor(Wc / (channel_width + t)), 1);

        flow_area_s = Nl * n_channels * channel_width * h_f;
        flow_area_s = max(flow_area_s, 1e-9);

        v_s = m_s / (rho_s * flow_area_s);
        Re_s = rho_s * v_s * steam_Dh / mu_s;

        if Re_s > 4000
            Nu_s = 0.023 * Re_s^0.8 * Pr_s^0.4;
        else
            Nu_s = 7.54;
        end

        h_s = Nu_s * k_s / steam_Dh;

        %% Overall heat transfer coefficient
        U = 1 / (1/(eta*h_g) + t_w/k_f + 1/h_s);

        %% Heat transfer area
        n_fins_width = max(floor(Wc / (s + t)), 1);

        Ah = Nl * (L/l) * n_fins_width * 2 * (s*l + h_f*l + t*h_f);
        Ah = max(Ah, 0.01);

        area_ratio = Ah / hx.A_total;

        %% NTU and effectiveness
        C_g = inp.m_dot_gas * cp_g;
        C_s = m_s * cp_s;

        C_min = min(C_g, C_s);
        C_max = max(C_g, C_s);
        Cr = C_min / C_max;

        NTU = U * Ah / C_min;

        if abs(Cr - 1) < 1e-4
            eps = NTU / (1 + NTU);
        else
            eps = (1 - exp(-NTU*(1-Cr))) / ...
                  (1 - Cr*exp(-NTU*(1-Cr)));
        end

        %% Pressure drop
        dp_g = f_mb(Re_g) * (L/Dh) * (G^2 / (2*rho_g));

        dp_steam = 0;                                 % simplified / not modeled

        %% Feasibility score
        score = 100;

        % Area penalty
        if area_ratio < 0.95
            score = score - 40;
        elseif area_ratio < 1.0
            score = score - 15;
        end

        % Gas pressure drop penalty
        if dp_g > 5000
            score = score - 30;
        elseif dp_g > 2000
            score = score - 12;
        end

        % Gas mass velocity penalty
        if G < 3
            score = score - 15;
        elseif G > 30
            score = score - 15;
        end

        % High pressure penalty
        if inp.P_high > 40
            score = score - 10;
        end

        % Compactness penalty
        if vol > 5
            score = score - 20;
        elseif vol > 2
            score = score - 8;
        end

        % NTU penalty
        if NTU < 1.5
            score = score - 15;
        end

        score = max(score, 0);

        %% Store result
        n_v = n_v + 1;

        new_result = struct( ...
            'N_layers', Nl, ...
            'L', L, ...
            'W_core', Wc, ...
            'H_core', Hc, ...
            'volume', vol, ...
            'G_gas', G, ...
            'Re_gas', Re_g, ...
            'h_gas', h_g, ...
            'U', U, ...
            'A_hot', Ah, ...
            'dp_gas', dp_g, ...
            'NTU', NTU, ...
            'score', score, ...
            'epsilon', eps, ...
            'area_ratio', area_ratio, ...
            'j_factor', j_mb(Re_g), ...
            'h_steam', h_s, ...
            'dp_steam', dp_steam, ...
            'v_steam', v_s, ...
            'Re_steam', Re_s, ...
            'warnings', {{}} ...
        );

        if n_v == 1
            iter_res = new_result;
        else
            iter_res(n_v) = new_result;
        end
    end
end

%% Select best plate-fin design
[~, bi] = max([iter_res.score]);

pf = iter_res(bi);
pf.feasibility_score = pf.score;
pf.A_total_hot = pf.A_hot;
pf.U_overall = pf.U;

%% Plot j-factor curve
figure(25);
clf;

Re_v = logspace(1.5, 4.5, 300);

loglog(Re_v, j_mb(Re_v), 'b-', 'LineWidth', 2.5);
hold on;

plot(pf.Re_gas, pf.j_factor, 'bo', 'MarkerSize', 12, 'LineWidth', 2);

title('Manglik and Bergles j-Factor Correlation');
xlabel('Reynolds number');
ylabel('j factor');
grid on;

end