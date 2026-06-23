% =========================================================================
% psi_trans.m
% Tina Habibi | University of Southern California | 2026
%
% Publication figure: wavefunction and transmission spectrum for resonant
% tunneling heterostructures. Produces an nCases x 3 panel figure:
%   Col 1: Re{psi} and Im{psi} with V(x) on the right axis
%   Col 2: |psi|^2 and accumulated phase phi(x) with V(x) overlay
%   Col 3: T(E) with resonance energies marked
%
% Two layout modes selected by nBarriers field in rows{}:
%   3b — per-case lead-amplitude normalization, matched V/E axes
%   2b — global normalization across rows, fixed |psi|^2 scale
%
% Structure: [lead | Lb1 | Lw1 | Lb2 (| Lw2 | Lb3) | lead]
% Method:    Transfer matrix method (TMM), piecewise plane-wave basis
% Output:    Figures/ and caption .txt
% =========================================================================

clear; clc;

% --- Style defaults (fallback if style_defaults.m is not on path) -------
try
    S = style_defaults();
catch
    S.fontName  = 'Times New Roman';
    S.fontSize  = 16;  S.fontSize2 = 14;  S.fontSize3 = 12;
    S.lineWidth = 1.6; S.axisLineW = 1.0;
    S.interpreter = 'tex';
    S.blue    = [0.0  0.6  0.9 ]; S.lblue   = [0.4  0.82 1.0 ];
    S.red     = [0.95 0.0  0.25]; S.lred    = [1.0  0.4  0.4 ];
    S.purple  = [0.4  0.0  0.8 ]; S.lpurple = [0.7  0.5  1.0 ];
    S.green   = [0.1  0.9  0.4 ]; S.lgreen  = [0.5  1.0  0.6 ];
    S.magenta = [0.9  0.0  0.5 ]; S.teal    = [0.0  0.75 0.7 ];
    S.llgrey  = [0.92 0.92 0.95]; S.lgrey   = [0.72 0.72 0.8 ];
    S.grey    = [0.5  0.5  0.6 ]; S.dgrey   = [0.28 0.28 0.35];
    set(groot,'defaultTextInterpreter',        S.interpreter);
    set(groot,'defaultAxesTickLabelInterpreter',S.interpreter);
    set(groot,'defaultLegendInterpreter',      S.interpreter);
    set(groot,'defaultAxesFontName',  S.fontName);
    set(groot,'defaultAxesFontSize',  S.fontSize2);
    set(groot,'defaultLineLineWidth', S.lineWidth);
    set(groot,'defaultAxesLineWidth', S.axisLineW);
    set(groot,'defaultFigureColor','w');
    set(groot,'defaultAxesBox','on');
end

% --- Output directories --------------------------------------------------
out_fig = fullfile(pwd, 'Figures');
if ~exist(out_fig, 'dir'); mkdir(out_fig); end

% ---------------------------------------------------------------------
% FONT AND LINE STYLE
% ---------------------------------------------------------------------
FS  = S.fontSize;    % axis labels and tick labels
FS2 = S.fontSize2;   % panel letters and in-panel curve labels
FS3 = S.fontSize3;   % smaller annotations (E/T values, inline curve names)
LW  = S.lineWidth;
FN  = S.fontName;

% --- Options -------------------------------------------------------------
export = 1;   % 1 = save figure + caption to disk

% --- Numerical parameters ------------------------------------------------
nE   = 8000;
nPsi = 1500;
Emax = 1.40;   % auto-expanded if max(Vb) > Emax/1.40

% --- Physical constants --------------------------------------------------
hbar     = 1.0545715e-34;
echarge  = 1.6021764e-19;
m0       = 9.109382e-31;
meff_rel = 1.0;
m        = meff_rel * m0;

% --- Structure parameters ------------------------------------------------
V0  = 1.00;
Vw0 = 0.00;   Vw1 = 0.00;   Vw2 = 0.00;

% ---------------------------------------------------------------------
% ROW PARAMETER SETS
% ---------------------------------------------------------------------
% Fields: nBarriers (2 or 3, default 3), Lb1/Lb2/Lb3 (m),
%         Lw1/Lw2 (m), Vb1/Vb2/Vb3 (eV), Lth (m), Ec (eV),
%         E_pair ([] = auto-detect), coalesced (bool), boundary_case (bool)
rows = {};

% ---------------------------------------------------------------------
% 2-BARRIER SETS
% ---------------------------------------------------------------------
% --- Inline label positions (normalized axes coords, per row) ------------
% These apply to the 2b layout only.
% Col 1: Re{psi}
lb2b_re_x  = [0.75,  0.75,  0.75];   lb2b_re_y  = [0.58, 0.58, 0.58];
% Col 1: Im{psi}
lb2b_im_x  = [0.05,  0.25,  0.05];   lb2b_im_y  = [0.58, 0.50, 0.58];
% Col 2: |psi|^2
lb2b_m2_x  = [0.30,  0.40,  0.42];   lb2b_m2_y  = [0.66, 0.50, 0.70];
% Col 2: phi(x)
lb2b_ph_x  = [0.80,  0.80,  0.80];   lb2b_ph_y  = [0.46, 0.46, 0.46];
% Col 3: T(E) curve label (row 1 only shown, but position per row)
lb2b_T_x   = [0.15,  0.15,  0.15];   lb2b_T_y   = [0.44, 0.44, 0.44];
% Col 3: E1 label (x pos + dy offset above E1 line, per row)
lb2b_E1_x  = [0.97,  0.97,  0.97];   lb2b_E1_dy = [0.04, 0.04, 0.04];

lead_L = 1.00e-9;
lead_R = 1.00e-9;

% Symmetric 2-barrier: Lb=0.40 nm, Lw=0.60 nm, Vb=1.00 eV
r = struct();
r.nBarriers = 2;
r.Lb1 = 0.400e-9;  r.Lb2 = 0.400e-9;  r.Lb3 = NaN;
r.Lw1 = 0.600e-9;  r.Lw2 = NaN;
r.Vb1 = 1.000;     r.Vb2 = 1.000;     r.Vb3 = NaN;
r.Lth = NaN;       r.Ec  = NaN;       r.E_pair = [];
r.coalesced    = false;
r.boundary_case = false;
rows{end+1} = r;

% Asymmetric (reduced Lb1): Lb1=0.20, Lb2=0.40 nm, Vb=1.00 eV
r = struct();
r.nBarriers = 2;
r.Lb1 = 0.200e-9;  r.Lb2 = 0.400e-9;  r.Lb3 = NaN;
r.Lw1 = 0.600e-9;  r.Lw2 = NaN;
r.Vb1 = 1.000;     r.Vb2 = 1.000;     r.Vb3 = NaN;
r.Lth = NaN;       r.Ec  = NaN;       r.E_pair = [];
r.coalesced    = false;
r.boundary_case = false;
rows{end+1} = r;

% Compensated: Lb1=0.20, Lb2=0.40 nm, Vb1=2.21 eV, Vb2=1.00 eV
r = struct();
r.nBarriers = 2;
r.Lb1 = 0.200e-9;  r.Lb2 = 0.400e-9;  r.Lb3 = NaN;
r.Lw1 = 0.600e-9;  r.Lw2 = NaN;
r.Vb1 = 2.210;     r.Vb2 = 1.000;     r.Vb3 = NaN;
r.Lth = NaN;       r.Ec  = NaN;       r.E_pair = [];
r.coalesced    = false;
r.boundary_case = false;
rows{end+1} = r;

% ---------------------------------------------------------------------
% 3-BARRIER SETS
% ---------------------------------------------------------------------
% DEFAULT: symmetric 3-barrier  Lb=0.40 nm, Lw=0.60 nm, Vb=1.00 eV
% r = struct();
% r.Lb1 = 0.400e-9;  r.Lb2 = 0.400e-9;  r.Lb3 = 0.400e-9;
% r.Lw1 = 0.600e-9;  r.Lw2 = 0.600e-9;
% r.Vb1 = 1.000;     r.Vb2 = 1.000;     r.Vb3 = 1.000;
% r.Lth = NaN;       r.Ec  = NaN;       r.E_pair = [];
% r.coalesced    = false;
% r.boundary_case = false;
% rows{end+1} = r;

% First doublet at Vb — pre-coalescence
% r = struct();
% r.Lb1 = 0.750e-9;  r.Lb2 = 2.200e-9;  r.Lb3 = 0.750e-9;
% r.Lw1 = 0.065e-9;  r.Lw2 = 0.065e-9;
% r.Vb1 = 1.000;     r.Vb2 = 1.000;     r.Vb3 = 1.000;
% r.Lth = NaN;       r.Ec  = NaN;       r.E_pair = [];
% r.coalesced    = false;
% r.boundary_case = false;
% rows{end+1} = r;

% Asymmetric 3-barrier — pre-coalescence
% r = struct();
% r.Lb1 = 0.580e-9;  r.Lb2 = 0.930e-9;  r.Lb3 = 0.430e-9;
% r.Lw1 = 0.600e-9;  r.Lw2 = 0.600e-9;
% r.Vb1 = 0.790;     r.Vb2 = V0;        r.Vb3 = 1.130;
% r.Lth = NaN;       r.Ec  = NaN;       r.E_pair = [];
% r.coalesced    = false;
% r.boundary_case = false;
% rows{end+1} = r;

% Boundary case (Ec near V0)
% r = struct();
% r.Lb1 = 1.100e-9;  r.Lb2 = 4.300e-9;  r.Lb3 = 0.780e-9;
% r.Lw1 = 0.046e-9;  r.Lw2 = 0.046e-9;
% r.Vb1 = 1.000;     r.Vb2 = 1.000;     r.Vb3 = 1.000;
% r.Lth = NaN;       r.Ec  = NaN;       r.E_pair = [];
% r.coalesced    = false;
% r.boundary_case = true;
% rows{end+1} = r;
% lead_L = 1.10e-9;  lead_R = 1.10e-9;

% ---------------------------------------------------------------------
% UNPACK ROWS
% ---------------------------------------------------------------------
nCases = numel(rows);
assert(nCases >= 1, 'No active rows.');

nBars_vals = 3 * ones(1,nCases);
Lb1_vals = zeros(1,nCases); Lb2_vals = zeros(1,nCases); Lb3_vals = zeros(1,nCases);
Lw1_vals = zeros(1,nCases); Lw2_vals = zeros(1,nCases);
Vb1_vals = zeros(1,nCases); Vb2_vals = zeros(1,nCases); Vb3_vals = zeros(1,nCases);
Lth_vals = zeros(1,nCases); Ec_vals  = zeros(1,nCases);
coal_vals  = false(1,nCases);
bcase_vals = false(1,nCases);
E_pair1_user = cell(1,nCases);
for ir = 1:nCases
    if isfield(rows{ir},'nBarriers') && ~isempty(rows{ir}.nBarriers)
        nBars_vals(ir) = rows{ir}.nBarriers;
    end
    Lb1_vals(ir) = rows{ir}.Lb1;  Lb2_vals(ir) = rows{ir}.Lb2;  Lb3_vals(ir) = rows{ir}.Lb3;
    Lw1_vals(ir) = rows{ir}.Lw1;  Lw2_vals(ir) = rows{ir}.Lw2;
    Vb1_vals(ir) = rows{ir}.Vb1;  Vb2_vals(ir) = rows{ir}.Vb2;  Vb3_vals(ir) = rows{ir}.Vb3;
    Lth_vals(ir) = rows{ir}.Lth;  Ec_vals(ir)  = rows{ir}.Ec;
    coal_vals(ir)  = rows{ir}.coalesced;
    bcase_vals(ir) = rows{ir}.boundary_case;
    E_pair1_user{ir} = rows{ir}.E_pair;
end

is_2b_run = all(nBars_vals == 2);

Vb_all = [Vb1_vals(:); Vb2_vals(:); Vb3_vals(:)];
Emax   = max(max(Vb_all(~isnan(Vb_all))) * 1.40, Emax);

% Pre-compute 2b global V ceiling so physics loop can use it for E_arr
if is_2b_run
    Vb_max_2b_pre = max(Vb_all(~isnan(Vb_all)));
    V_ylim_2b = [0, Vb_max_2b_pre * 1.35];
else
    V_ylim_2b = [0, 0];   % placeholder, unused for 3b
end

% ---------------------------------------------------------------------
% COMPUTE PHYSICS
% ---------------------------------------------------------------------
cases = struct();
for ic = 1:nCases
    Lb1_ic = Lb1_vals(ic);  Lb2_ic = Lb2_vals(ic);  Lb3_ic = Lb3_vals(ic);
    Lw1_ic = Lw1_vals(ic);  Lw2_ic = Lw2_vals(ic);
    Vb1_ic = Vb1_vals(ic);  Vb2_ic = Vb2_vals(ic);  Vb3_ic = Vb3_vals(ic);
    Vb_max_ic = max([Vb1_ic, Vb2_ic, Vb3_ic(~isnan(Vb3_ic))]);

    [N, dL, V] = build_grid(nBars_vals(ic), Lb1_ic, Lb2_ic, Lb3_ic, ...
                             Lw1_ic, Lw2_ic, Vb1_ic, Vb2_ic, Vb3_ic, ...
                             Vw0, Vw1, Vw2, lead_L, lead_R);
    x_seg = [0, cumsum(dL)];

    % For 2b: scan up to the global V_ylim top (= max Vb across rows * 1.35)
    % so T(E) fills the full shared axis on every row.
    if is_2b_run
        Emax_ic = V_ylim_2b(2);   % global top — same for all rows
    else
        Emax_ic = Emax;
    end

    E_arr = linspace(0.01, Emax_ic, nE);
    T_arr = zeros(1, nE);
    for iE = 1:nE
        T_arr(iE) = calc_T(E_arr(iE), V, dL, N, m, echarge, hbar);
    end

    % Peak detection
    % For 2b: always take only the single lowest peak (E1 only)
    % For 3b: pair detection as usual
    [~, locs] = findpeaks(T_arr, 'MinPeakHeight',0.005,'MinPeakProminence',0.002);
    E_pk = sort(E_arr(locs));
    user_ep = E_pair1_user{ic};
    if ~isempty(user_ep)
        E_pair1 = sort(user_ep(:)');
    elseif nBars_vals(ic) == 2
        % 2b: lowest peak only
        E_pair1 = [];
        if ~isempty(E_pk); E_pair1 = E_pk(1); end
    elseif coal_vals(ic)
        if ~isempty(E_pk); E_pair1 = E_pk(1); else; E_pair1 = []; end
    else
        if isempty(E_pk)
            E_pair1 = [];
        elseif numel(E_pk) == 1
            E_pair1 = E_pk(1);
        else
            pair_id = assign_resonance_pairs(E_pk);
            idx_p1  = find(pair_id == 1);
            if length(idx_p1) >= 2
                E_pair1 = sort(E_pk(idx_p1(1:2)));
            else
                E_pair1 = E_pk(1);
            end
        end
    end

    E_probe = V0 - 5e-4;
    if ~isempty(E_pair1); E_probe = E_pair1(1); end

    psi_data  = compute_psi(E_probe, V, dL, N, x_seg, nPsi, m, echarge, hbar);
    psi2_data = zeros(1, nPsi);
    if numel(E_pair1) >= 2
        psi2_data = compute_psi(E_pair1(2), V, dL, N, x_seg, nPsi, m, echarge, hbar);
    end

    cases(ic).E_pair1 = E_pair1;
    cases(ic).Lth     = Lth_vals(ic);
    cases(ic).Ec_ann  = Ec_vals(ic);
    cases(ic).E_arr   = E_arr;
    cases(ic).T_arr   = T_arr;
    cases(ic).Emax_ic = Emax_ic;
    cases(ic).Vb_max  = Vb_max_ic;
    cases(ic).x_nm    = linspace(0, x_seg(end)*1e9, nPsi);
    cases(ic).psi     = psi_data;
    cases(ic).psi2    = psi2_data;
    cases(ic).V       = V;
    cases(ic).dL      = dL;
    cases(ic).N       = N;
    cases(ic).x_seg   = x_seg;
    cases(ic).x_edges = x_seg;
end

% --- Print detected resonances -------------------------------------------
for ic = 1:nCases
    ep = cases(ic).E_pair1;
    if isempty(ep)
        fprintf('Case %d: no resonances detected.\n', ic);
    elseif numel(ep) == 1
        fprintf('Case %d: Ec = %.6f eV\n', ic, ep(1));
    else
        fprintf('Case %d: E1 = %.6f eV,  E2 = %.6f eV,  dE = %.6f eV\n', ...
            ic, ep(1), ep(2), ep(2)-ep(1));
    end
end

% --- Center spatial axis (all cases) -------------------------------------
for ic = 1:nCases
    x_mid = (cases(ic).x_nm(1) + cases(ic).x_nm(end)) / 2;
    cases(ic).x_nm    = cases(ic).x_nm    - x_mid;
    cases(ic).x_edges = cases(ic).x_edges - x_mid*1e-9;
end

% --- Normalize psi -------------------------------------------------------
% 2b: global max across all rows
% 3b: per-case lead-amplitude normalization
if is_2b_run
    psi_global_max  = max(arrayfun(@(c) max(abs(c.psi)),  cases));
    mag2_global_max = max(arrayfun(@(c) max(abs(c.psi).^2), cases));
    for ic = 1:nCases
        cases(ic).psi_n  = cases(ic).psi  / psi_global_max;
        cases(ic).psi2_n = cases(ic).psi2 / psi_global_max;   % same scale
        cases(ic).mag2_n = abs(cases(ic).psi).^2  / mag2_global_max;
        cases(ic).mag2_n2 = abs(cases(ic).psi2).^2 / mag2_global_max;
    end
else
    for ic = 1:nCases
        n1 = psi_lead_norm(cases(ic).psi,  cases(ic).x_seg, lead_L);
        n2 = psi_lead_norm(cases(ic).psi2, cases(ic).x_seg, lead_L);
        cases(ic).psi_n  = cases(ic).psi  / n1;
        cases(ic).psi2_n = cases(ic).psi2 / max(n2, 1e-30);
        cases(ic).mag2_n  = abs(cases(ic).psi_n).^2;
        cases(ic).mag2_n2 = abs(cases(ic).psi2_n).^2;
    end
end

% --- Global axis limits --------------------------------------------------
psi_pk = max(arrayfun(@(c) max(abs(c.psi_n)), cases));
if is_2b_run
    psi_ylim  = [-1.25*psi_pk, 1.25*psi_pk];
    mag2_ylim = [0, 1.25];   % fixed — does not move with data
    % Per-row V and E limits (each row can have different Vb_max)
    V_ylim_each  = zeros(nCases,2);
    E_ylim_each  = zeros(nCases,2);
    Vb_max_2b = max(arrayfun(@(c) c.Vb_max, cases));
    V_ylim_2b = [0, Vb_max_2b * 1.35];   % shared across all rows
    for ic = 1:nCases
        V_ylim_each(ic,:) = V_ylim_2b;
        E_ylim_each(ic,:) = V_ylim_2b;   % E window matches V range
    end
    % Shared x limits from case 1 (all same total length for 2b)
    xlims_global = [cases(1).x_nm(1), cases(1).x_nm(end)];
else
    psi_ylim  = [-ceil(1.10*psi_pk), ceil(1.10*psi_pk)];
    mag2_pk = max(arrayfun(@(c) max(c.mag2_n), cases));
    mag2_ylim = [-0.04*mag2_pk, 1.18*mag2_pk];
    Vb_max_g  = max(Vb_all(~isnan(Vb_all)));
    V_ylim_g  = [0, max(Vb_max_g * 1.20, 1.60)];
    % T(E) window
    Ewin = [Inf, -Inf];
    for ic = 1:nCases
        ep = cases(ic).E_pair1;
        if bcase_vals(ic)
            ew = [0.85, 1.10];
        else
            if numel(ep) >= 2; Ec_ew = 0.5*(ep(1)+ep(2));
            elseif numel(ep) == 1; Ec_ew = ep(1);
            else; Vbs = [Vb1_vals(ic),Vb2_vals(ic),Vb3_vals(ic)];
                  Ec_ew = max(Vbs(~isnan(Vbs)))*0.9;
            end
            ew = [Ec_ew-0.125, Ec_ew+0.125];
        end
        Ewin(1) = min(Ewin(1), ew(1));
        Ewin(2) = max(Ewin(2), ew(2));
    end
end

% ---------------------------------------------------------------------
% FIGURE LAYOUT
% ---------------------------------------------------------------------
if is_2b_run
    % Match psi_2b_series.m exactly
    fig_W_in   = 10.50;
    panel_W_in = 2.25;
    panel_H_in = 2.10;
    col_gap_in = 0.80;   % gap between panels
    row_gap_in = 0.70;
    left_in    = 1.10;
    right_in   = 0.90;
    bottom_in  = 0.75;
    top_in     = 0.45;
    fig_W_in   = left_in + 3*panel_W_in + 2*col_gap_in + right_in;
    fig_H_in   = bottom_in + nCases*panel_H_in + (nCases-1)*row_gap_in + top_in;
else
    panel_W_in = 3.0;
    panel_H_in = 2.90;
    col_gap_in = 1.40;
    row_gap_in = 0.90;
    left_in    = 1.20;
    bottom_in  = 0.90;
    top_in     = 0.55;
    right_in   = 0.90;
    fig_W_in   = left_in + 3*panel_W_in + 2*col_gap_in + right_in;
    fig_H_in   = bottom_in + nCases*panel_H_in + (nCases-1)*row_gap_in + top_in;
end

pw = panel_W_in / fig_W_in;
ph = panel_H_in / fig_H_in;
cg = col_gap_in / fig_W_in;
rg = row_gap_in / fig_H_in;
x0 = left_in    / fig_W_in;

% Row y-positions: row 1 at top
y_row = zeros(1, nCases);
y_row(nCases) = bottom_in / fig_H_in;
for ir = nCases-1:-1:1
    y_row(ir) = y_row(ir+1) + ph + rg;
end
col_x = [x0, x0+pw+cg, x0+2*(pw+cg)];

pos = cell(nCases, 3);
for ir = 1:nCases
    for ic = 1:3
        pos{ir,ic} = [col_x(ic), y_row(ir), pw, ph];
    end
end

barrier_fc = S.llgrey;
fig = figure('Color','w','Units','inches','Position',[2 2 fig_W_in fig_H_in]);

% Panel letter base: (a)(b)(c) for row 1, (d)(e)(f) for row 2, etc.
panel_lbl = @(ir,ic) sprintf('(%s)', char('a' + (ir-1)*3 + (ic-1)));
pl_x = 0.04;  pl_y = 0.96;   % inside top-left

% ---------------------------------------------------------------------
% DRAW ROWS
% ---------------------------------------------------------------------
for ir = 1:nCases
    E_pair    = cases(ir).E_pair1;
    xnm_r     = cases(ir).x_nm;
    psi_n_r   = cases(ir).psi_n;
    psi2_n_r  = cases(ir).psi2_n;
    mag2_r    = cases(ir).mag2_n;
    mag2_r2   = cases(ir).mag2_n2;
    V_vec_r   = cases(ir).V;
    Nv_r      = cases(ir).N;
    x_edges_r = cases(ir).x_edges;
    E_arr_r   = cases(ir).E_arr;
    T_arr_r   = cases(ir).T_arr;

    has_pair  = numel(E_pair) >= 2;
    is_coal   = numel(E_pair) == 1;
    is_2b     = (nBars_vals(ir) == 2);
    has_psi2r = has_pair && any(psi2_n_r ~= 0);

    E1_r = []; E2_r = [];
    if ~isempty(E_pair)
        if is_coal; E1_r = E_pair(1);
        else; E1_r = E_pair(1); E2_r = E_pair(2); end
    end

    % Build V(x) staircase
    xe_nm_r = x_edges_r * 1e9;
    xV_r = zeros(1,2*Nv_r); VV_r = zeros(1,2*Nv_r);
    for n = 1:Nv_r
        xV_r(2*n-1) = xe_nm_r(n); xV_r(2*n) = xe_nm_r(n+1);
        VV_r(2*n-1) = V_vec_r(n); VV_r(2*n) = V_vec_r(n);
    end

    % Barrier spans [x_left, x_right, Vb]
    barrier_spans = zeros(0,3);
    in_b = false;  bl = 0;  bV = 0;
    for n = 1:Nv_r
        if V_vec_r(n) > 0 && ~in_b
            bl = xe_nm_r(n);  bV = V_vec_r(n);  in_b = true;
        elseif V_vec_r(n) <= 0 && in_b
            barrier_spans(end+1,:) = [bl, xe_nm_r(n), bV];
            in_b = false;
        end
    end
    if in_b; barrier_spans(end+1,:) = [bl, xe_nm_r(end), bV]; end

    if is_2b_run
        xlims_r  = xlims_global;
        V_ylim_r = V_ylim_each(ir,:);
        E_ylim_r = E_ylim_each(ir,:);
        Emax_r   = cases(ir).Emax_ic;
    else
        xlims_r  = [xnm_r(1), xnm_r(end)];
        V_ylim_r = V_ylim_g;
        E_ylim_r = Ewin;
        if bcase_vals(ir); E_ylim_r = [0.85, 1.10]; end
        Emax_r   = Emax;
    end

    % ------------------------------------------------------------
    % PANEL (a/d/g): Re{psi} / Im{psi}  +  V(x) right axis
    % ------------------------------------------------------------
    axA = axes(fig, 'Units','normalized', 'Position', pos{ir,1});
    hold(axA,'on');  box(axA,'on');

    if is_2b_run
        % 2b col 1: shaded barrier fills + V(x) mapped into psi-space, psi on top
        % V right axis: per-row V_ylim_r with barrier + min/max ticks only
        V_top_2b  = V_ylim_r(2);
        psi_span_2b = psi_ylim(2) - psi_ylim(1);
        v2p_2b = @(v) psi_ylim(1) + (v / V_top_2b) * psi_span_2b;

        draw_barrier_fills(axA, barrier_spans(:,1:2), v2p_2b(0), ...
            arrayfun(v2p_2b, barrier_spans(:,3)'), barrier_fc);
        plot(axA, xV_r, arrayfun(v2p_2b, VV_r), '-', 'Color',S.grey, 'LineWidth',max(LW-0.3,0.5));
        if ~isempty(E1_r)
            plot(axA, xlims_r, [v2p_2b(E1_r) v2p_2b(E1_r)], ':', 'Color',S.grey, 'LineWidth',LW);
        end

        hp1re = plot(axA, xnm_r, real(psi_n_r), '-', 'Color',S.blue, 'LineWidth',LW);
        hp1im = plot(axA, xnm_r, imag(psi_n_r), '-', 'Color',S.red,  'LineWidth',LW);

        axA.XLim = xlims_r;  ylim(axA, psi_ylim);
        axA.YColor = [0 0 0];
        % Ticks: -1, 0, 1 (data is global-normalised so peak ≈ 1)
        psi_ticks_2b = unique([-1, 0, 1]);
        axA.YTick = psi_ticks_2b;
        axA.YTickLabel = {'-1','0','1'};
        axA.FontSize = FS2;  axA.FontName = FN;
        xlabel(axA, 'Position, \itx\rm (nm)', 'FontSize',FS2, 'FontName',FN);
        ylabel(axA, '\Re\{\psi\}, \Im\{\psi\} (norm.)', 'FontSize',FS2, 'FontName',FN);

        % Inline curve labels — all rows
        text(axA, lb2b_re_x(ir), lb2b_re_y(ir), '\Re\{\psi\}', ...
            'Units','normalized','Color',S.blue,'FontSize',FS3,'FontName',FN, ...
            'HorizontalAlignment','left','VerticalAlignment','bottom','Interpreter','tex');
        text(axA, lb2b_im_x(ir), lb2b_im_y(ir), '\Im\{\psi\}', ...
            'Units','normalized','Color',S.red,'FontSize',FS3,'FontName',FN, ...
            'HorizontalAlignment','left','VerticalAlignment','bottom','Interpreter','tex');

        % Right axis: V(x), global V_ylim, ticks = 0 + barrier heights + top
        % No tick labels — ylabel only, to avoid overlap with left axis
        vb_ticks_2b = unique([0, barrier_spans(:,3)', V_ylim_r(2)]);
        vb_ticks_2b = vb_ticks_2b(vb_ticks_2b >= 0 & vb_ticks_2b <= V_ylim_r(2));
        axAR = axes(fig,'Units','normalized','Position',pos{ir,1}, ...
            'YAxisLocation','right','Color','none','XTick',[]);
        axAR.XLim = xlims_r;  ylim(axAR, V_ylim_r);
        axAR.YTick = vb_ticks_2b;
        axAR.YTickLabel = {};   % no numbers — avoids overlap with col 2 left axis
        axAR.YColor = S.grey;  axAR.XAxis.Visible = 'off';
        axAR.FontSize = FS2;  axAR.FontName = FN;
        axAR.TickLength = [0 0];   % hide tick marks too since no labels

    else
        % 3b: map V into psi-space for overlay
        V_top = V_ylim_r(2);
        psi_span = psi_ylim(2) - psi_ylim(1);
        v2p = @(v) psi_ylim(1) + (v / V_top) * psi_span;
        draw_barrier_fills(axA, barrier_spans(:,1:2), v2p(0), ...
            arrayfun(v2p, barrier_spans(:,3)'), barrier_fc);
        plot(axA, xV_r, arrayfun(v2p, VV_r), '-', 'Color',S.grey, 'LineWidth',max(LW-0.3,0.5));
        if ~isempty(E1_r); plot(axA, xlims_r, [v2p(E1_r) v2p(E1_r)], ':', 'Color',S.grey, 'LineWidth',LW); end
        if ~isempty(E2_r); plot(axA, xlims_r, [v2p(E2_r) v2p(E2_r)], ':', 'Color',S.grey, 'LineWidth',LW); end
        hp1re = plot(axA, xnm_r, real(psi_n_r), '-', 'Color',S.blue, 'LineWidth',LW);
        hp1im = plot(axA, xnm_r, imag(psi_n_r), '-', 'Color',S.red,  'LineWidth',LW);
        if has_psi2r
            hp2re = plot(axA, xnm_r, real(psi2_n_r), '--', 'Color',S.blue, 'LineWidth',LW);
            hp2im = plot(axA, xnm_r, imag(psi2_n_r), '--', 'Color',S.red,  'LineWidth',LW);
        end
        xlim(axA, xlims_r);  ylim(axA, psi_ylim);
        all_psi = [real(psi_n_r), imag(psi_n_r)];
        if has_psi2r; all_psi = [all_psi, real(psi2_n_r), imag(psi2_n_r)]; end
        psi_ticks = unique([psi_ylim(1), round(min(all_psi)), 0, round(max(all_psi)), psi_ylim(2)]);
        axA.YTick = psi_ticks;
        axA.YTickLabel = arrayfun(@(v) sprintf('%d',v), psi_ticks, 'UniformOutput',false);
        axA.FontSize = FS;  axA.FontName = FN;
        if ir == nCases
            xlabel(axA, 'Position, \itx\rm (nm)', 'FontSize',FS, 'FontName',FN);
        else
            axA.XTickLabel = {};
        end
        ylabel(axA, '\Re\{\psi\}, \Im\{\psi\} (norm.)', 'FontSize',FS, 'FontName',FN);
        % Right V axis
        vb_ticks = unique([0, barrier_spans(:,3)']);
        vb_ticks = vb_ticks(vb_ticks <= V_ylim_r(2));
        axAR = axes(fig,'Units','normalized','Position',pos{ir,1}, ...
            'YAxisLocation','right','Color','none','XTick',[]);
        xlim(axAR, xlims_r);  ylim(axAR, V_ylim_r);
        axAR.YColor = S.grey;  axAR.YTick = vb_ticks;
        axAR.YTickLabel = arrayfun(@(v) sprintf('%.1f',v), vb_ticks, 'UniformOutput',false);
        axAR.FontSize = FS;  axAR.FontName = FN;  axAR.XAxis.Visible = 'off';
        ylabel(axAR, '\itV\rm(\itx\rm) (eV)', 'FontSize',FS, 'FontName',FN);
        if has_psi2r
            legend(axA, [hp1re, hp2re, hp1im, hp2im], ...
                '\Re\{\psi_1\}','\Re\{\psi_2\}','\Im\{\psi_1\}','\Im\{\psi_2\}', ...
                'Location','northeast','NumColumns',2,'FontSize',FS2,'FontName',FN, ...
                'Interpreter','tex','Box','off');
        else
            lp = '\psi_1'; if is_coal; lp = '\psi_c'; end
            legend(axA, [hp1re, hp1im], ['\Re\{' lp '\}'], ['\Im\{' lp '\}'], ...
                'Location','northeast','NumColumns',2,'FontSize',FS2,'FontName',FN, ...
                'Interpreter','tex','Box','off');
        end
    end

    text(axA, pl_x, pl_y, panel_lbl(ir,1), 'Units','normalized', ...
        'FontSize',FS2,'FontName',FN,'HorizontalAlignment','left','VerticalAlignment','top');

    % ------------------------------------------------------------------
    % PANEL (b/e/h): V(x) left + |psi|^2 twin + phi right
    % ------------------------------------------------------------------
    if is_2b_run
        % 2b col 2: shaded barriers + V(x) mapped into |psi|^2 space, |psi|^2 on same axis
        % phi on right axis (green solid). All axis ticks/labels black.
        axB = axes(fig,'Units','normalized','Position',pos{ir,2});
        hold(axB,'on');  box(axB,'on');

        V_top_2b_b   = V_ylim_r(2);
        psi2_span_2b = mag2_ylim(2) - mag2_ylim(1);
        v2p2_2b      = @(v) mag2_ylim(1) + (v / V_top_2b_b) * psi2_span_2b;

        draw_barrier_fills(axB, barrier_spans(:,1:2), v2p2_2b(0), ...
            arrayfun(v2p2_2b, barrier_spans(:,3)'), barrier_fc);
        plot(axB, xV_r, arrayfun(v2p2_2b, VV_r), '-', 'Color',S.grey, 'LineWidth',max(LW-0.3,0.5));
        if ~isempty(E1_r)
            plot(axB, xlims_r, [v2p2_2b(E1_r) v2p2_2b(E1_r)], ':', 'Color',S.grey, 'LineWidth',LW);
        end

        plot(axB, xnm_r, mag2_r, '-', 'Color',S.purple, 'LineWidth',LW);

        axB.XLim = xlims_r;  ylim(axB, mag2_ylim);
        mag2_ticks_2b = unique([0, round_sig(max(mag2_r),2)]);
        axB.YTick = mag2_ticks_2b;
        axB.YTickLabel = arrayfun(@format_tick_value, mag2_ticks_2b, 'UniformOutput',false);
        axB.YColor = [0 0 0];  axB.FontSize = FS2;  axB.FontName = FN;
        xlabel(axB, 'Position, \itx\rm (nm)', 'FontSize',FS2, 'FontName',FN);
        ylabel(axB, '|\psi|^2 (norm.)', 'FontSize',FS2, 'FontName',FN,'Color',[0 0 0]);

        text(axB, lb2b_m2_x(ir), lb2b_m2_y(ir), '|\psi|^2', ...
            'Units','normalized','Color',S.purple,'FontSize',FS3,'FontName',FN, ...
            'HorizontalAlignment','left','VerticalAlignment','bottom','Interpreter','tex');

        phi_r = unwrap(angle(cases(ir).psi));
        phi_lo = min(phi_r);  phi_hi = max(phi_r);
        phi_rng = max(phi_hi - phi_lo, 1e-6);
        phi_ylim_r2b = [phi_lo - 0.12*phi_rng, phi_hi + 0.12*phi_rng];

        axBR = axes(fig,'Units','normalized','Position',pos{ir,2}, ...
            'YAxisLocation','right','Color','none','XTick',[]);
        hold(axBR,'on');
        plot(axBR, xnm_r, phi_r, '-', 'Color',S.green, 'LineWidth',LW);
        axBR.XLim = xlims_r;  ylim(axBR, phi_ylim_r2b);
        axBR.XAxis.Visible = 'off';
        axBR.YColor = [0 0 0];
        axBR.FontSize = FS2;  axBR.FontName = FN;
        text(axBR, lb2b_ph_x(ir), lb2b_ph_y(ir), '\phi(\itx\rm)', ...
            'Units','normalized','Color',S.green,'FontSize',FS3,'FontName',FN, ...
            'HorizontalAlignment','left','VerticalAlignment','bottom','Interpreter','tex');
        if ir == 1
            ylabel(axBR, '\phi(\itx\rm) (rad)', 'FontSize',FS2, 'FontName',FN);
        else
            axBR.YTickLabel = {};
        end

    else
        % 3b panel (b): |psi|^2 left + phi/V right
        axB = axes(fig,'Units','normalized','Position',pos{ir,2});
        hold(axB,'on');  box(axB,'on');
        V_top = V_ylim_r(2);
        psi2_span = mag2_ylim(2) - mag2_ylim(1);
        v2p2 = @(v) mag2_ylim(1) + (v / V_top) * psi2_span;
        draw_barrier_fills(axB, barrier_spans(:,1:2), v2p2(0), ...
            arrayfun(v2p2, barrier_spans(:,3)'), barrier_fc);
        plot(axB, xV_r, arrayfun(v2p2,VV_r), '-', 'Color',S.grey, 'LineWidth',max(LW-0.3,0.5));
        if ~isempty(E1_r); plot(axB, xlims_r, [v2p2(E1_r) v2p2(E1_r)], ':', 'Color',S.grey, 'LineWidth',LW); end
        if ~isempty(E2_r); plot(axB, xlims_r, [v2p2(E2_r) v2p2(E2_r)], ':', 'Color',S.grey, 'LineWidth',LW); end
        hb1 = plot(axB, xnm_r, mag2_r,  '-',  'Color',S.purple,  'LineWidth',LW);
        if has_psi2r
            hb2 = plot(axB, xnm_r, mag2_r2, '--', 'Color',S.lpurple, 'LineWidth',LW);
        end
        xlim(axB, xlims_r);  ylim(axB, mag2_ylim);
        mag2_ticks = unique([0, round_sig(max(mag2_r),3)]);
        axB.YTick = mag2_ticks;
        axB.YTickLabel = arrayfun(@format_tick_value, mag2_ticks, 'UniformOutput',false);
        axB.YColor = [0 0 0];  axB.FontSize = FS;  axB.FontName = FN;
        if ir == nCases
            xlabel(axB, 'Position, \itx\rm (nm)', 'FontSize',FS, 'FontName',FN);
        else
            axB.XTickLabel = {};
        end
        ylabel(axB, '|\psi|^2 (norm.)', 'FontSize',FS, 'FontName',FN,'Color',[0 0 0]);
        % phi right axis
        phi1_r = unwrap(angle(cases(ir).psi_n));
        phi_lo = min(phi1_r);  phi_hi = max(phi1_r);
        if has_psi2r
            phi2_r = unwrap(angle(cases(ir).psi2_n));
            phi_lo = min(phi_lo,min(phi2_r));  phi_hi = max(phi_hi,max(phi2_r));
        end
        phi_rng = max(phi_hi-phi_lo,1e-6);
        phi_ylim_ic = [phi_lo-0.12*phi_rng, phi_hi+0.12*phi_rng];
        axBR = axes(fig,'Units','normalized','Position',pos{ir,2}, ...
            'YAxisLocation','right','Color','none','XTick',[]);
        hold(axBR,'on');
        hph1 = plot(axBR, xnm_r, phi1_r, '-', 'Color',S.green, 'LineWidth',LW);
        if has_psi2r
            hph2 = plot(axBR, xnm_r, phi2_r, '--', 'Color',S.lgreen, 'LineWidth',LW);
        end
        xlim(axBR, xlims_r);  ylim(axBR, phi_ylim_ic);
        axBR.XAxis.Visible = 'off';  axBR.YColor = [0 0 0];
        axBR.FontSize = FS;  axBR.FontName = FN;
        ylabel(axBR, '\phi(\itx\rm) (rad)', 'FontSize',FS,'FontName',FN,'Color',[0 0 0]);
        if has_psi2r
            legend(axB, [hb1, hb2, hph1, hph2], ...
                '|\psi_1|^2','|\psi_2|^2','\phi_1','\phi_2', ...
                'Location','northeast','NumColumns',2,'FontSize',FS2,'FontName',FN, ...
                'Interpreter','tex','Box','off');
        else
            lb = '|\psi_1|^2'; if is_coal; lb = '|\psi_c|^2'; end
            legend(axB, [hb1, hph1], lb, '\phi_1', ...
                'Location','northeast','NumColumns',2,'FontSize',FS2,'FontName',FN, ...
                'Interpreter','tex','Box','off');
        end
    end

    text(axB, pl_x, pl_y, panel_lbl(ir,2), 'Units','normalized', ...
        'FontSize',FS2,'FontName',FN,'HorizontalAlignment','left','VerticalAlignment','top');

    % ------------------------------------------------------------------
    % PANEL (c/f/i): T(E) horizontal
    % ------------------------------------------------------------------
    axC = axes(fig,'Units','normalized','Position',pos{ir,3}, ...
        'YAxisLocation','right');
    hold(axC,'on');  box(axC,'on');
    plot(axC, T_arr_r, E_arr_r, '-', 'Color','k', 'LineWidth',LW);

    if ~isempty(E1_r)
        plot(axC, [0 1], [E1_r E1_r], ':', 'Color',S.grey, 'LineWidth',max(LW-0.3,0.5));
    end
    if ~isempty(E2_r)
        plot(axC, [0 1], [E2_r E2_r], ':', 'Color',S.grey, 'LineWidth',max(LW-0.3,0.5));
    end

    xlim(axC, [0 1]);  ylim(axC, E_ylim_r);
    axC.YAxis.Color = [0 0 0];
    axC.FontSize = FS;  axC.FontName = FN;

    if is_2b_run
        % E window = V_ylim_r (matches V axis range)
        % Y ticks: 0 + barrier heights + top; plus E1 value
        yticks_2b = unique([0, barrier_spans(:,3)', V_ylim_r(2)]);
        if ~isempty(E1_r)
            yticks_2b = unique([yticks_2b, round(E1_r, 2)]);
        end
        yticks_2b = yticks_2b(yticks_2b >= V_ylim_r(1) & yticks_2b <= V_ylim_r(2));
        axC.YTick = yticks_2b;
        axC.YTickLabel = arrayfun(@(v) sprintf('%.2g',v), yticks_2b, 'UniformOutput',false);
        axC.FontSize = FS2;  axC.FontName = FN;
        xlabel(axC, 'Transmission, \itT', 'FontSize',FS2, 'FontName',FN);
        ylabel(axC, 'Energy, \itE\rm (eV)', 'FontSize',FS2, 'FontName',FN);

        % E1 + T(E1) label — psi_trans style, placed just below E1 line
        if ~isempty(E1_r)
            T1_2b = calc_T(E1_r, V_vec_r, cases(ir).dL, Nv_r, m, echarge, hbar);
            e1s_2b = sprintf('\\itE\\rm_1 = %.2f eV', E1_r);
            t1s_2b = sprintf('\\itT\\rm_1 = %.2f', T1_2b);
            E1_norm = (E1_r - V_ylim_r(1)) / (V_ylim_r(2) - V_ylim_r(1));
            text(axC, lb2b_E1_x(ir), E1_norm + lb2b_E1_dy(ir), [e1s_2b, '   ', t1s_2b], ...
                'Units','normalized','HorizontalAlignment','right','VerticalAlignment','bottom', ...
                'FontSize',FS3,'FontName',FN,'Color','k','Interpreter','tex');
        end
    else
        % 3b: standard E1/E2 text at fixed normalised positions
        if ~isempty(E1_r)
            T1 = calc_T(E1_r, V_vec_r, cases(ir).dL, Nv_r, m, echarge, hbar);
            if is_coal
                e1s = sprintf('\\itE\\rm_c = %.2f eV', E1_r);
                t1s = sprintf('\\itT\\rm(\\itE\\rm_c) = %.2f', T1);
            else
                e1s = sprintf('\\itE\\rm_1 = %.2f eV', E1_r);
                t1s = sprintf('\\itT\\rm(\\itE\\rm_1) = %.2f', T1);
            end
            text(axC, 0.05, 0.05, [e1s, '   ', t1s], 'Units','normalized', ...
                'VerticalAlignment','bottom','HorizontalAlignment','left', ...
                'FontSize',FS2,'FontName',FN,'Color','k');
        end
        if ~isempty(E2_r)
            T2 = calc_T(E2_r, V_vec_r, cases(ir).dL, Nv_r, m, echarge, hbar);
            e2s = sprintf('\\itE\\rm_2 = %.2f eV', E2_r);
            t2s = sprintf('\\itT\\rm(\\itE\\rm_2) = %.2f', T2);
            text(axC, 0.05, 0.13, [e2s, '   ', t2s], 'Units','normalized', ...
                'VerticalAlignment','bottom','HorizontalAlignment','left', ...
                'FontSize',FS2,'FontName',FN,'Color','k');
        end
        % E ticks: min + max only for 3b
        axC.YTick = [E_ylim_r(1), E_ylim_r(2)];
        axC.YTickLabel = {sprintf('%.1f',E_ylim_r(1)), sprintf('%.1f',E_ylim_r(2))};
        if ir == nCases
            xlabel(axC, 'Transmission, \itT', 'FontSize',FS, 'FontName',FN);
        else
            axC.XTickLabel = {};
        end
        ylabel(axC, 'Energy, \itE\rm (eV)', 'FontSize',FS, 'FontName',FN);
    end

    text(axC, pl_x, pl_y, panel_lbl(ir,3), 'Units','normalized', ...
        'FontSize',FS2,'FontName',FN,'HorizontalAlignment','left','VerticalAlignment','top');

end   % for ir

% --- Output filename -----------------------------------------------------
if is_2b_run
    base_name = '2b_psi_series';
else
    fname_parts = {sprintf('%db_psi', max(nBars_vals))};
    for ic = 1:nCases
        if nBars_vals(ic) == 2
            fname_parts{end+1} = sprintf('r%d_b%.2f-%.2f_w%.3f_V%.2f-%.2f', ic, ...
                Lb1_vals(ic)*1e9, Lb2_vals(ic)*1e9, Lw1_vals(ic)*1e9, ...
                Vb1_vals(ic), Vb2_vals(ic));
        else
            fname_parts{end+1} = sprintf('r%d_b%.2f-%.2f-%.2f_w%.3f-%.3f_V%.2f', ic, ...
                Lb1_vals(ic)*1e9, Lb2_vals(ic)*1e9, Lb3_vals(ic)*1e9, ...
                Lw1_vals(ic)*1e9, Lw2_vals(ic)*1e9, Vb1_vals(ic));
        end
    end
    base_name = strjoin(fname_parts, '_');
end

% ---------------------------------------------------------------------
% EXPORT
% ---------------------------------------------------------------------
if export
    % Caption
    cap_lines = {base_name};
    cap_lines{end+1} = sprintf('Layout: %d row(s) x 3 panels (Re{psi}/Im{psi}+V(x), |psi|^2+phi(x), T(E)).', nCases);
    for ic = 1:nCases
        nb = nBars_vals(ic);
        if nb == 2
            cap_lines{end+1} = sprintf('Row %d: %d-barrier, Lb1=%.3g nm, Lb2=%.3g nm, Lw1=%.3g nm, Vb1=%.3g eV, Vb2=%.3g eV.', ...
                ic, nb, Lb1_vals(ic)*1e9, Lb2_vals(ic)*1e9, Lw1_vals(ic)*1e9, Vb1_vals(ic), Vb2_vals(ic));
        else
            cap_lines{end+1} = sprintf('Row %d: %d-barrier, Lb1=%.3g nm, Lb2=%.3g nm, Lb3=%.3g nm, Lw1=%.3g nm, Lw2=%.3g nm, Vb1=%.3g eV, Vb2=%.3g eV, Vb3=%.3g eV.', ...
                ic, nb, Lb1_vals(ic)*1e9, Lb2_vals(ic)*1e9, Lb3_vals(ic)*1e9, ...
                Lw1_vals(ic)*1e9, Lw2_vals(ic)*1e9, ...
                Vb1_vals(ic), Vb2_vals(ic), Vb3_vals(ic));
        end
        ep = cases(ic).E_pair1;
        if numel(ep) == 1
            cap_lines{end+1} = sprintf('Row %d: Ec=%.4f eV, T(Ec)=%.4f.', ic, ep(1), ...
                calc_T(ep(1), cases(ic).V, cases(ic).dL, cases(ic).N, m, echarge, hbar));
        elseif numel(ep) == 2
            cap_lines{end+1} = sprintf('Row %d: E1=%.4f eV, E2=%.4f eV, dE=%.4f eV.', ic, ep(1), ep(2), ep(2)-ep(1));
        end
    end
    cap_lines{end+1} = 'Figure generated by MATLAB script psi_trans.m.';
    cap = strjoin(cap_lines, ' ');

    try
        export_fig(fig, base_name, fig_W_in, fig_H_in, out_fig);
    catch
        set(fig, 'Units','inches', 'Position', [1 1 fig_W_in fig_H_in]);
        set(fig, 'PaperUnits','inches', 'PaperSize', [fig_W_in fig_H_in], ...
            'PaperPosition', [0 0 fig_W_in fig_H_in], 'PaperPositionMode','manual');
        print(fig, fullfile(out_fig, base_name), '-dpdf', '-painters');
        print(fig, fullfile(out_fig, base_name), '-dpng', '-r300');
    end
    fid = fopen(fullfile(out_fig, [base_name '_caption.txt']), 'w');
    fprintf(fid, '%s\n', cap);
    fclose(fid);
    fprintf('Saved: %s\n', fullfile(out_fig, base_name));
else
    fprintf('export = 0 — figure not saved.\n');
end

% ---------------------------------------------------------------------
% LOCAL FUNCTIONS
% ---------------------------------------------------------------------
function y = round_sig(x, n)
if nargin < 2; n = 3; end
y = x;
for k = 1:numel(x)
    if x(k) == 0; y(k) = 0;
    else; y(k) = round(x(k), n - 1 - floor(log10(abs(x(k))))); end
end
end

function s = format_tick_value(v)
if abs(v) < 1e-12; s = '0';
elseif abs(v) >= 10; s = sprintf('%.0f', v);
elseif abs(v) >= 1;  s = sprintf('%.1f', v);
else;                s = sprintf('%.2f', v);
end
s = regexprep(s, '([.]0+)$', '');
s = regexprep(s, '([.]\d*[1-9])0+$', '$1');
end

function draw_barrier_fills(ax, spans, y_lo, y_hi_vec, fc)
if isscalar(y_hi_vec); y_hi_vec = repmat(y_hi_vec, size(spans,1), 1); end
for ib = 1:size(spans,1)
    patch(ax, [spans(ib,1) spans(ib,2) spans(ib,2) spans(ib,1)], ...
        [y_lo y_lo y_hi_vec(ib) y_hi_vec(ib)], fc, ...
        'EdgeColor','none','FaceAlpha',0.35,'HandleVisibility','off');
end
end

function pair_id = assign_resonance_pairs(E_res)
n = numel(E_res);
if n == 0; pair_id = []; return; end
pair_id = zeros(1, n);
if n <= 2; pair_id(:) = 1; return; end
assigned = false(1, n); pid = 0;
while true
    best_gap = inf; best_i = -1;
    for i = 1:(n-1)
        if ~assigned(i) && ~assigned(i+1)
            g = E_res(i+1) - E_res(i);
            if g < best_gap; best_gap = g; best_i = i; end
        end
    end
    if best_i < 0; break; end
    pid = pid + 1;
    pair_id(best_i) = pid; pair_id(best_i+1) = pid;
    assigned(best_i) = true; assigned(best_i+1) = true;
end
for i = 1:n
    if ~assigned(i); pid = pid+1; pair_id(i) = pid; end
end
end

function [N, dL, V] = build_grid(nB, Lb1,Lb2,Lb3,Lw1,Lw2,Vb1,Vb2,Vb3,Vw0,Vw1,Vw2,lL,lR)
seg = 20;
if nB == 2
    regions = {lL,Vw0; Lb1,Vb1; Lw1,Vw1; Lb2,Vb2; lR,Vw0};
else
    regions = {lL,Vw0; Lb1,Vb1; Lw1,Vw1; Lb2,Vb2; Lw2,Vw2; Lb3,Vb3; lR,Vw0};
end
nReg = size(regions,1); N = nReg*seg; dL = zeros(1,N); V = zeros(1,N);
for r = 1:nReg
    idx = (r-1)*seg+(1:seg); dL(idx) = regions{r,1}/seg; V(idx) = regions{r,2};
end
end

function T = calc_T(E, V, dL, N, m, eq, hb)
k = zeros(1,N);
for i = 1:N
    if E >= V(i); k(i) =  sqrt(2*eq*m*(E-V(i)))/hb;
    else;         k(i) = -1i*sqrt(2*eq*m*(V(i)-E))/hb; end
end
P = eye(2);
for n = 1:(N-1); P = P * tmat(k(n), k(n+1), dL(n)); end
T = abs(1/P(1,1))^2;
end

function p = tmat(kn, kn1, dl)
r = kn1/kn; ec = exp(-1i*kn*dl); ed = exp(1i*kn*dl);
p = 0.5 * [(1+r)*ec, (1-r)*ec; (1-r)*ed, (1+r)*ed];
end

function psi = compute_psi(E, V, dL, N, x_seg, nPsi, m, eq, hb)
k = zeros(1,N);
for i = 1:N
    if E >= V(i); k(i) =  sqrt(2*eq*m*(E-V(i)))/hb;
    else;         k(i) = -1i*sqrt(2*eq*m*(V(i)-E))/hb; end
end
P = eye(2);
for n = 1:(N-1); P = P * tmat(k(n), k(n+1), dL(n)); end
Br = P(2,1)/P(1,1);
C = zeros(1,N); D = zeros(1,N); C(1) = 1; D(1) = Br;
for n = 1:(N-1)
    CD = tmat(k(n), k(n+1), dL(n)) \ [C(n); D(n)];
    C(n+1) = CD(1); D(n+1) = CD(2);
end
x_dense = linspace(x_seg(1), x_seg(end), nPsi); psi = zeros(1, nPsi);
for ip = 1:nPsi
    x = x_dense(ip); s = N;
    for ss = 1:(N-1); if x <= x_seg(ss+1); s = ss; break; end; end
    psi(ip) = C(s)*exp(1i*k(s)*(x-x_seg(s))) + D(s)*exp(-1i*k(s)*(x-x_seg(s)));
end
end

function n_inc = psi_lead_norm(psi_dense, x_seg, lead_L)
nPts = numel(psi_dense);
x_full = linspace(x_seg(1), x_seg(end), nPts);
mask = x_full >= (x_seg(1)+0.25*lead_L) & x_full <= (x_seg(1)+0.75*lead_L);
if sum(mask) < 4; mask = x_full < (x_seg(1)+lead_L); end
n_inc = sqrt(mean(abs(psi_dense(mask)).^2));
if n_inc < 1e-30; n_inc = 1; end
end