function cross = hx_crossflow_bank(hx, inp, steam)
%HX_CROSSFLOW_BANK
% Crossflow tube bank heat exchanger sizing and scoring.
%
% Hot side: exhaust gas flowing across tube bank
% Tube side: Rankine working fluid / steam-side fluid
%
% The function tests several tube-row and tube-length combinations,
% calculates heat transfer area, velocity, Reynolds number, pressure drop,
% and gives each configuration a feasibility score.

%% Geometry assumptions
Do  = 0.02540;          % tube outer diameter [m]
t_w = 0.00211;          % tube wall thickness [m]
Di  = Do - 2*t_w;       % tube inner diameter [m]

S_T = 1.5 * Do;         % transverse pitch [m]
S_L = 1.25 * Do;        % longitudinal pitch [m]

%% Gas properties
% Approximate average gas temperature
T_g = (inp.T_gas_in + 200) / 2;     % [degC]

rho_g = 101325 / (287 * (T_g + 273.15));   % ideal gas density [kg/m3]
mu_g  = (1.458e-6 * (T_g + 273.15)^1.5) / ((T_g + 273.15) + 110.4); % [Pa.s]

cp_g = 1050;        % [J/kg.K]
k_g  = 0.0425;      % [W/m.K]
Pr_g = mu_g * cp_g / k_g;

%% Tube-side / steam-side approximate properties
m_s = hx.Q_total / (steam.h1 - steam.h4);  % steam mass flow rate estimate [kg/s]

rho_s = 25.0;       % assumed density [kg/m3]
mu_s  = 2.5e-5;     % assumed dynamic viscosity [Pa.s]
cp_s  = 2200;       % [J/kg.K]
k_s   = 0.065;      % [W/m.K]
Pr_s  = mu_s * cp_s / k_s;

%% Search space
row_list = [2 4 6 8 10 12 16 20 24 30];
length_list = 2.0:1.0:8.0;

iter_res = [];
n_v = 0;

for Nr = row_list
    for L = length_list

        %% Duct width and tube count
        % Target frontal velocity around 12 m/s before blockage correction
        free_area_target = inp.m_dot_gas / (rho_g * 12.0);

        W_duct = ceil(free_area_target / (((S_T - Do) / S_T) * L) / 0.10) * 0.10;
        W_duct = max(W_duct, 2*S_T);

        Nc = max(floor(W_duct / S_T), 2);   % number of columns
        Nt = Nr * Nc;                       % total number of tubes

        flow_area = (W_duct - Nc * Do) * L;
        flow_area = max(flow_area, 1e-6);

        v_max = inp.m_dot_gas / (rho_g * flow_area);
        Re_g  = rho_g * v_max * Do / mu_g;

        %% Zukauskas-style gas-side correlation coefficients
        if Re_g < 100
            C_z = 0.90;
            m_z = 0.40;
        elseif Re_g < 1000
            C_z = 0.52;
            m_z = 0.50;
        elseif Re_g < 2e5
            C_z = 0.27;
            m_z = 0.63;
        else
            C_z = 0.033;
            m_z = 0.80;
        end

        % Correction factor for limited number of tube rows
        FN_table = [0.64 0.76 0.84 0.89 0.92 0.95 0.97 0.98 0.99];

        if Nr >= 20
            F_N = 1.0;
        else
            idx = min(max(round(Nr), 1), numel(FN_table));
            F_N = FN_table(idx);
        end

        Nu_g = F_N * C_z * Re_g^m_z * Pr_g^0.36 * (Pr_g / 0.69)^0.25;
        h_g  = Nu_g * k_g / Do;

        %% Tube-side heat transfer coefficient
        tube_area_flow = Nt * pi * Di^2 / 4;
        tube_area_flow = max(tube_area_flow, 1e-6);

        v_t  = m_s / (rho_s * tube_area_flow);
        Re_t = rho_s * v_t * Di / mu_s;

        if Re_t > 4000
            Nu_t = 0.023 * Re_t^0.8 * Pr_s^0.4;
        else
            Nu_t = 3.66;
        end

        h_t = Nu_t * k_s / Di;

        %% Overall heat transfer coefficient
        k_wall = 50.0;   % assumed tube wall thermal conductivity [W/m.K]

        R_gas  = 1 / h_g;
        R_wall = (Do * log(Do / Di)) / (2 * k_wall);
        R_tube = Do / (Di * h_t);

        U = 1 / (R_gas + R_wall + R_tube);

        %% Area and pressure drop
        A_prov = Nt * pi * Do * L;
        area_ratio = A_prov / hx.A_total;

        if Re_g > 1000
            f_b = ((S_T / S_L)^0.1) * ...
                  (0.25 + 0.1175 / (S_T / Do - 1)^1.08) / Re_g^0.16;
        else
            f_b = 2.0 / max(Re_g, 1)^0.15;
        end

        dp_g = Nr * f_b * (rho_g * v_max^2 / 2);

        if Re_t > 4000
            f_t = 0.316 / max(Re_t, 1)^0.25;
        else
            f_t = 64 / max(Re_t, 1);
        end

        dp_tube = f_t * (L / Di) * (rho_s * v_t^2 / 2);

        vol = W_duct * (Nr * S_L + Do) * L;

        %% Feasibility score
        score = 100;

        % Area penalty
        if area_ratio < 0.95
            score = score - 40;
        elseif area_ratio < 1.0
            score = score - 15;
        end

        % Velocity penalty
        if v_max > 30
            score = score - 30;
        elseif v_max > 22
            score = score - 15;
        elseif v_max < 5
            score = score - 15;
        end

        % Pressure drop penalty
        if dp_g > 3000
            score = score - 25;
        elseif dp_g > 1000
            score = score - 10;
        end

        % Size / complexity penalties
        if Nt > 3000
            score = score - 10;
        end

        if vol > 20
            score = score - 15;
        end

        score = max(score, 0);

        %% Store result
n_v = n_v + 1;

new_result = struct( ...
    'N_rows', Nr, ...
    'L', L, ...
    'N_cols', Nc, ...
    'Nt', Nt, ...
    'W_duct', W_duct, ...
    'H_duct', Nr*S_L + Do, ...
    'volume', vol, ...
    'v_max', v_max, ...
    'Re', Re_g, ...
    'h_gas', h_g, ...
    'h_tube', h_t, ...
    'U', U, ...
    'A_prov', A_prov, ...
    'area_ratio', area_ratio, ...
    'dp_gas', dp_g, ...
    'dp_tube', dp_tube, ...
    'v_t', v_t, ...
    'Re_t', Re_t, ...
    'score', score, ...
    'warnings', {{}} ...
);

if n_v == 1
    iter_res = new_result;
else
    iter_res(n_v) = new_result;
end
    end
end

%% Select best design
[~, bi] = max([iter_res.score]);

cross = iter_res(bi);
cross.feasibility_score = cross.score;
cross.A_required = hx.A_total;

%% Plots
plot_zukauskas_curve(cross, Pr_g);
plot_crossflow_layout(cross, Do, S_T, S_L);
plot_dp_vs_Nrows(inp, cross, rho_g, mu_g, S_T, S_L, Do);

end


function plot_zukauskas_curve(cross, Pr_gas)
figure(21);
clf;

Re = logspace(1, 6, 300);

C = zeros(size(Re));
m = zeros(size(Re));

C(Re < 100) = 0.90;
m(Re < 100) = 0.40;

C(Re >= 100 & Re < 1000) = 0.52;
m(Re >= 100 & Re < 1000) = 0.50;

C(Re >= 1000 & Re < 2e5) = 0.27;
m(Re >= 1000 & Re < 2e5) = 0.63;

C(Re >= 2e5) = 0.033;
m(Re >= 2e5) = 0.80;

Nu = C .* Re.^m .* Pr_gas^0.36 .* (Pr_gas / 0.69)^0.25;

loglog(Re, Nu, 'b-', 'LineWidth', 2.5);
hold on;

Nu_selected = cross.h_gas * 0.0254 / 0.0425;
plot(cross.Re, Nu_selected, 'ro', 'MarkerSize', 12, 'LineWidth', 2);

title('Zukauskas Correlation');
xlabel('Reynolds number');
ylabel('Nusselt number');
grid on;

end


function plot_crossflow_layout(c, Do, S_T, S_L)
figure(22);
clf;
hold on;
axis equal;
axis off;

theta = linspace(0, 2*pi, 50);

for r = 1:min(c.N_rows, 12)
    for col = 1:min(c.N_cols, 15)

        x = (col-1)*S_T + mod(r-1, 2)*S_T/2 + Do/2;
        y = (r-1)*S_L + Do/2;

        fill(x + Do/2*cos(theta), ...
             y + Do/2*sin(theta), ...
             [0.35 0.65 0.90]);

    end
end

title('Crossflow Tube Bank - Front View');

end


function plot_dp_vs_Nrows(inp, c, rho_g, mu_g, S_T, S_L, Do)
figure(23);
clf;

N_v = 2:30;
dp_v = zeros(size(N_v));

for i = 1:length(N_v)

    Nr = N_v(i);

    W = ceil((inp.m_dot_gas / (rho_g * 12.0)) / (((S_T - Do) / S_T) * c.L) / 0.1) * 0.1;
    W = max(W, 2*S_T);

    Nc = max(floor(W / S_T), 2);

    flow_area = (W - Nc * Do) * c.L;
    flow_area = max(flow_area, 1e-6);

    v_max = inp.m_dot_gas / (rho_g * flow_area);
    Re = rho_g * v_max * Do / mu_g;

    if Re > 1000
        f = ((S_T / S_L)^0.1) * ...
            (0.25 + 0.1175 / (S_T / Do - 1)^1.08) / Re^0.16;
    else
        f = 2.0 / max(Re, 1)^0.15;
    end

    dp_v(i) = Nr * f * (rho_g * v_max^2 / 2);

end

plot(N_v, dp_v/1000, 'r-o', 'LineWidth', 2);
hold on;
plot(c.N_rows, c.dp_gas/1000, 'k*', 'MarkerSize', 14);

title('Gas Pressure Drop vs Number of Tube Rows');
xlabel('Number of tube rows');
ylabel('Gas pressure drop [kPa]');
grid on;

end