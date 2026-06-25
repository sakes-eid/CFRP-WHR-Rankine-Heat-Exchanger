function multi = hx_multishell_TEMA3(hx, inp, mech, steam)
T_g = (inp.T_gas_in + 200) / 2;
rho_g = 101325 / (287 * (T_g + 273.15));
mu_g = (1.458e-6 * (T_g + 273.15)^1.5) / ((T_g + 273.15) + 110.4);
m_s = hx.Q_total / (steam.h1 - steam.h4);

C_p = (mech.Pt - mech.Do) / mech.Pt; N_par_min = ceil((inp.m_dot_gas / (rho_g * 15.0)) / (0.40 * 2.0^2 * C_p));
all_designs = {}; n_st = 0; best_score = -999;

for N_par = N_par_min:N_par_min+6
    m_g_sh = inp.m_dot_gas / N_par;
    for N_ser = 1:3
        N_tot = N_par * N_ser; A_sh = hx.A_total / N_tot;
        for L = 3.0:0.5:8.0
            Nt = ceil(A_sh / (pi * mech.Do * L)); if Nt < 10, continue; end
            Ds = min(max(ceil(sqrt(m_g_sh / (rho_g * 15.0 * 0.40 * C_p)) / 0.05) * 0.05, 0.15), 2.0);
            Lb = min(max(0.40 * Ds, 0.20 * Ds), Ds);
            v_sh = m_g_sh / (rho_g * max(Ds * Lb * C_p, 1e-4));
            Re_sh = rho_g * v_sh * mech.Do / mu_g;
            dp_sh = ((Re_sh>1000)*0.18*Re_sh^(-0.2) + (Re_sh<=1000)*64/max(Re_sh,1)) * (Ds/mech.Do) * (max(round(L/Lb)-1,1)+1) * (rho_g*v_sh^2/2);

            v_t = (m_s/N_tot) / (25.0 * (Nt/mech.N_passes)*(pi*mech.Di^2/4));
            Re_t = 25.0 * v_t * mech.Di / 2.5e-5;
            dp_t = ((Re_t>4000)*0.316/max(Re_t,1)^0.25 + (Re_t<=4000)*64/max(Re_t,1)) * (mech.N_passes*L/mech.Di) * (25.0*v_t^2/2);

            score = max(100 - (v_sh>25)*60 - (v_sh>20)*15 + (v_sh>=5 && v_sh<=20)*15 - (v_sh<3)*25 - (v_sh<5)*10 ...
                - (v_t>8)*20 - (v_t<0.5)*15 - (dp_sh*N_ser>15000)*30 - (dp_sh*N_ser>5000)*15 ...
                - (Ds>=2.0)*20 - (Ds>1.5)*10 - (N_tot-N_par_min)*2, 0);

            if score > best_score
                best_score = score;
                best = struct('N_par',N_par,'N_ser',N_ser,'N_tot',N_tot,'L',L,'Nt',Nt,'Ds',Ds,'Lb',Lb,...
                    'As',Ds*Lb*C_p,'v_sh',v_sh,'v_t',v_t,'Re_sh',Re_sh,'Re_t',Re_t,'dp_sh',dp_sh,...
                    'dp_shtot',dp_sh*N_ser,'dp_t',dp_t,'score',score);
            end
        end
        if exist('best','var'), n_st=n_st+1; all_designs{n_st}=best; end
    end
end
[~, idx] = max(cellfun(@(d) d.score, all_designs)); multi.best_design = all_designs{idx}; multi.all_designs = all_designs;
end