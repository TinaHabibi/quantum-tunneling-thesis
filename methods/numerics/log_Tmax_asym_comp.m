% =========================================================================
% log_Tmax_asym_comp.m
% Tina Habibi | University of Southern California | 2026
%
% Two-panel figure comparing maximum transmission across symmetric and
% asymmetric triple-barrier structures.
%   Panel (a): log10(Tmax) vs. central barrier thickness Lb2.
%   Panel (b): max T vs. energy E (maximized over Lb2).
% Symmetric reference plus three asymmetric cases with decreasing Lb1;
% Vb1 raised to restore impedance matching in each case.
%
% Structure: [lead | Lb1 | Lw1 | Lb2 | Lw2 | Lb3 | lead]
% Method:    Transfer matrix method (TMM), piecewise plane-wave basis
% Output:    Figures/ and caption .txt
% =========================================================================

clear; close all; clc;

% --- Style defaults (fallback if style_defaults.m is not on path) -------
try
    S = style_defaults();
catch
    S.fontName  = 'Times New Roman';
    S.fontSize  = 16;  S.fontSize2 = 14;  S.fontSize3 = 12;
    S.lineWidth = 1.6; S.axisLineW = 1.0;
    S.interpreter = 'tex';
    S.blue    = [0.0  0.6  0.9 ]; S.green   = [0.1  0.9  0.4 ];
    S.orange  = [1.0  0.5  0.0 ]; S.magenta = [0.9  0.0  0.5 ];
    S.llgrey  = [0.92 0.92 0.95]; S.lgrey   = [0.72 0.72 0.8 ];
    S.grey    = [0.5  0.5  0.6 ]; S.dgrey   = [0.28 0.28 0.35];
    S.red     = [0.95 0.0  0.25]; S.purple  = [0.4  0.0  0.8 ];
    S.teal    = [0.0  0.75 0.7 ]; S.dblue   = [0.0  0.42 0.82];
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

% --- Physical constants --------------------------------------------------
hbar = 1.0545715e-34;
m0   = 9.109382e-31;
eC   = 1.6021764e-19;
meff = 1.0;

% ---------------------------------------------------------------------
% CASE DEFINITIONS
% ---------------------------------------------------------------------
% Asymmetric cases: decreasing Lb1, Vb1 raised to restore impedance
% matching. Colors: magenta (sym ref, dashed) -> blue -> green -> orange.

% Case 1 — symmetric reference
cases(1).Lb1   = 0.40e-9;
cases(1).Lb3   = 0.40e-9;
cases(1).Lw1   = 0.60e-9;
cases(1).Lw2   = 0.60e-9;
cases(1).Vb    = 1.00;
cases(1).color = S.magenta;
cases(1).ls    = '--';
cases(1).label = 'Sym:  \itL_{\rmb1}\rm=\itL_{\rmb3}\rm=0.40 nm, \itV_{\rmb1}\rm=\itV_{\rmb3}\rm=1.00 eV';

cases(2).Lb1   = 0.10e-9;
cases(2).Lb3   = 0.40e-9;
cases(2).Lw1   = 0.60e-9;
cases(2).Lw2   = 0.60e-9;
cases(2).Vb    = 1.00;
cases(2).color = S.blue;
cases(2).ls    = '-';
cases(2).label = 'Asym: \itL_{\rmb1}\rm=0.10 nm, \itV_{\rmb1}\rm=1.00 eV';

cases(3).Lb1   = 0.05e-9;
cases(3).Lb3   = 0.40e-9;
cases(3).Lw1   = 0.60e-9;
cases(3).Lw2   = 0.60e-9;
cases(3).Vb    = 1.50;
cases(3).color = S.green;
cases(3).ls    = '-';
cases(3).label = 'Asym: \itL_{\rmb1}\rm=0.05 nm, \itV_{\rmb1}\rm=1.50 eV';

cases(4).Lb1   = 0.03e-9;
cases(4).Lb3   = 0.40e-9;
cases(4).Lw1   = 0.60e-9;
cases(4).Lw2   = 0.60e-9;
cases(4).Vb    = 2.40;
cases(4).color = S.orange;
cases(4).ls    = '-';
cases(4).label = 'Asym: \itL_{\rmb1}\rm=0.03 nm, \itV_{\rmb1}\rm=2.40 eV';

fname = 'log_Tmax_sym_vs_asym_dec';
nCases = numel(cases);

% ---------------------------------------------------------------------
% COMPUTATION GRIDS
% ---------------------------------------------------------------------
% Panel (a): fine Lb2, moderate E — smooth Tmax(Lb2) curve.
% Panel (b): coarse Lb2, fine E  — smooth max-over-Lb2 envelope.
% Decoupling these grids gives ~30-50x speedup vs. a shared fine grid.
Lb2Min = 0.0e-9;
Lb2Max = 2.2e-9;

% Panel (a): smooth Tmax(Lb2) curve — fine Lb2, moderate E
numLb2_a  = 300;
numE_a    = 2000;
Lb2_vec_a = linspace(Lb2Min, Lb2Max, numLb2_a);
E_vec_a   = linspace(0.01, 0.70, numE_a);

% Panel (b): smooth max_Lb2 T(E) envelope — coarse Lb2 suffices
% (peak location varies smoothly with E; 60 pts reliably captures the max)
numLb2_b  = 60;
numE_b    = 5000;
Lb2_vec_b = linspace(Lb2Min, Lb2Max, numLb2_b);
E_vec_b   = linspace(0.01, 0.70, numE_b);

% ---------------------------------------------------------------------
% COMPUTE
% ---------------------------------------------------------------------
maxTrans_Lb2 = zeros(nCases, numLb2_a);
maxTrans_E   = zeros(nCases, numE_b);

for ic = 1:nCases
    cs = cases(ic);
    fprintf('Computing case %d/%d (panel a) ...\n', ic, nCases);
    tic;
    [~, mLb2] = compute_T_map(cs.Lb1, cs.Lb3, cs.Lw1, cs.Lw2, ...
        Lb2_vec_a, E_vec_a, cs.Vb, meff, hbar, m0, eC);
    maxTrans_Lb2(ic,:) = mLb2;
    fprintf('  panel a done (%.1f s)\n', toc);

    fprintf('Computing case %d/%d (panel b) ...\n', ic, nCases);
    tic;
    [T_map_b, ~] = compute_T_map(cs.Lb1, cs.Lb3, cs.Lw1, cs.Lw2, ...
        Lb2_vec_b, E_vec_b, cs.Vb, meff, hbar, m0, eC);
    maxTrans_E(ic,:) = max(T_map_b, [], 1);
    fprintf('  panel b done (%.1f s)\n', toc);
end

% ---------------------------------------------------------------------
% FIGURE LAYOUT
% ---------------------------------------------------------------------
panel_W_in     = 3.6;
panel_H_in     = 4.5;
panel_gap_h_in = 1.10;
margin_in      = 0.85;

fig_W_in = margin_in + 2*panel_W_in + panel_gap_h_in + margin_in;
fig_H_in = margin_in + panel_H_in + margin_in;

fig = figure('Color','w','Units','inches','Position',[6 0 fig_W_in fig_H_in]);

pw   = panel_W_in     / fig_W_in;
ph   = panel_H_in     / fig_H_in;
gapH = panel_gap_h_in / fig_W_in;
x0   = margin_in      / fig_W_in;
y0   = margin_in      / fig_H_in;

pos_a = [x0,         y0, pw, ph];
pos_b = [x0+pw+gapH, y0, pw, ph];

% ---------------------------------------------------------------------
% PANEL (a): log10(Tmax) vs. Lb2
% ---------------------------------------------------------------------
ax_a = axes(fig, 'Units','normalized', 'Position', pos_a);
hold(ax_a,'on');  box(ax_a,'on');

h = gobjects(nCases,1);
for ic = 1:nCases
    cs = cases(ic);
    h(ic) = plot(ax_a, Lb2_vec_a*1e9, log10(maxTrans_Lb2(ic,:)), ...
        cs.ls, 'LineWidth', LW, 'Color', cs.color, 'DisplayName', cs.label);
end

xlim(ax_a, [0, Lb2Max*1e9]);
ylim(ax_a, [-4, 1.5]);
ax_a.FontSize = FS;
xlabel(ax_a, 'Central barrier thickness, \itL_{\rmb2}\rm (nm)', 'FontSize', FS);
ylabel(ax_a, 'Maximum transmission, log_{10}(\itT_{\rmmax}\rm)', 'FontSize', FS);

legend(ax_a, h, {cases.label}, ...
    'Location','northeast','Box','off','FontSize',FS2);

text(ax_a, -0.15, 1 + 0.02/ph, '(a)', ...
    'Units','normalized','FontSize',FS,'FontWeight','normal', ...
    'HorizontalAlignment','left','VerticalAlignment','bottom');

% ---------------------------------------------------------------------
% PANEL (b): max T vs. energy E
% ---------------------------------------------------------------------
ax_b = axes(fig, 'Units','normalized', 'Position', pos_b);
hold(ax_b,'on');  box(ax_b,'on');

for ic = 1:nCases
    cs = cases(ic);
    plot(ax_b, E_vec_b, maxTrans_E(ic,:), ...
        cs.ls, 'LineWidth', LW, 'Color', cs.color, 'DisplayName', cs.label);
end

xlim(ax_b, [E_vec_b(1), E_vec_b(end)]);
ylim(ax_b, [0, 1.5]);
ax_b.FontSize = FS;
xlabel(ax_b, 'Energy, \itE\rm (eV)', 'FontSize', FS);
ylabel(ax_b, 'Max. transmission, \itT_{\rmmax}\rm', 'FontSize', FS);

legend(ax_b, {cases.label}, ...
    'Location','northeast','Box','off','FontSize',FS2);

text(ax_b, -0.18, 1 + 0.02/ph, '(b)', ...
    'Units','normalized','FontSize',FS,'FontWeight','normal', ...
    'HorizontalAlignment','left','VerticalAlignment','bottom');

% ---------------------------------------------------------------------
% EXPORT
% ---------------------------------------------------------------------
if doExport
    % Caption
    cap_lines = {'log_Tmax_sym_vs_asym_dec'};
    cap_lines{end+1} = sprintf('Panel (a): log10(Tmax) vs. Lb2 (nm). Panel (b): max T vs. E (eV).');
    cap_lines{end+1} = sprintf('Symmetric reference: Lb1=Lb3=%.3g nm, Vb=%.3g eV.', ...
        cases(1).Lb1*1e9, cases(1).Vb);
    for ic = 2:nCases
        cap_lines{end+1} = sprintf('Asymmetric case %d: Lb1=%.3g nm, Lb3=%.3g nm, Vb1=%.3g eV.', ...
            ic-1, cases(ic).Lb1*1e9, cases(ic).Lb3*1e9, cases(ic).Vb);
    end
    cap_lines{end+1} = sprintf('Lb2 range: %.3g to %.3g nm (%d pts panel a, %d pts panel b).', ...
        Lb2Min*1e9, Lb2Max*1e9, numLb2_a, numLb2_b);
    cap_lines{end+1} = sprintf('E range: %.3g to %.3g eV (%d pts panel a, %d pts panel b).', ...
        E_vec_a(1), E_vec_a(end), numE_a, numE_b);
    cap_lines{end+1} = 'Figure generated by MATLAB script log_Tmax_asym_comp.m.';
    cap = strjoin(cap_lines, ' ');

    fig_path = fullfile(out_fig, fname);
    try
        export_fig(fig, fname, fig_W_in, fig_H_in, out_fig);
    catch
        set(fig, 'Units','inches', 'Position', [1 1 fig_W_in fig_H_in]);
        set(fig, 'PaperUnits','inches', 'PaperSize', [fig_W_in fig_H_in], ...
            'PaperPosition', [0 0 fig_W_in fig_H_in], 'PaperPositionMode','manual');
        print(fig, fig_path, '-dpdf', '-painters');
        print(fig, fig_path, '-dpng', '-r300');
    end
    fid = fopen(fullfile(out_fig, [fname '_caption.txt']), 'w');
    fprintf(fid, '%s\n', cap);
    fclose(fid);
    fprintf('Exported: %s\n', fig_path);
end

% ---------------------------------------------------------------------
% LOCAL FUNCTIONS
% ---------------------------------------------------------------------
function [T, maxTrans] = compute_T_map(Lb1, Lb3, Lw1, Lw2, ...
        Lb2_vec, E_vec, Vb, meff, hbar, m0, eC)

    m      = meff * m0;
    numE   = numel(E_vec);
    numLb2 = numel(Lb2_vec);
    nSeg   = 5;
    Llead  = Lw2;

    T = zeros(numLb2, numE);

    for iLb2 = 1:numLb2
        Lb2 = max(Lb2_vec(iLb2), 1e-12);

        regions = { Llead, 0;  Lb1, Vb;  Lw1, 0; ...
                    Lb2,   Vb; Lw2, 0;   Lb3, Vb;  Llead, 0 };
        nReg = size(regions,1);
        N    = nReg * nSeg;
        dL   = zeros(1,N);
        Vp   = zeros(1,N);
        for r = 1:nReg
            idx     = (r-1)*nSeg + (1:nSeg);
            dL(idx) = regions{r,1} / nSeg;
            Vp(idx) = regions{r,2};
        end

        for iE = 1:numE
            E0 = E_vec(iE);
            k  = zeros(1,N);
            for i = 1:N
                if E0 >= Vp(i)
                    k(i) =  sqrt(2*eC*m*(E0-Vp(i))) / hbar;
                else
                    k(i) = -1i*sqrt(2*eC*m*(Vp(i)-E0)) / hbar;
                end
            end
            bigP = eye(2);
            for n = 1:(N-1)
                kn  = k(n);  kn1 = k(n+1);
                rv  = kn1/kn;
                ec  = exp(-1i*kn*dL(n));
                ed  = exp( 1i*kn*dL(n));
                P   = 0.5*[(1+rv)*ec, (1-rv)*ec; (1-rv)*ed, (1+rv)*ed];
                bigP = bigP * P;
            end
            T(iLb2, iE) = abs(1/bigP(1,1))^2;
        end

        if mod(iLb2,100)==0
            fprintf('    Lb2 %d/%d\n', iLb2, numLb2);
        end
    end

    maxTrans = max(T, [], 2)';
end