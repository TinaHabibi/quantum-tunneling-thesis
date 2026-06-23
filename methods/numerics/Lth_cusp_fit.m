% Lth_cusp_fit.m
% Tina Habibi | University of Southern California | 2026
%
% Two-panel figure for the symmetric triple-barrier RTS unity-transmission
% ridge near the coalescence cusp (Ec, Lth):
%   Panel (a): unity ridge + degree-2 even-only quadratic fit
%   Panel (b): unity ridge + degree-3 and degree-4 polynomial fits
%
% Both panels share the same axes window. Crosshairs terminate at the
% cusp point (Ec, Lth). Fit coefficients printed to console.
% Fit variable: w = Lth - Lb2, u = (E - Ec) / u_scale.
%
% Structure: [lead | Lb | Lw | Lb2 | Lw | Lb | lead]
% Method:    Analytic TMM (symmetric 3-barrier closed form)
% Output:    Figures/ and caption .txt

clear; close all; clc;

% --- Style defaults (fallback if style_defaults.m is not on path) -------
try
    S = style_defaults();
catch
    S.fontName  = 'Times New Roman';
    S.fontSize  = 16;  S.fontSize2 = 14;  S.fontSize3 = 12;
    S.lineWidth = 1.6; S.axisLineW = 1.0;
    S.interpreter = 'tex';
    S.blue    = [0.0  0.6  0.9 ]; S.magenta = [0.9  0.0  0.5 ];
    S.purple  = [0.4  0.0  0.8 ]; S.green   = [0.1  0.9  0.4 ];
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

FS  = S.fontSize;
FS2 = S.fontSize2;
LW  = S.lineWidth;

% --- Output directories --------------------------------------------------
out_fig = fullfile(pwd, 'Figures');
if ~exist(out_fig, 'dir'); mkdir(out_fig); end

doExport = 1;

% --- Physical constants ----------------------
hbar = 1.0545715e-34;
m0   = 9.109382e-31;
eC   = 1.6021764e-19;

% --- Structure parameters --------------------
meff = 1.0;
V0   = 1.00;
Vw   = 0.00;
Lb   = 0.40e-9;
Lw   = 0.60e-9;

% --- Grids -----------------------------------
numE  = 20000;
E_vec = linspace(pi*1e-5, 0.70, numE);

numLb2  = 3000;
Lb2Min  = 0.0e-9;
Lb2Max  = 3.5*Lb;
Lb2_vec = linspace(Lb2Min, Lb2Max, numLb2);

% ---------------------------------------------------------------------
% Compute T(E, Lb2) and both unity-ridge branches
% ---------------------------------------------------------------------
m_si             = meff * m0;
T_map            = zeros(numLb2, numE);
UnityRidge_upper = nan(1, numE);
UnityRidge_lower = nan(1, numE);

for idxE = 1:numE
    E  = E_vec(idxE);
    k1 = sqrt(2*m_si*eC*(E - Vw)) / hbar;
    if E < V0
        k2 = 1i * sqrt(2*m_si*eC*(V0 - E)) / hbar;
    else
        k2 = sqrt(2*m_si*eC*(E - V0)) / hbar;
    end

    [alpha, beta] = ab_coeffs(k1, k2, Lb, Lw);
    d       = k1 * k2;
    pref    = -1i / (2*d^3);
    c_vec   = k2 .* Lb2_vec;
    P11_vec = pref .* (alpha.*cos(c_vec) + beta.*sin(c_vec));
    T_map(:, idxE) = 1 ./ abs(P11_vec).^2;

    if E < V0
        UnityRidge_upper(idxE) = ridge_nth_root(k2, alpha, beta, Lb2Min, Lb2Max, 1);
        UnityRidge_lower(idxE) = ridge_nth_root(k2, alpha, beta, Lb2Min, Lb2Max, 2);
    end
end

[Lth, k0] = max(UnityRidge_upper, [], 'omitnan');
Ec         = E_vec(k0);
Lth_nm     = Lth * 1e9;

% ---------------------------------------------------------------------
% Display ranges
% ---------------------------------------------------------------------
y_lo     = 0.68;   % display and fit lower bound — matched
y_hi     = 0.86;
x_lo     = 0.340;
x_hi     = 0.380;
y_lo_fit = y_lo;   % fit window matches display exactly

% Polynomial fits: L_b2(E) = L_th - w,  w = Lth - Lb2
%   u = (E - Ec) / u_scale   (rescaled for conditioning)
% All terms included — ridge is asymmetric over full L_b2 range
% because kappa_2(E) = sqrt(2m(V0-E))/hbar is nonlinear in E.
%
% Deg-2: even-only baseline  w = a2*u^2
% Deg-3: w = a1*u + a2*u^2 + a3*u^3
% Deg-4: w = a1*u + a2*u^2 + a3*u^3 + a4*u^4
EU   = E_vec(isfinite(UnityRidge_upper));
Lb2U = UnityRidge_upper(isfinite(UnityRidge_upper)) * 1e9;
EL   = E_vec(isfinite(UnityRidge_lower));
Lb2L = UnityRidge_lower(isfinite(UnityRidge_lower)) * 1e9;

wU = Lth_nm - Lb2U;
wL = Lth_nm - Lb2L;

% Use wider window for fit (y_lo_fit, full E range) for stable coefficients
mfU = wU >= 0 & Lb2U >= y_lo_fit & Lb2U <= y_hi;
mfL = wL >= 0 & Lb2L >= y_lo_fit & Lb2L <= y_hi;

E_pts   = [EU(mfU), EL(mfL)];
w_pts   = [wU(mfU), wL(mfL)];
u_raw   = E_pts - Ec;
u_scale = max(abs(u_raw));
u_v     = (u_raw / u_scale)';
w_v     = w_pts';

SS_tot = sum((w_v - mean(w_v)).^2);

% Deg-2 (even-only baseline)
V2     = u_v.^2;
b2     = V2 \ w_v;
a2_fit = b2(1) / u_scale^2;
R2_2   = 1 - sum((w_v - V2*b2).^2) / SS_tot;

% Deg-3 (all terms a1, a2, a3)
V3      = [u_v, u_v.^2, u_v.^3];
b3      = V3 \ w_v;
a1_d3   = b3(1) / u_scale^1;
a2_d3   = b3(2) / u_scale^2;
a3_d3   = b3(3) / u_scale^3;
R2_3    = 1 - sum((w_v - V3*b3).^2) / SS_tot;

% Deg-4 (all terms a1, a2, a3, a4)
V4      = [u_v, u_v.^2, u_v.^3, u_v.^4];
b4      = V4 \ w_v;
a1_d4   = b4(1) / u_scale^1;
a2_d4   = b4(2) / u_scale^2;
a3_d4   = b4(3) / u_scale^3;
a4_d4   = b4(4) / u_scale^4;
R2_4    = 1 - sum((w_v - V4*b4).^2) / SS_tot;

c1_fit = 1 / sqrt(a2_fit);   % eV / nm^{1/2}

% --- Print fit coefficients to console -------
fprintf('\n=== Polynomial fit:  w = L_th - L_b2,  u = E - E_c  ===\n');
fprintf('  E_c     = %.6f eV\n', Ec);
fprintf('  L_th    = %.6f nm\n', Lth_nm);
fprintf('  u_scale = %.6f eV\n', u_scale);
fprintf('  Fit window: L_b2 in [%.2f, %.2f] nm  (%d points)\n\n', ...
    y_lo_fit, y_hi, numel(w_v));
fprintf('  deg-2 (even only):\n');
fprintf('    a2 = %.6f nm/eV^2\n', a2_fit);
fprintf('    R^2 = %.6f,  log10(1-R^2) = %.3f\n\n', R2_2, log10(max(1-R2_2,1e-15)));
fprintf('  deg-3:\n');
fprintf('    a1 = %+.6f nm/eV\n',   a1_d3);
fprintf('    a2 = %+.6f nm/eV^2\n', a2_d3);
fprintf('    a3 = %+.6f nm/eV^3\n', a3_d3);
fprintf('    R^2 = %.6f,  log10(1-R^2) = %.3f\n\n', R2_3, log10(max(1-R2_3,1e-15)));
fprintf('  deg-4:\n');
fprintf('    a1 = %+.6f nm/eV\n',   a1_d4);
fprintf('    a2 = %+.6f nm/eV^2\n', a2_d4);
fprintf('    a3 = %+.6f nm/eV^3\n', a3_d4);
fprintf('    a4 = %+.6f nm/eV^4\n', a4_d4);
fprintf('    R^2 = %.6f,  log10(1-R^2) = %.3f\n\n', R2_4, log10(max(1-R2_4,1e-15)));
fprintf('  Sqrt form (deg-2): |E-E_c| ~ %.6f * sqrt(L_th-L_b2)  eV/nm^0.5\n\n', c1_fit);

% --- Dense fit curves (monotone arc from cusp down to y_lo) -
E_dense = linspace(x_lo, x_hi, 2000);
u_d     = E_dense - Ec;

Lb2_d2 = Lth_nm - a2_fit*u_d.^2;
Lb2_d3 = Lth_nm - a1_d3*u_d - a2_d3*u_d.^2 - a3_d3*u_d.^3;
Lb2_d4 = Lth_nm - a1_d4*u_d - a2_d4*u_d.^2 - a3_d4*u_d.^3 - a4_d4*u_d.^4;

mk2 = build_mono_mask(E_dense, Lb2_d2, Ec, y_lo, x_lo, x_hi);
mk3 = build_mono_mask(E_dense, Lb2_d3, Ec, y_lo, x_lo, x_hi);
mk4 = build_mono_mask(E_dense, Lb2_d4, Ec, y_lo, x_lo, x_hi);

% --- Ridge data masked to display window -----
inU = isfinite(UnityRidge_upper) & E_vec >= x_lo & E_vec <= x_hi ...
    & UnityRidge_upper*1e9 >= y_lo & UnityRidge_upper*1e9 <= y_hi;
inL = isfinite(UnityRidge_lower) & E_vec >= x_lo & E_vec <= x_hi ...
    & UnityRidge_lower*1e9 >= y_lo & UnityRidge_lower*1e9 <= y_hi;

% --- Colors — ridge black (background), fits use S palette -
col_ridge = [0 0 0];    % black
col2      = S.purple;   % deg-2
col3      = S.blue;     % deg-3
col4      = S.magenta;  % deg-4

% ---------------------------------------------------------------------
% Figure layout
% ---------------------------------------------------------------------
panel_W_in  = 3.1;
panel_H_in  = 3.0;
cb_w_in     = 0.18;
cb_gap_in   = 0.20;
gap_h_in    = 1.60;
margin_L_in = 1.00;
margin_R_in = 0.55;
margin_B_in = 0.80;
margin_T_in = 0.50;

fig_W_in = margin_L_in + panel_W_in + gap_h_in + panel_W_in + margin_R_in;
fig_H_in = margin_B_in + panel_H_in + margin_T_in;

fig = figure('Color','w','Units','inches','Position',[1 1 fig_W_in fig_H_in]);

pw = panel_W_in / fig_W_in;
ph = panel_H_in / fig_H_in;
x0 = margin_L_in / fig_W_in;
y0 = margin_B_in / fig_H_in;
gh = gap_h_in    / fig_W_in;

pos_a = [x0,           y0, pw, ph];
pos_b = [x0 + pw + gh, y0, pw, ph];

% helper: draw panel with ridge + fits + crosshairs
% crosshairs terminate at (Ec, Lth): vertical from y_lo to Lth, horizontal from x_lo to Ec

% ---------------------------------------------------------------------
% PANEL (a) — ridge + deg-2 fit
% ---------------------------------------------------------------------
ax_a = axes(fig, 'Units','normalized', 'Position', pos_a);
hold(ax_a, 'on');  box(ax_a, 'on');

% Crosshairs — terminate at cusp
plot(ax_a, [Ec, Ec],   [y_lo, Lth_nm],   '--', 'Color', S.grey, 'LineWidth', LW-0.5);
plot(ax_a, [x_lo, Ec], [Lth_nm, Lth_nm], '--', 'Color', S.grey, 'LineWidth', LW-0.5);

% Unity ridge — black, plotted first (background)
hRa = plot(ax_a, E_vec(inU), UnityRidge_upper(inU)*1e9, '-', 'Color', col_ridge, 'LineWidth', LW);
     plot(ax_a, E_vec(inL), UnityRidge_lower(inL)*1e9,  '-', 'Color', col_ridge, 'LineWidth', LW);

% Deg-2 fit — on top of ridge
hF2 = plot(ax_a, E_dense(mk2), Lb2_d2(mk2), '--', 'Color', col2, 'LineWidth', LW+0.2);

% Cusp marker
plot(ax_a, Ec, Lth_nm, 'k.', 'MarkerSize', 16);

hold(ax_a, 'off');
xlim(ax_a, [x_lo, x_hi]);
ylim(ax_a, [y_lo, y_hi]);

xlabel(ax_a, 'Energy, \itE\rm (eV)', 'FontSize', FS, 'FontName', S.fontName);
ylabel(ax_a, 'Central barrier thickness, \itL\rm_{b2} (nm)', ...
    'FontSize', FS, 'FontName', S.fontName);
ax_a.FontSize = FS2;  ax_a.FontName = S.fontName;  ax_a.TickDir = 'in';

% ---- Ticks: numeric values only on axes ----
Ec_round  = round(Ec,  3);
Lth_round = round(Lth_nm, 3);

% X: auto ticks + Ec numeric value
xtk_a = ax_a.XTick;
if ~any(abs(xtk_a - Ec_round) < 0.001)
    ax_a.XTick = sort([xtk_a, Ec_round]);
end
ax_a.XTickLabel = arrayfun(@(v) sprintf('%.2f', v), ax_a.XTick, 'UniformOutput', false);

% Y: 5 evenly spaced ticks, drop any within 0.01 of Lth, then inject Lth
ytk_lin = linspace(y_lo, y_hi, 5);
ytk_lin = ytk_lin(abs(ytk_lin - Lth_round) > 0.01);
ytk_a   = unique(sort([ytk_lin, Lth_round]));
ax_a.YTick      = ytk_a;
ax_a.YTickLabel = arrayfun(@(v) sprintf('%.2f', v), ytk_a, 'UniformOutput', false);

% ---- Inside text labels ----
% Ec — left of vertical crosshair
text(ax_a, Ec_round - 0.001, y_lo + 0.004, '\itE\rm_c', ...
    'FontSize', FS2, 'FontName', S.fontName, ...
    'HorizontalAlignment','right', 'VerticalAlignment','bottom');

% Lth — below horizontal crosshair
text(ax_a, x_lo + 0.001, Lth_round - 0.002, '\itL\rm_{th}', ...
    'FontSize', FS2, 'FontName', S.fontName, ...
    'HorizontalAlignment','left', 'VerticalAlignment','top');

legend(ax_a, [hRa, hF2], ...
    {'Unity transmission ridge', ...
     sprintf('deg 2,  R^2 = %.3f', R2_2)}, ...
    'Location','northwest', 'FontSize', FS2, 'FontName', S.fontName, 'Box','off');
xlim(ax_a, [x_lo, x_hi]);
ylim(ax_a, [y_lo, y_hi]);

text(ax_a, -0.25, 1 + 0.04/ph, '(a)', ...
    'Units','normalized','FontSize',FS,'FontWeight','normal', ...
    'HorizontalAlignment','left','VerticalAlignment','bottom');

% ---------------------------------------------------------------------
% PANEL (b) — ridge + deg-4 and deg-6 fits
% ---------------------------------------------------------------------
ax_b = axes(fig, 'Units','normalized', 'Position', pos_b);
hold(ax_b, 'on');  box(ax_b, 'on');

% Crosshairs — terminate at cusp
plot(ax_b, [Ec, Ec],   [y_lo, Lth_nm],   '--', 'Color', S.grey, 'LineWidth', LW-0.5);
plot(ax_b, [x_lo, Ec], [Lth_nm, Lth_nm], '--', 'Color', S.grey, 'LineWidth', LW-0.5);

% Unity ridge — black, plotted first (background)
hRb = plot(ax_b, E_vec(inU), UnityRidge_upper(inU)*1e9, '-', 'Color', col_ridge, 'LineWidth', LW);
     plot(ax_b, E_vec(inL), UnityRidge_lower(inL)*1e9,  '-', 'Color', col_ridge, 'LineWidth', LW);

% Deg-3 and deg-4 fits — on top of ridge
hF3 = plot(ax_b, E_dense(mk3), Lb2_d3(mk3), '--', 'Color', col3, 'LineWidth', LW+0.2);
hF4 = plot(ax_b, E_dense(mk4), Lb2_d4(mk4), ':',  'Color', col4, 'LineWidth', LW+0.5);

% Cusp marker
plot(ax_b, Ec, Lth_nm, 'k.', 'MarkerSize', 14);

hold(ax_b, 'off');
xlim(ax_b, [x_lo, x_hi]);
ylim(ax_b, [y_lo, y_hi]);

xlabel(ax_b, 'Energy, \itE\rm (eV)', 'FontSize', FS, 'FontName', S.fontName);
ylabel(ax_b, 'Central barrier thickness, \itL\rm_{b2} (nm)', ...
    'FontSize', FS, 'FontName', S.fontName);
ax_b.FontSize = FS2;  ax_b.FontName = S.fontName;  ax_b.TickDir = 'in';

% ---- Ticks: numeric values only on axes ----
% X: auto ticks + Ec numeric value
xtk_b = ax_b.XTick;
if ~any(abs(xtk_b - Ec_round) < 0.001)
    ax_b.XTick = sort([xtk_b, Ec_round]);
end
ax_b.XTickLabel = arrayfun(@(v) sprintf('%.2f', v), ax_b.XTick, 'UniformOutput', false);

% Y: same ticks as panel a
ax_b.YTick      = ytk_a;
ax_b.YTickLabel = arrayfun(@(v) sprintf('%.2f', v), ytk_a, 'UniformOutput', false);

% ---- Inside text labels ----
% Ec — left of vertical crosshair
text(ax_b, Ec_round - 0.001, y_lo + 0.004, '\itE\rm_c', ...
    'FontSize', FS2, 'FontName', S.fontName, ...
    'HorizontalAlignment','right', 'VerticalAlignment','bottom');

% Lth — below horizontal crosshair
text(ax_b, x_lo + 0.001, Lth_round - 0.002, '\itL\rm_{th}', ...
    'FontSize', FS2, 'FontName', S.fontName, ...
    'HorizontalAlignment','left', 'VerticalAlignment','top');

legend(ax_b, [hRb, hF3, hF4], ...
    {'Unity transmission ridge', ...
     sprintf('deg 3,  R^2 = %.3f', R2_3), ...
     sprintf('deg 4,  R^2 = %.3f', R2_4)}, ...
    'Location','northwest', 'FontSize', FS2, 'FontName', S.fontName, 'Box','off');
xlim(ax_b, [x_lo, x_hi]);
ylim(ax_b, [y_lo, y_hi]);

text(ax_b, -0.25, 1 + 0.04/ph, '(b)', ...
    'Units','normalized','FontSize',FS,'FontWeight','normal', ...
    'HorizontalAlignment','left','VerticalAlignment','bottom');

% ---------------------------------------------------------------------
% EXPORT
% ---------------------------------------------------------------------
if doExport
    fname = sprintf('Lth_cusp_fit_Lb%.2f_Lw%.2f_Vb%.2f', Lb*1e9, Lw*1e9, V0);

    cap = sprintf(['Close-up of the unity-transmission ridge $\\Lb[2](E)$ near the ' ...
        'coalescence cusp for the symmetric triple-barrier RTS ' ...
        '($\\Lb = %.3g$\\,nm, $\\Lw = %.3g$\\,nm, $V_0 = %.3g$\\,eV, $m^* = 1.0\\,m_0$). ' ...
        'Crosshairs terminate at the cusp tip $(\\Ec, \\Lth) = (%.4f$\\,eV, $%.4f$\\,nm$)$. ' ...
        '(a) Unity ridge (solid) and degree-2 even-only fit $w = a_2 u^2$ ' ...
        '($a_2 = %.2f$\\,nm/eV$^2$, $\\log_{10}(1-R^2) = %.2f$). ' ...
        '(b) Degree-3 fit (dashed, $\\log_{10}(1-R^2) = %.2f$) and ' ...
        'degree-4 fit (dotted, $\\log_{10}(1-R^2) = %.2f$). ' ...
        'Fit variable: $w = \\Lth - \\Lb[2]$, $u = (E - \\Ec)/u_{\\rm scale}$, ' ...
        '$u_{\\rm scale} = %.4f$\\,eV. ' ...
        'Figure generated by MATLAB script \\texttt{Lth\\_cusp\\_fit.m}.'], ...
        Lb*1e9, Lw*1e9, V0, Ec, Lth_nm, ...
        a2_fit, log10(max(1-R2_2,1e-15)), ...
        log10(max(1-R2_3,1e-15)), log10(max(1-R2_4,1e-15)), ...
        u_scale);

    try
        export_fig(fig, fname, fig_W_in, fig_H_in, out_fig);
    catch
        set(fig, 'Units','inches', 'Position', [1 1 fig_W_in fig_H_in]);
        set(fig, 'PaperUnits','inches', 'PaperSize', [fig_W_in fig_H_in], ...
            'PaperPosition', [0 0 fig_W_in fig_H_in], 'PaperPositionMode','manual');
        print(fig, fullfile(out_fig, fname), '-dpdf', '-painters');
        print(fig, fullfile(out_fig, fname), '-dpng', '-r300');
    end
    fid = fopen(fullfile(out_fig, [fname '_caption.txt']), 'w');
    fprintf(fid, '%s\n', cap);
    fclose(fid);
    fprintf('Saved: %s\n', fullfile(out_fig, fname));
end

% ---------------------------------------------------------------------
% LOCAL FUNCTIONS
% ---------------------------------------------------------------------
function [alpha, beta] = ab_coeffs(k1, k2, Lb, Lw)
    a = k1 * Lw;
    b = k2 * Lb;
    d = k1 * k2;
    f = k1^2 + k2^2;
    g = k1^2 - k2^2;
    alpha = 0.5*d * ( -g^2*sin(2*a) ...
            + cos(2*b).*(-4i*d^2*sin(a)^2 + f^2*sin(2*a)) ...
            + 2*exp(-2i*a)*d*f*sin(2*b) ) ...
            + 2i*d^3*cos(a)^2*cos(2*b);
    beta  = 0.125 * ( 2*f*cos(2*b).*(-g^2 + f^2*cos(2*a) - 4i*d^2*sin(2*a)) ...
            + 4*sin(a).*(g^2*f*sin(a) ...
              - 2*d*(f^2*cos(a) - 1i*(f^2-2*d^2)*sin(a)).*sin(2*b)) ) ...
            - 2i*d^3*cos(a)^2*sin(2*b);
end

function U = ridge_nth_root(k2, alpha, beta, Lb2Min, Lb2Max, rank)
    if ~isfinite(k2) || abs(k2) < 1e-14;  U = NaN;  return;  end
    phiC    = atan(beta ./ alpha);
    nMax    = ceil(abs(k2)*Lb2Max/pi) + 6;
    Lb2Cand = (phiC + (-nMax:nMax)*pi) ./ k2;
    Lb2Cand = Lb2Cand(abs(imag(Lb2Cand)) < 1e-9);
    Lb2Cand = real(Lb2Cand);
    Lb2Cand = Lb2Cand(Lb2Cand >= Lb2Min & Lb2Cand <= Lb2Max);
    if numel(Lb2Cand) < rank;  U = NaN;  return;  end
    sorted = sort(Lb2Cand, 'descend');
    U = sorted(rank);
end

function mask = build_mono_mask(Efv, Lfv, Ec, y_lo, x_lo, x_hi)
% Selects the single connected arc of Lfv that peaks near Ec and
% descends monotonically to y_lo on both sides, within [x_lo, x_hi].
    n    = numel(Efv);
    mask = false(1, n);
    [~, ipk] = min(abs(Efv - Ec));
    i = ipk;
    while i >= 1 && Efv(i) >= x_lo
        if Lfv(i) < y_lo; break; end
        mask(i) = true;
        i = i - 1;
    end
    i = ipk + 1;
    while i <= n && Efv(i) <= x_hi
        if Lfv(i) < y_lo; break; end
        mask(i) = true;
        i = i + 1;
    end
end