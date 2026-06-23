% =========================================================================
% Tsurf_Lth_opt.m
% Tina Habibi | University of Southern California | 2026
%
% Transmission landscape figures for the symmetric triple-barrier RTS.
% Nine figure options controlled by figOption:
%   1 — single 3D surface T(E, Lb2)
%   2 — single 2D map (imagesc), unity ridge + Lth + Ec annotated
%   3 — 3D surface (left) + 2D map (right)
%   4 — 2x2 sweep of 2D maps (sweepParam: Lb | Lw | Vb)
%   5 — plot3 unity-ridge envelope vs. sweepParam (standalone)
%   6 — 2x2 maps (left) + plot3 ridge envelope (right)
%   7 — slope analysis: Lth and Ec vs. Lb and Lw on a dense sweep
%   8 — plot3 ridge envelope (left) + slope-analysis 2x2 (right)
%   9 — 2x2 maps (left) + 3D surface Lth(Lb, Lw) (right)
%
% Structure: [lead | Lb | Lw | Lb2 | Lw | Lb | lead]
% Method:    Analytic TMM in symmetric three-barrier closed form;
%            unity-ridge branches computed via vectorized atan formula
% Output:    Figures/ and caption .txt  (Animations/ if applicable)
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
    S.blue    = [0.0  0.6  0.9 ]; S.dblue   = [0.0  0.42 0.82];
    S.red     = [0.95 0.0  0.25]; S.green   = [0.1  0.9  0.4 ];
    S.magenta = [0.9  0.0  0.5 ]; S.teal    = [0.0  0.75 0.7 ];
    S.purple  = [0.4  0.0  0.8 ]; S.orange  = [1.0  0.5  0.0 ];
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
% USER CONTROLS
% ---------------------------------------------------------------------
figOption  = 6;       % 1 | 2 | 3 | 4 | 5 | 6 | 7 | 8 | 9
slides     = 0;       % 0 = paper  |  1 = slides
sweepParam = 'Lw';    % for figOption 4, 5, 6, 8: 'Lb' | 'Lw' | 'Vb'
doExport   = 1;

% --- figOption 5, 6, 7, 8: sweep range (Lb/Lw in m, Vb in eV if sweepParam='Vb') ---
% NOTE: when sweepParam='Lw' in options 5 and 6, the plot3 internally
% overrides this range to [0.2, 1.0] nm (along with Vb=3 eV and E up to
% 3 eV) to reproduce the canonical Lw plot3 figure.
paramMin   = 0.3e-9;  % Lb or Lw min (m);  Vb min (eV) if sweepParam='Vb'
paramMax   = 0.8e-9;  % Lb or Lw max (m);  Vb max (eV) if sweepParam='Vb'
numParam_3d = 10;     % number of curves in plot3 (figOption 5, 6, 8)
numParam_sl = 100;    % dense sweep for slope-2x2 (figOption 7, 8)
numSurf     = 50;     % Lth(Lb,Lw) surface resolution per axis (figOption 9)

% --- Font and line style -------------------------------------------------
FS  = S.fontSize; 
FS2 = S.fontSize2;   
LW  = S.lineWidth;
FN  = S.fontName;

% Enlarged versions for slides
if slides
    FS = FS + 5;
end

% --- Physical constants --------------------------------------------------
hbar = 1.0545715e-34;
eC   = 1.6021764e-19;
meff = 1.0;
m0   = 9.109382e-31;

% --- Structure parameters ------------------------------------------------
Vb = 1.00;   % eV
Vw = 0.00;   % eV
Lb = 0.40e-9;
Lw = 0.60e-9;

% --- Computation grids ---------------------------------------------------
% 3D grid: Lb2 up to 2.5 nm (wider than display window so plot3 sweeps
% can show tall ridges). E sub-barrier up to 0.70 eV — k2=0 singularity
% at E=Vb remains outside the data domain.
LcMin_3d = 0.0e-9;  LcMax_3d = 2.5e-9;  numLc_3d = 2000;
Emin_3d  = 0.0;     Emax_3d  = 0.70;    numE_3d  = 2000;

% 2D grid: E up to 1.0 eV so the k2=0 singularity sits at the upper edge.
LcMin = LcMin_3d;   LcMax = LcMax_3d;   numLc = numLc_3d;
Emin  = 0.0;        Emax  = 1.00;       numE  = numE_3d;

E_vec_3d  = linspace(Emin_3d, Emax_3d, numE_3d);
Lc_vec    = linspace(LcMin,   LcMax,   numLc);
E_vec     = linspace(Emin, Emax, numE);

% --- Sweep values for figOptions 4, 5, 6, 7, 8 --------------------------
switch sweepParam
    case 'Lb';  sweepVals = [0.30, 0.40, 0.50, 0.60] * 1e-9;
    case 'Lw';  sweepVals = [0.20, 0.60, 1.00, 1.40] * 1e-9;
    case 'Vb';  sweepVals = [0.50, 0.75, 1.00, 1.25];
    otherwise;  error('sweepParam must be ''Lb'', ''Lw'', or ''Vb''.');
end

% Vb is in eV (not m): override paramMin/paramMax if user left defaults in m
if strcmp(sweepParam,'Vb') && paramMax < 1e-3
    paramMin = 0.50;   % eV
    paramMax = 1.50;   % eV
    fprintf(['Note: sweepParam=''Vb'' — overriding paramMin/paramMax to ' ...
             '%.2f/%.2f eV.\n'], paramMin, paramMax);
end

% ---------------------------------------------------------------------
% COMPUTE TRANSMISSION MAPS
% ---------------------------------------------------------------------
% Only compute what the selected figOption requires.
needs_3d_base = ismember(figOption, [1 3]);
needs_2d_base = ismember(figOption, [2 3]);

T_3d = []; Lth_3d = NaN; Ec_3d = NaN;
T_plot = []; E_plot = []; Lc_plot = [];
T_2d = []; UR_2d = []; Lth_2d = NaN; Ec_2d = NaN;

if needs_3d_base
    fprintf('Computing 3D transmission map...\n'); tic;
    [T_3d, ~, Lth_3d, Ec_3d] = compute_T_map(Lb, Lw, Lc_vec, E_vec_3d, ...
        Vb, Vw, meff, hbar, m0, eC);
    toc;
    % Downsample for 3D surface rendering
    ds = 2;
    E_plot  = E_vec_3d(1:ds:end);
    Lc_plot = Lc_vec(1:ds:end);
    T_plot  = T_3d(1:ds:end, 1:ds:end);
end

if needs_2d_base
    fprintf('Computing 2D transmission map...\n'); tic;
    [T_2d, UR_2d, Lth_2d, Ec_2d] = compute_T_map(Lb, Lw, Lc_vec, E_vec, ...
        Vb, Vw, meff, hbar, m0, eC);
    toc;
end

% ---------------------------------------------------------------------
% DISPATCH TO BUILD FUNCTION
% ---------------------------------------------------------------------
switch figOption
    case 1
        [fig, cap] = build_3D(E_plot, Lc_plot, T_plot, Lth_3d, Ec_3d, ...
            Emin_3d, Emax_3d, LcMin_3d, LcMax_3d, Lb, Lw, Vb, FS, LW, FN);
        fname = sprintf('Tsurf_Lth_opt1_Lb%.2f_Lw%.2f_Vb%.2f', Lb*1e9, Lw*1e9, Vb);

    case 2
        [fig, cap] = build_2D(E_vec, Lc_vec, T_2d, UR_2d, Lth_2d, Ec_2d, ...
            Emin, Emax, LcMin, LcMax, Lb, Lw, Vb, FS, LW, FN, '');
        fname = sprintf('Tsurf_Lth_opt2_Lb%.2f_Lw%.2f_Vb%.2f', Lb*1e9, Lw*1e9, Vb);

    case 3
        [fig, cap] = build_3D_2D(E_plot, Lc_plot, T_plot, Lth_3d, Ec_3d, ...
            E_vec, Lc_vec, T_2d, UR_2d, Lth_2d, Ec_2d, ...
            Emin_3d, Emax_3d, Emin, Emax, LcMin, LcMax, Lb, Lw, Vb, ...
            FS, LW, FN, slides);
        fname = sprintf('Tsurf_Lth_opt3_Lb%.2f_Lw%.2f_Vb%.2f', Lb*1e9, Lw*1e9, Vb);

    case 4
        [fig, cap] = build_2x2(sweepParam, sweepVals, Lb, Lw, Vb, Vw, meff, ...
            Lc_vec, E_vec, Emin, Emax, LcMin, LcMax, hbar, m0, eC, FS, LW, FN);
        fname = sprintf('Tsurf_Lth_opt4_sweep%s_Lb%.2f_Lw%.2f_Vb%.2f', ...
            sweepParam, Lb*1e9, Lw*1e9, Vb);

    case 5
        [fig, cap] = build_plot3(sweepParam, paramMin, paramMax, numParam_3d, ...
            Lb, Lw, Vb, Vw, meff, Lc_vec, E_vec_3d, ...
            Emin_3d, Emax_3d, LcMin_3d, LcMax_3d, ...
            hbar, m0, eC, FS, LW, FN);
        fname = sprintf('Tsurf_Lth_opt5_sweep%s_Lb%.2f_Lw%.2f_Vb%.2f', ...
            sweepParam, Lb*1e9, Lw*1e9, Vb);

    case 6
        [fig, cap] = build_2x2_plot3(sweepParam, sweepVals, ...
            paramMin, paramMax, numParam_3d, ...
            Lb, Lw, Vb, Vw, meff, ...
            Lc_vec, E_vec, E_vec_3d, ...
            Emin, Emax, LcMin, LcMax, ...
            Emin_3d, Emax_3d, LcMin_3d, LcMax_3d, ...
            hbar, m0, eC, FS, LW, FN);
        fname = sprintf('Tsurf_Lth_opt6_sweep%s_Lb%.2f_Lw%.2f_Vb%.2f', ...
            sweepParam, Lb*1e9, Lw*1e9, Vb);

    case 7
        [fig, cap] = build_slope_2x2(paramMin, paramMax, numParam_sl, ...
            Lb, Lw, Vb, Vw, meff, Lc_vec, E_vec_3d, ...
            hbar, m0, eC, FS, LW, FN);
        fname = sprintf('Tsurf_Lth_opt7_slope2x2_Lb%.2f_Lw%.2f_Vb%.2f', ...
            Lb*1e9, Lw*1e9, Vb);

    case 8
        [fig, cap] = build_plot3_slope_2x2(sweepParam, paramMin, paramMax, ...
            numParam_3d, numParam_sl, ...
            Lb, Lw, Vb, Vw, meff, Lc_vec, E_vec_3d, ...
            Emin_3d, Emax_3d, LcMin_3d, LcMax_3d, ...
            hbar, m0, eC, FS, LW, FN);
        fname = sprintf('Tsurf_Lth_opt8_sweep%s_Lb%.2f_Lw%.2f_Vb%.2f', ...
            sweepParam, Lb*1e9, Lw*1e9, Vb);

    case 9
        [fig, cap] = build_2x2_surf(numSurf, Lb, Lw, Vb, Vw, meff, ...
            Lc_vec, E_vec, E_vec_3d, ...
            Emin, Emax, LcMin, LcMax, ...
            hbar, m0, eC, FS, LW, FN);
        fname = sprintf('Tsurf_Lth_opt9_surf%d_Vb%.2f', numSurf, Vb);

    otherwise
        error('figOption must be 1–9.');
end

if slides; fname = [fname, '_slides']; end

% ---------------------------------------------------------------------
% EXPORT
% ---------------------------------------------------------------------
if doExport
    fig_W_in = fig.Position(3);
    fig_H_in = fig.Position(4);
    try
        export_fig(fig, fname, fig_W_in, fig_H_in, out_fig);
    catch
        drawnow;  pause(0.05);  drawnow;
        set(fig, 'PaperUnits','inches', 'PaperSize', [fig_W_in fig_H_in], ...
            'PaperPosition', [0 0 fig_W_in fig_H_in], 'PaperPositionMode','manual');
        print(fig, fullfile(out_fig, fname), '-dpng', '-r300', '-painters');
        print(fig, fullfile(out_fig, fname), '-dpdf', '-painters');
    end
    fid = fopen(fullfile(out_fig, [fname '_caption.txt']), 'w');
    fprintf(fid, '%s\n', cap);
    fclose(fid);
    fprintf('Saved: %s\n', fullfile(out_fig, fname));
end


% ---------------------------------------------------------------------
%   OPTION 1 — build_3D: single 3D surface
% ---------------------------------------------------------------------
function [fig, cap] = build_3D(E_plot, Lc_plot, T_plot, Lth, E_at_Lth, ...
                                Emin, Emax, LcMin, LcMax, Lb, Lw, Vb, FS, LW, FN)

% Clamp Lb2 axis range to the canonical Tsurf_Lth.m value (1.5 nm) — the
% data grid extends to 2.5 nm so plot3 sweeps in options 5/6/8 can show
% tall ridges, but for the single 3D surface we want the original tighter
% window (cleaner ticks, better aspect for the dashed Lth markers).
LcMax = min(LcMax, 1.5e-9);

panel_W_in = 4.7;
panel_H_in = 4.6;
margin_L_in = 0.80;
margin_R_in = 2.00;
margin_B_in = 0.80;
margin_T_in = 0.60;

fig_W_in = panel_W_in + margin_L_in + margin_R_in;
fig_H_in = panel_H_in + margin_B_in + margin_T_in;

pw  = panel_W_in / fig_W_in;
ph  = panel_H_in / fig_H_in;
x0f = margin_L_in / fig_W_in;
y0f = margin_B_in / fig_H_in;

fig = figure('Color','w','Units','inches','Position',[2 2 fig_W_in fig_H_in]);
ax  = axes(fig,'Units','normalized','Position',[x0f y0f pw ph]);
hold(ax,'on');

surf(ax, E_plot, Lc_plot*1e9, T_plot, 'EdgeColor','none');

xl = xlabel(ax, 'Energy, \itE\rm (eV)',                          'FontSize',FS,'FontName',FN);
yl = ylabel(ax, 'Central barrier thickness, \itL\rm_{b2} (nm)', 'FontSize',FS,'FontName',FN);
zl = zlabel(ax, 'Transmission, \itT',                            'FontSize',FS,'FontName',FN);

axis(ax, [Emin Emax LcMin*1e9 LcMax*1e9 0 1]);

% x-ticks with E_at_Lth inserted
x_clear = 0.08;
x_base  = 0.1:0.2:Emax;
x_base  = x_base(abs(x_base - E_at_Lth) >= x_clear);
x_ticks = unique(sort([x_base, E_at_Lth]));
xticks(ax, x_ticks);
xlbls = cell(1, numel(x_ticks));
for ii = 1:numel(x_ticks)
    if abs(x_ticks(ii) - E_at_Lth) < 1e-9
        xlbls{ii} = sprintf('%.2f', x_ticks(ii));
    else
        xlbls{ii} = sprintf('%.1f', x_ticks(ii));
    end
end
xticklabels(ax, xlbls);

% y-ticks with Lth inserted
y_clear = 0.12;
y_base  = 0:0.3:LcMax*1e9;
y_base  = y_base(abs(y_base - Lth*1e9) >= y_clear);
y_ticks = unique(sort([y_base, Lth*1e9]));
yticks(ax, y_ticks);
ylbls = cell(1, numel(y_ticks));
for ii = 1:numel(y_ticks)
    if abs(y_ticks(ii) - Lth*1e9) < 1e-9
        ylbls{ii} = sprintf('%.2f', y_ticks(ii));
    else
        ylbls{ii} = sprintf('%.1f', y_ticks(ii));
    end
end
yticklabels(ax, ylbls);

shading interp;
colormap(ax, turbo);
box(ax,'off');
view(ax,45,45);
grid(ax,'on');
set(ax,'XDir','normal','YDir','normal','ZDir','normal');
ax.FontSize   = FS;
ax.SortMethod = 'childorder';

[az,~] = view(ax);
set(xl,'Rotation',az-77,'Position',[0.54 -0.35 0.0]);
set(yl,'Rotation',az-14,'Position',[0.86  0.73 0.0]);
set(zl,'Rotation',90);

cb = colorbar(ax);
cb.Label.String      = 'Transmission, {\itT}';
cb.Label.Interpreter = 'tex';
cb.Label.FontSize    = FS;
cb.Label.FontName    = FN;
cb.Ticks             = 0:0.2:1;
cb.Units             = 'normalized';
cb.Position          = [x0f+pw+0.15, y0f, 0.03, ph];

text(ax,0.14,0.12,0.93,'\itE\rm_1','FontSize',FS,'FontName',FN,'Color','k', ...
    'HorizontalAlignment','center','VerticalAlignment','bottom');
text(ax,0.50,0.25,0.80,'\itE\rm_2','FontSize',FS,'FontName',FN,'Color','k', ...
    'HorizontalAlignment','center','VerticalAlignment','bottom');

nPts = 60;
plot3(ax, repmat(E_at_Lth,1,nPts), repmat(Lth*1e9,1,nPts), linspace(0,1,nPts), ...
    '--','Color','w','LineWidth',LW);
plot3(ax, linspace(E_at_Lth,Emax,nPts), repmat(Lth*1e9,1,nPts), zeros(1,nPts), ...
    '--','Color','w','LineWidth',LW);

% Lth label — above horizontal dashed on floor
text(ax, Emax*0.78, Lth*1e9, 0.02, '\itL\rm_{th}', ...
    'FontSize',FS,'FontName',FN,'Color','w', ...
    'HorizontalAlignment','left','VerticalAlignment','bottom');

% Ec label — just above floor at coalescence energy
text(ax, E_at_Lth, LcMax*1e9*0.03, 0.0, '\itE\rm_c', ...
    'FontSize',FS,'FontName',FN,'Color','w', ...
    'HorizontalAlignment','center','VerticalAlignment','bottom');

% Arrow 1 — Resonance coalescence
tip_fig  = [x0f + pw*0.51,  y0f + ph*0.72];
tail_fig = [x0f + pw*0.58,  y0f + ph*0.79];
annotation(fig,'textarrow', ...
    [tail_fig(1), tip_fig(1)], [tail_fig(2), tip_fig(2)], ...
    'String',              {'Coalescence'}, ...
    'FontSize',            FS, 'FontName',FN, ...
    'HorizontalAlignment', 'left', ...
    'HeadStyle','vback2','HeadLength',6,'HeadWidth',5,'LineWidth',LW);

% Arrow 2 — Exponential decay
tip_fig2  = [x0f + pw*0.59,  y0f + ph*0.55];
tail_fig2 = [x0f + pw*0.66,  y0f + ph*0.62];
annotation(fig,'textarrow', ...
    [tail_fig2(1), tip_fig2(1)], [tail_fig2(2), tip_fig2(2)], ...
    'String',              {'Exponential','decay'}, ...
    'FontSize',            FS, 'FontName',FN, ...
    'HorizontalAlignment', 'left', ...
    'HeadStyle','vback2','HeadLength',6,'HeadWidth',5,'LineWidth',LW);

cap = sprintf(['Transmission surface $T(E,\\,\\Lb[2])$ for the symmetric ' ...
    'three-barrier RTS ($\\Lb = %.2f$\\,nm, $\\Lw = %.2f$\\,nm, ' ...
    '$\\Vz = %.2f$\\,eV, $m^* = 1.0\\,m_0$). ' ...
    'The unity-transmission ridges $E_1$ and $E_2$ merge at the coalescence ' ...
    'point $(\\Ec = %.3f$\\,eV, $\\Lth = %.3f$\\,nm$)$, indicated by dashed lines. ' ...
    'Figure generated by MATLAB script \\texttt{Tsurf\\_Lth\\_opt.m}, option~1.'], ...
    Lb*1e9, Lw*1e9, Vb, E_at_Lth, Lth*1e9);
end


% ---------------------------------------------------------------------
%   OPTION 2 — build_2D  (single 2D imagesc panel)
% ---------------------------------------------------------------------
function [fig, cap] = build_2D(E_vec, Lc_vec, T, UR, Lth, Ec, ...
                                Emin, Emax, LcMin, LcMax, Lb, Lw, Vb, ...
                                FS, LW, FN, tag)

Lc_zm = min(LcMax*1e9, max(Lth*1e9 * 1.50, 0.60));

panel_W = 4.8;  panel_H = 4.4;
mL = 0.80;  mR = 1.35;  mB = 0.75;  mT = 0.55;
fW = panel_W + mL + mR;
fH = panel_H + mB + mT;

fig = figure('Color','w','Units','inches','Position',[2 2 fW fH]);
ax  = axes(fig,'Units','normalized','Position',[mL/fW mB/fH panel_W/fW panel_H/fH]);

draw_2D_panel(ax, fig, E_vec, Lc_vec, T, UR, Lth, Ec, ...
    Emin, Emax, LcMin, Lc_zm, LcMax, FS, LW, FN, tag);

cb = colorbar(ax);
cb.Label.String = 'Transmission, {\itT}';
cb.Label.Interpreter = 'tex';
cb.Label.FontSize = FS;  cb.Label.FontName = FN;
cb.Ticks = 0:0.2:1;
cb.Units = 'normalized';
cb.Position = [mL/fW + panel_W/fW + 0.04, mB/fH, 0.030, panel_H/fH];

cap = make_2D_caption(Lb, Lw, Vb, Lth, Ec, 2);
end


% ---------------------------------------------------------------------
%   OPTION 3 — build_3D_2D  (3D left, 2D right)
% ---------------------------------------------------------------------
function [fig, cap] = build_3D_2D(E_plot, Lc_plot, T_plot, Lth_3d, Ec_3d, ...
                                   E_vec, Lc_vec, T_2d, UR_2d, Lth_2d, Ec_2d, ...
                                   Emin_3d, Emax_3d, Emin, Emax, LcMin, LcMax, ...
                                   Lb, Lw, Vb, FS, LW, FN, slides)

% Clamp Lb2 axis range to the canonical Tsurf_Lth.m value (1.5 nm) — same
% rationale as build_3D (option 1). The data grid extends to 2.5 nm but
% we want the original tighter window for the single-snapshot panels.
LcMax = min(LcMax, 1.5e-9);

% 3D panel geometry — same as option 1
panel_W_in = 4.7;
panel_H_in = 4.6;
mL_3d = 0.80;  mR_3d = 0.40;  mB_3d = 0.80;  mT_3d = 0.60;

% 2D panel geometry
panel_W_2d = 4.6;  panel_H_2d = 4.4;
mL_2d = 1.35;  mR_2d = 1.35;  mB_2d = 0.75;  mT_2d = 0.55;

gapX = 1.10;   % gap between panels (inches)

fig_W = mL_3d + panel_W_in + gapX + mL_2d + panel_W_2d + mR_2d;
fig_H = max(mB_3d + panel_H_in + mT_3d, mB_2d + panel_H_2d + mT_2d);

fig = figure('Color','w','Units','inches','Position',[1 0 fig_W fig_H]);

% ---- (a) 3D panel ----
x0_3d = mL_3d / fig_W;
y0_3d = mB_3d / fig_H;
pw_3d = panel_W_in / fig_W;
ph_3d = panel_H_in / fig_H;

ax3 = axes(fig,'Units','normalized','Position',[x0_3d y0_3d pw_3d ph_3d]);
hold(ax3,'on');

surf(ax3, E_plot, Lc_plot*1e9, T_plot, 'EdgeColor','none');

xl3 = xlabel(ax3, ifelse(slides,'\itE\rm','Energy, \itE\rm (eV)'),                          'FontSize',FS,'FontName',FN);
yl3 = ylabel(ax3, ifelse(slides,'\itL\rm_{b2}','Central barrier thickness, \itL\rm_{b2} (nm)'),'FontSize',FS,'FontName',FN);
zl3 = zlabel(ax3, ifelse(slides,'\itT','Transmission, \itT'),                                'FontSize',FS,'FontName',FN);

axis(ax3,[Emin_3d Emax_3d LcMin*1e9 LcMax*1e9 0 1]);

x_clear = 0.08;
x_base  = 0.1:0.2:Emax_3d;
x_base  = x_base(abs(x_base - Ec_3d) >= x_clear);
x_ticks = unique(sort([x_base, Ec_3d]));
xticks(ax3, x_ticks);
xlbls = arrayfun(@(v) fmtlbl(v,Ec_3d), x_ticks, 'UniformOutput',false);
xticklabels(ax3, xlbls);

y_clear = 0.12;
y_base  = 0:0.3:LcMax*1e9;
y_base  = y_base(abs(y_base - Lth_3d*1e9) >= y_clear);
y_ticks = unique(sort([y_base, Lth_3d*1e9]));
yticks(ax3, y_ticks);
ylbls = arrayfun(@(v) fmtlbl(v,Lth_3d*1e9), y_ticks, 'UniformOutput',false);
yticklabels(ax3, ylbls);

shading interp;  colormap(ax3, turbo);
box(ax3,'off');  view(ax3,45,45);  grid(ax3,'on');
set(ax3,'XDir','normal','YDir','normal','ZDir','normal');
ax3.FontSize = FS;  ax3.SortMethod = 'childorder';

[az3,~] = view(ax3);
set(xl3,'Rotation',az3-77,'Position',[0.54 -0.35 0.0]);
set(yl3,'Rotation',az3-14,'Position',[0.86  0.73 0.0]);
set(zl3,'Rotation',90);

text(ax3,0.14,0.12,0.93,'\itE\rm_1','FontSize',FS,'FontName',FN,'Color','k', ...
    'HorizontalAlignment','center','VerticalAlignment','bottom');
text(ax3,0.50,0.25,0.80,'\itE\rm_2','FontSize',FS,'FontName',FN,'Color','k', ...
    'HorizontalAlignment','center','VerticalAlignment','bottom');

nPts = 60;
plot3(ax3,repmat(Ec_3d,1,nPts),repmat(Lth_3d*1e9,1,nPts),linspace(0,1,nPts), ...
    '--','Color','w','LineWidth',LW);
plot3(ax3,linspace(Ec_3d,Emax_3d,nPts),repmat(Lth_3d*1e9,1,nPts),zeros(1,nPts), ...
    '--','Color','w','LineWidth',LW);

% Lth label — above horizontal dashed on 3D floor
text(ax3, Emax_3d*0.78, Lth_3d*1e9, 0.02, '\itL\rm_{th}', ...
    'FontSize',FS,'FontName',FN,'Color','w', ...
    'HorizontalAlignment','left','VerticalAlignment','bottom');

% Ec label — just above floor at coalescence energy
text(ax3, Ec_3d, LcMax*1e9*0.03, 0.0, '\itE\rm_c', ...
    'FontSize',FS,'FontName',FN,'Color','w', ...
    'HorizontalAlignment','center','VerticalAlignment','bottom');

% Arrow 1 — Resonance coalescence (pointing at cusp)
tip_fig  = [x0_3d + pw_3d*0.51,  y0_3d + ph_3d*0.72];
tail_fig = [x0_3d + pw_3d*0.58,  y0_3d + ph_3d*0.79];
annotation(fig,'textarrow', ...
    [tail_fig(1) tip_fig(1)], [tail_fig(2) tip_fig(2)], ...
    'String',              {'Coalescence'}, ...
    'FontSize',            FS, 'FontName',FN, ...
    'HorizontalAlignment', 'left', ...
    'HeadStyle','vback2','HeadLength',6,'HeadWidth',5,'LineWidth',LW);

% Arrow 2 — Exponential decay (same slope, pointing at post-cusp slope)
tip_fig2  = [x0_3d + pw_3d*0.59,  y0_3d + ph_3d*0.55];
tail_fig2 = [x0_3d + pw_3d*0.66,  y0_3d + ph_3d*0.62];
annotation(fig,'textarrow', ...
    [tail_fig2(1) tip_fig2(1)], [tail_fig2(2) tip_fig2(2)], ...
    'String',              {'Exponential','decay'}, ...
    'FontSize',            FS, 'FontName',FN, ...
    'HorizontalAlignment', 'left', ...
    'HeadStyle','vback2','HeadLength',6,'HeadWidth',5,'LineWidth',LW);

text(ax3,-0.10,1.03,'(a)','Units','normalized', ...
    'FontSize',FS,'FontName',FN,'FontWeight','normal','Color','k', ...
    'HorizontalAlignment','center','VerticalAlignment','bottom');

% ---- (b) 2D panel ----
x0_2d = (mL_3d + panel_W_in + gapX + mL_2d) / fig_W;
y0_2d = mB_2d / fig_H;
pw_2d = panel_W_2d / fig_W;
ph_2d = panel_H_2d / fig_H;
Lc_zm = min(LcMax*1e9, max(Lth_2d*1e9 * 1.50, 0.60));

ax2 = axes(fig,'Units','normalized','Position',[x0_2d y0_2d pw_2d ph_2d]);
draw_2D_panel(ax2, fig, E_vec, Lc_vec, T_2d, UR_2d, Lth_2d, Ec_2d, ...
    Emin, Emax, LcMin, Lc_zm, LcMax, FS, LW, FN, '', 'minimal');

% Lb2 ylabel and ticks to right
ax2.YAxisLocation = 'right';

% Right-side horizontal dashed — from dot to Emax (only if Lth/Ec finite)
if isfinite(Ec_2d) && isfinite(Lth_2d)
    plot(ax2, [Ec_2d Emax], [Lth_2d*1e9 Lth_2d*1e9], ...
        'w--','LineWidth',LW-0.5,'HandleVisibility','off');

    % Lth arrow on right: tail upper-right of dot, arrow points down-left to dot
    ax2_pos = ax2.Position;
    xl_2d = xlim(ax2);  yl_2d = ylim(ax2);
    tip_r  = data2norm(Ec_2d, Lth_2d*1e9, xl_2d, yl_2d, ax2_pos);
    standoff = 0.018;
    tail_r   = tip_r + [0.04, 0.06];
    dir_r    = (tip_r - tail_r) / norm(tip_r - tail_r);
    tip_r_p  = tip_r - standoff * dir_r;
    if all(isfinite([tail_r tip_r_p]))
        annotation(fig,'textarrow', ...
            [tail_r(1), tip_r_p(1)], [tail_r(2), tip_r_p(2)], ...
            'String','\itL\rm_{th}', ...
            'FontSize',FS,'FontName',FN,'HorizontalAlignment','left', ...
            'Color','w','TextColor','w', ...
            'HeadStyle','vback2','HeadLength',6,'HeadWidth',5,'LineWidth',LW);
    end
end

text(ax2,-0.09,1.08,'(b)','Units','normalized', ...
    'FontSize',FS,'FontName',FN,'FontWeight','normal','Color','k', ...
    'HorizontalAlignment','center','VerticalAlignment','bottom');

% Single colorbar — left side of 2D panel
cb2 = colorbar(ax2,'Location','westoutside');
cb2.Label.String = 'Transmission, {\itT}';
cb2.Label.Interpreter = 'tex';
cb2.Label.FontSize = FS;  cb2.Label.FontName = FN;
cb2.Ticks = 0:0.2:1;
cb2.Units = 'normalized';
cb2.Position = [x0_2d - 0.050,  y0_2d,  0.02,  ph_2d];

cap = sprintf(['Transmission $T(E,\\,\\Lb[2])$ for the symmetric ' ...
    'three-barrier RTS ($\\Lb = %.2f$\\,nm, $\\Lw = %.2f$\\,nm, ' ...
    '$\\Vz = %.2f$\\,eV, $m^* = 1.0\\,m_0$): ' ...
    '(a)~3D surface rendering; (b)~2D colour map with the unity-transmission ' ...
    'ridge overlaid and the coalescence point ' ...
    '$(\\Ec = %.3f$\\,eV, $\\Lth = %.3f$\\,nm$)$ marked. ' ...
    'Figure generated by MATLAB script \\texttt{Tsurf\\_Lth\\_opt.m}, option~3.'], ...
    Lb*1e9, Lw*1e9, Vb, Ec_2d, Lth_2d*1e9);
end


% ---------------------------------------------------------------------
%   OPTION 4 — build_2x2  (2×2 sweep, per-panel Ec/Lth ticks)
%   Panel annotations: swept parameter only (top-left).
%   Ec and Lth are traced with dashed drop-lines and marked as ticks on the
%   axes of each panel (no in-panel Ec/Lth text labels, no legend, no title).
% ---------------------------------------------------------------------
function [fig, cap] = build_2x2(sweepParam, sweepVals, Lb, Lw, Vb, Vw, meff, ...
                                 Lc_vec, E_vec, Emin, Emax, LcMin, LcMax, ...
                                 hbar, m0, eC, FS, LW, FN)

panelTags = {'(a)','(b)','(c)','(d)'};
pW = 3.1;  pH = pW - 0.1;
gapX = 0.55;  gapY = 0.55;
mL = 0.85;  mR = 1.15;  mB = 0.90;  mT = 0.40;
fW = mL + 2*pW + gapX + mR;
fH = mB + 2*pH + gapY + mT;

fig = figure('Color','w','Units','inches','Position',[1 1 fW fH]);

% Compute all panels first so we can choose a common y-zoom
Ti_all = cell(1,4);  URi_all = cell(1,4);
Lthi = zeros(1,4);   Eci  = zeros(1,4);
Lbi = zeros(1,4);    Lwi  = zeros(1,4);  Vbi = zeros(1,4);

for ip = 1:4
    Lbi(ip) = Lb;  Lwi(ip) = Lw;  Vbi(ip) = Vb;
    switch sweepParam
        case 'Lb';  Lbi(ip) = sweepVals(ip);
        case 'Lw';  Lwi(ip) = sweepVals(ip);
        case 'Vb';  Vbi(ip) = sweepVals(ip);
    end
    fprintf('Panel %d/4: computing...\n', ip); tic;
    [Ti_all{ip}, URi_all{ip}, Lthi(ip), Eci(ip)] = compute_T_map( ...
        Lbi(ip), Lwi(ip), Lc_vec, E_vec, Vbi(ip), Vw, meff, hbar, m0, eC);
    toc;
end

% Common y-zoom: tallest in-window branch peak across all 4 panels, capped
% at LcMax. Lthi (from compute_T_map) is the GLOBAL max including branches
% far above the imagesc window; using it directly would blow the y-range
% out for thin wells. Use the max in-window finite peak instead.
max_peak_nm = 0;
for k = 1:4
    ub = URi_all{k} * 1e9;
    ub(ub > LcMax*1e9 | ub <= 0) = NaN;
    peak_k = max(ub(:), [], 'omitnan');
    if isfinite(peak_k);  max_peak_nm = max(max_peak_nm, peak_k);  end
end
Lc_zm_common = min(LcMax*1e9, max(max_peak_nm * 1.25, 0.60));

for ip = 1:4
    row = ceil(ip/2);  col = mod(ip-1,2)+1;
    x0 = (mL + (col-1)*(pW+gapX)) / fW;
    y0 = (mB + (2-row)*(pH+gapY)) / fH;

    T_i  = Ti_all{ip};  UR_i = URi_all{ip};
    Lth_i = Lthi(ip);   Ec_i = Eci(ip);

    ax = axes(fig,'Units','normalized','Position',[x0 y0 pW/fW pH/fH]);
    % Lock the outer box so print() doesn't reflow axes to fit tick labels,
    % which would squish the bottom row. Tick labels overflow into margins.
    ax.PositionConstraint = 'innerposition';
    hold(ax,'on');

    imagesc(ax, E_vec, Lc_vec*1e9, T_i);
    axis(ax,'xy');  colormap(ax, turbo);  clim(ax,[0 1]);
    xlim(ax,[Emin Emax]);  ylim(ax,[LcMin*1e9 Lc_zm_common]);
    ax.FontSize = FS;  box(ax,'on');

    if col == 1
        ylabel(ax,'Central barrier thickness, \itL\rm_{b2} (nm)', ...
            'FontSize',FS,'FontName',FN);
    end
    if row == 2
        xlabel(ax,'Energy, \itE\rm (eV)','FontSize',FS,'FontName',FN);
    end

    % Plot all branches (each as a separate dotted curve) and mark every
    % local maximum with a white-filled circle.
    plot_branches_2D(ax, E_vec, UR_i, Lc_zm_common, LW);

    % Restore Ec / Lth ticks on the panel axes (no drop-traces)
    if isfinite(Lth_i) && isfinite(Ec_i)
        ax = insert_special_ticks(ax, Ec_i, Lth_i*1e9, ...
            Emin, Emax, LcMin*1e9, Lc_zm_common, ...
            0.06, 0.10, 0.1:0.2:Emax, 0:0.3:LcMax*1e9);
    end

    % Panel tag — inside top-left
    text(ax,0.04,0.96,panelTags{ip},'Units','normalized', ...
        'FontSize',FS,'FontName',FN,'FontWeight','normal','Color','w', ...
        'HorizontalAlignment','left','VerticalAlignment','top');

    % Panel annotation — swept parameter, top-center at same y as the tag
    switch sweepParam
        case 'Lb';  parStr = sprintf('\\itL\\rm_b = %.2f nm', Lbi(ip)*1e9);
        case 'Lw';  parStr = sprintf('\\itL\\rm_w = %.2f nm', Lwi(ip)*1e9);
        case 'Vb';  parStr = sprintf('\\itV\\rm_b = %.2f eV', Vbi(ip));
    end
    text(ax,0.50,0.96,parStr,'Units','normalized','FontSize',FS,'FontName',FN, ...
        'Color','w','HorizontalAlignment','center','VerticalAlignment','top');

    % Lth annotation — directly below the swept-parameter line, same x
    if isfinite(Lth_i)
        lthStr = sprintf('\\itL\\rm_{th} = %.2f nm', Lth_i*1e9);
        text(ax,0.50,0.86,lthStr,'Units','normalized','FontSize',FS,'FontName',FN, ...
            'Color','w','HorizontalAlignment','center','VerticalAlignment','top');
    end
end

% Shared colorbar — attach to any one panel axes (first in findobj array)
ax_panels = findobj(fig,'Type','axes');
cb = colorbar(ax_panels(1));
cb.Label.String = 'Transmission, {\itT}';
cb.Label.Interpreter = 'tex';
cb.Label.FontSize = FS;  cb.Label.FontName = FN;
cb.Ticks = 0:0.2:1;
cb.Units = 'normalized';
cb.Position = [(mL+2*pW+gapX+0.25)/fW, mB/fH, 0.025, (2*pH+gapY)/fH];

% --- Caption ---
switch sweepParam
    case 'Lb'
        swept_noun = 'outer barrier thicknesses';
        fixed_str  = sprintf('$\\Lw = %.2f$\\,nm, $\\Vz = %.2f$\\,eV, $m^* = 1.0\\,m_0$', ...
            Lw*1e9, Vb);
        panel_strs = arrayfun(@(k) sprintf( ...
            '(%s)~$\\Lb = %.2f$\\,nm, $\\Lth = %.2f$\\,nm', ...
            'a'+k-1, Lbi(k)*1e9, Lthi(k)*1e9), 1:4, 'UniformOutput', false);
    case 'Lw'
        swept_noun = 'well thicknesses';
        fixed_str  = sprintf('$\\Lb = %.2f$\\,nm, $\\Vz = %.2f$\\,eV, $m^* = 1.0\\,m_0$', ...
            Lb*1e9, Vb);
        panel_strs = arrayfun(@(k) sprintf( ...
            '(%s)~$\\Lw = %.2f$\\,nm, $\\Lth = %.2f$\\,nm', ...
            'a'+k-1, Lwi(k)*1e9, Lthi(k)*1e9), 1:4, 'UniformOutput', false);
    case 'Vb'
        swept_noun = 'barrier heights';
        fixed_str  = sprintf('$\\Lb = %.2f$\\,nm, $\\Lw = %.2f$\\,nm, $m^* = 1.0\\,m_0$', ...
            Lb*1e9, Lw*1e9);
        panel_strs = arrayfun(@(k) sprintf( ...
            '(%s)~$\\Vz = %.2f$\\,eV, $\\Lth = %.2f$\\,nm', ...
            'a'+k-1, Vbi(k), Lthi(k)*1e9), 1:4, 'UniformOutput', false);
end
panel_list = strjoin(panel_strs, '; ');

cap = sprintf(['Transmission maps $T(E,\\,\\Lb[2])$ for four %s ' ...
    '(%s): %s. ' ...
    'The white dotted curve traces the unity-transmission ridge and ' ...
    'the white circle marks the coalescence point in each panel. ' ...
    'Figure generated by MATLAB script \\texttt{Tsurf\\_Lth\\_opt.m}, option~4.'], ...
    swept_noun, fixed_str, panel_list);
end


% ---------------------------------------------------------------------
%   OPTION 5 — build_plot3  (standalone unity-ridge envelope, cube-like)
%   A single plot3 panel over a sweep of sweepParam (like Image 2 / Image 3).
% ---------------------------------------------------------------------
function [fig, cap] = build_plot3(sweepParam, paramMin, paramMax, numParam, ...
                                   Lb, Lw, Vb, Vw, meff, Lc_vec, E_vec_3d, ...
                                   Emin_3d, Emax_3d, LcMin_3d, LcMax_3d, ...
                                   hbar, m0, eC, FS, LW, FN)

% --- Lw-mode override: reproduce the canonical Lw plot3 figure ---
% For sweepParam='Lw' the canonical figure uses Vb=3 eV, E up to 3 eV,
% and Lw spanning 0.2-1.0 nm. Override locally so script defaults stay
% canonical (Vb=1, Emax=0.7) for everything else.
if strcmp(sweepParam, 'Lw')
    Vb        = 3.00;
    Emin_3d   = 0.0;
    Emax_3d   = 3.00;
    paramMin  = 0.20e-9;
    paramMax  = 1.00e-9;
    E_vec_3d  = linspace(Emin_3d, Emax_3d, numel(E_vec_3d));
end

[param_vec, URs, Lths, Ecs] = compute_plot3_sweep(sweepParam, ...
    paramMin, paramMax, numParam, Lb, Lw, Vb, Vw, meff, ...
    Lc_vec, E_vec_3d, hbar, m0, eC);

% Layout — cube-like (W slightly less than H)
p3W = 4.4;  p3H = 4.6;
mL = 0.80;  mB = 0.80;  mT = 0.40;
cb_gap = 0.25;  cb_thick = 0.018;  cb_margin_R = 1.00;
fW = mL + p3W + cb_gap + cb_margin_R;
fH = mB + p3H + mT;
p3Y = mB;

fig = figure('Color','w','Units','inches','Position',[1 1 fW fH]);

ax3 = axes(fig,'Units','normalized', ...
    'Position',[mL/fW p3Y/fH p3W/fW p3H/fH], 'Tag','plot3ax');
[Lth_max_nm, param_axis] = draw_plot3_panel(ax3, sweepParam, param_vec, ...
    URs, Lths, Ecs, E_vec_3d, Emin_3d, Emax_3d, LcMin_3d, LcMax_3d, ...
    FS, LW, FN);

% Colorbar — consistent gap + thickness
cb3 = colorbar(ax3);
switch sweepParam
    case 'Lb';  cb3.Label.String = '\itL\rm_b (nm)';
    case 'Lw';  cb3.Label.String = '\itL\rm_w (nm)';
    case 'Vb';  cb3.Label.String = '\itV\rm_b (eV)';
end
cb3.Label.Interpreter = 'tex';
cb3.Label.FontSize    = FS;
cb3.Label.FontName    = FN;
cb3.Units    = 'normalized';
cb3.Position = [(mL + p3W + cb_gap)/fW, p3Y/fH, cb_thick, p3H/fH];

switch sweepParam
    case 'Lb'
        swept_noun = 'outer barrier thickness'; sym = '\Lb';  unit = 'nm';
        fixed_str  = sprintf('$\\Lw = %.2f$\\,nm, $\\Vz = %.2f$\\,eV, $m^* = 1.0\\,m_0$', ...
            Lw*1e9, Vb);
    case 'Lw'
        swept_noun = 'well thickness'; sym = '\Lw';  unit = 'nm';
        fixed_str  = sprintf('$\\Lb = %.2f$\\,nm, $\\Vz = %.2f$\\,eV, $m^* = 1.0\\,m_0$', ...
            Lb*1e9, Vb);
    case 'Vb'
        swept_noun = 'barrier height'; sym = '\Vz';  unit = 'eV';
        fixed_str  = sprintf('$\\Lb = %.2f$\\,nm, $\\Lw = %.2f$\\,nm, $m^* = 1.0\\,m_0$', ...
            Lb*1e9, Lw*1e9);
end

cap = sprintf(['Unity-transmission ridge envelopes $\\Lth(E)$ versus ' ...
    '%s %s (%s): %d curves spanning $%s = %.2f$ to $%.2f$\\,%s, ' ...
    'coloured by $%s$. ' ...
    'Filled circles mark the coalescence point $(\\Ec,\\,\\Lth)$ for each curve. ' ...
    'Figure generated by MATLAB script \\texttt{Tsurf\\_Lth\\_opt.m}, option~5.'], ...
    swept_noun, sym, fixed_str, numParam, ...
    sym, min(param_axis), max(param_axis), unit, sym);
end



% ---------------------------------------------------------------------
%   OPTION 6 — build_2x2_plot3  (2x2 transmission maps + plot3 ridge envelope)
%   Layout (left to right): [2x2 maps] [cb_T] [plot3] [cb_param]
%   - 2x2 maps: four panels at sweepVals (matches option 4 styling).
%   - plot3:    ridge envelopes coloured by sweep parameter (matches opt 5).
% ---------------------------------------------------------------------
function [fig, cap] = build_2x2_plot3(sweepParam, sweepVals, ...
                                       paramMin, paramMax, numParam, ...
                                       Lb, Lw, Vb, Vw, meff, ...
                                       Lc_vec, E_vec, E_vec_3d, ...
                                       Emin, Emax, LcMin, LcMax, ...
                                       Emin_3d, Emax_3d, LcMin_3d, LcMax_3d, ...
                                       hbar, m0, eC, FS, LW, FN)

% --- 2x2 panels use canonical (Vb, E) settings passed in (Vb=1 eV, ---
%     Emax=0.7 eV by default — keep them as-is). The plot3 sweep on the
%     right gets its own parameter set so it can use the canonical Lw
%     reference figure values (Vb=3, E up to 3 eV).
Vb_p3      = Vb;
Emin_3d_p3 = Emin_3d;
Emax_3d_p3 = Emax_3d;
paramMin_p3 = paramMin;
paramMax_p3 = paramMax;
E_vec_3d_p3 = E_vec_3d;
if strcmp(sweepParam, 'Lw')
    Vb_p3       = 3.00;
    Emin_3d_p3  = 0.0;
    Emax_3d_p3  = 3.00;
    paramMin_p3 = 0.20e-9;
    paramMax_p3 = 1.00e-9;
    E_vec_3d_p3 = linspace(Emin_3d_p3, Emax_3d_p3, numel(E_vec_3d));
end

% --- Layout dimensions (inches) ---
% 2x2 panel grid (left side)
pW = 2.5;  pH = 2.4;
gapX_2x2 = 0.50;  gapY_2x2 = 0.55;
W_2x2 = 2*pW + gapX_2x2;
H_2x2 = 2*pH + gapY_2x2;

% plot3 panel (right side) — same dimensions as option 5's standalone
% plot3 so the rendering and aspect look identical across options.
p3H = 4.6;
p3W = 4.4;

% Colorbar geometry — only the T (transmission) colorbar between the 2x2
% block and plot3. The plot3 panel uses a legend, not a colorbar.
cb_thick = 0.018;
cb_gap_T = 0.25;        % gap between 2x2 right edge and T colorbar
gap_mid  = 1.50;        % gap between T cb and plot3 left edge (wider)
mL = 0.85;  mR = 1.20;  mB = 0.85;  mT = 1.10;

fW = mL + W_2x2 + cb_gap_T + cb_thick + gap_mid + p3W + mR;
fH = mB + max(H_2x2, p3H) + mT;

fig = figure('Color','w','Units','inches','Position',[1 1 fW fH]);

% --- LEFT: 2x2 transmission maps --------------------
panelTags_L = {'(a)','(b)','(c)','(d)'};

% Precompute the four panels for a common y-zoom
Ti_all = cell(1,4);  URi_all = cell(1,4);
Lthi   = zeros(1,4); Eci     = zeros(1,4);
Lbi    = zeros(1,4); Lwi     = zeros(1,4);  Vbi = zeros(1,4);

for ip = 1:4
    Lbi(ip) = Lb;  Lwi(ip) = Lw;  Vbi(ip) = Vb;
    switch sweepParam
        case 'Lb';  Lbi(ip) = sweepVals(ip);
        case 'Lw';  Lwi(ip) = sweepVals(ip);
        case 'Vb';  Vbi(ip) = sweepVals(ip);
    end
    fprintf('Panel %d/4: computing...\n', ip); tic;
    [Ti_all{ip}, URi_all{ip}, Lthi(ip), Eci(ip)] = compute_T_map( ...
        Lbi(ip), Lwi(ip), Lc_vec, E_vec, Vbi(ip), Vw, meff, hbar, m0, eC);
    toc;
end

% Common y-zoom — tallest in-window peak across the four panels
max_peak_nm = 0;
for k = 1:4
    ub = URi_all{k} * 1e9;
    ub(ub > LcMax*1e9 | ub <= 0) = NaN;
    pk = max(ub(:), [], 'omitnan');
    if isfinite(pk);  max_peak_nm = max(max_peak_nm, pk);  end
end
Lc_zm_common = min(LcMax*1e9, max(max_peak_nm * 1.25, 0.60));

for ip = 1:4
    row = ceil(ip/2);  col = mod(ip-1,2)+1;
    x0 = (mL + (col-1)*(pW+gapX_2x2)) / fW;
    y0 = (mB + (2-row)*(pH+gapY_2x2)) / fH;

    T_i = Ti_all{ip};  UR_i = URi_all{ip};
    Lth_i = Lthi(ip);  Ec_i = Eci(ip);

    ax = axes(fig,'Units','normalized','Position',[x0 y0 pW/fW pH/fH]);
    ax.PositionConstraint = 'innerposition';
    hold(ax,'on');

    imagesc(ax, E_vec, Lc_vec*1e9, T_i);
    axis(ax,'xy');  colormap(ax, turbo);  clim(ax,[0 1]);
    xlim(ax,[Emin Emax]);  ylim(ax,[LcMin*1e9 Lc_zm_common]);
    ax.FontSize = FS;  box(ax,'on');

    if col == 1
        ylabel(ax,'\itL\rm_{b2} (nm)','FontSize',FS,'FontName',FN);
    end
    if row == 2
        xlabel(ax,'\itE\rm (eV)','FontSize',FS,'FontName',FN);
    end

    plot_branches_2D(ax, E_vec, UR_i, Lc_zm_common, LW);

    % Restore Ec / Lth ticks on the panel axes (no drop-traces)
    if isfinite(Lth_i) && isfinite(Ec_i)
        ax = insert_special_ticks(ax, Ec_i, Lth_i*1e9, ...
            Emin, Emax, LcMin*1e9, Lc_zm_common, ...
            0.06, 0.10, 0.1:0.2:Emax, 0:0.3:LcMax*1e9);
    end

    % Panel tag — inside top-left
    text(ax,0.04,0.96,panelTags_L{ip},'Units','normalized', ...
        'FontSize',FS,'FontName',FN,'FontWeight','normal','Color','w', ...
        'HorizontalAlignment','left','VerticalAlignment','top');

    % Param annotation top-center
    switch sweepParam
        case 'Lb';  parStr = sprintf('\\itL\\rm_b = %.2f nm', Lbi(ip)*1e9);
        case 'Lw';  parStr = sprintf('\\itL\\rm_w = %.2f nm', Lwi(ip)*1e9);
        case 'Vb';  parStr = sprintf('\\itV\\rm_b = %.2f eV', Vbi(ip));
    end
    text(ax,0.50,0.96,parStr,'Units','normalized','FontSize',FS-1,'FontName',FN, ...
        'Color','w','HorizontalAlignment','center','VerticalAlignment','top');

    if isfinite(Lthi(ip))
        lthStr = sprintf('\\itL\\rm_{th} = %.2f nm', Lthi(ip)*1e9);
        text(ax,0.50,0.86,lthStr,'Units','normalized','FontSize',FS-1,'FontName',FN, ...
            'Color','w','HorizontalAlignment','center','VerticalAlignment','top');
    end
end

% Shared T colorbar between 2x2 and plot3
ax_2x2 = findobj(fig,'Type','axes');
cb_T = colorbar(ax_2x2(1));
cb_T.Label.String      = 'Transmission, {\itT}';
cb_T.Label.Interpreter = 'tex';
cb_T.Label.FontSize    = FS;
cb_T.Label.FontName    = FN;
cb_T.Ticks             = 0:0.2:1;
cb_T.Units             = 'normalized';
cb_T.Position          = [(mL + W_2x2 + cb_gap_T)/fW, mB/fH, ...
                          cb_thick, H_2x2/fH];

% --- RIGHT: plot3 ridge envelope --------------------
[param_vec, URs, Lths, Ecs] = compute_plot3_sweep(sweepParam, ...
    paramMin_p3, paramMax_p3, numParam, Lb, Lw, Vb_p3, Vw, meff, ...
    Lc_vec, E_vec_3d_p3, hbar, m0, eC);

p3X = mL + W_2x2 + cb_gap_T + cb_thick + gap_mid;
p3Y = mB + (max(H_2x2, p3H) - p3H) / 2;

ax3 = axes(fig,'Units','normalized', ...
    'Position',[p3X/fW p3Y/fH p3W/fW p3H/fH], 'Tag','plot3ax');
[~, param_axis] = draw_plot3_panel(ax3, sweepParam, param_vec, ...
    URs, Lths, Ecs, E_vec_3d_p3, Emin_3d_p3, Emax_3d_p3, LcMin_3d, LcMax_3d, ...
    FS, LW, FN);

% plot3 legend (replaces colorbar). Sits inside the plot3 panel at top-RIGHT.
switch sweepParam
    case 'Lb';  leg_title = '\itL\rm_b';
    case 'Lw';  leg_title = '\itL\rm_w';
    case 'Vb';  leg_title = '\itV\rm_b';
end
leg = legend(ax3, 'show');
leg.Interpreter      = 'tex';
leg.FontSize         = FS - 1;
leg.FontName         = FN;
leg.Title.String     = leg_title;
leg.Title.Interpreter = 'tex';
leg.Title.FontSize   = FS - 1;
leg.Title.FontWeight = 'normal';
leg.Box              = 'on';
leg.Units            = 'normalized';
% Hardcoded figure-normalized position (per user spec)
leg.Position = [0.890544083237541, 0.466929191175034, ...
                0.088905775075988, 0.397576045627375];

% --- Caption ---
switch sweepParam
    case 'Lb'
        swept_noun_pl = 'outer barrier thicknesses';
        sym  = '\Lb';  unit = 'nm';
        fixed_str = sprintf('$\\Lw = %.2f$\\,nm, $\\Vz = %.2f$\\,eV, $m^* = 1.0\\,m_0$', ...
            Lw*1e9, Vb);
        panel_strs = arrayfun(@(k) sprintf( ...
            '(%s)~$\\Lb = %.2f$\\,nm, $\\Lth = %.2f$\\,nm', ...
            'a'+k-1, Lbi(k)*1e9, Lthi(k)*1e9), 1:4, 'UniformOutput', false);
    case 'Lw'
        swept_noun_pl = 'well thicknesses';
        sym  = '\Lw';  unit = 'nm';
        fixed_str = sprintf('$\\Lb = %.2f$\\,nm, $\\Vz = %.2f$\\,eV, $m^* = 1.0\\,m_0$', ...
            Lb*1e9, Vb);
        panel_strs = arrayfun(@(k) sprintf( ...
            '(%s)~$\\Lw = %.2f$\\,nm, $\\Lth = %.2f$\\,nm', ...
            'a'+k-1, Lwi(k)*1e9, Lthi(k)*1e9), 1:4, 'UniformOutput', false);
    case 'Vb'
        swept_noun_pl = 'barrier heights';
        sym  = '\Vz';  unit = 'eV';
        fixed_str = sprintf('$\\Lb = %.2f$\\,nm, $\\Lw = %.2f$\\,nm, $m^* = 1.0\\,m_0$', ...
            Lb*1e9, Lw*1e9);
        panel_strs = arrayfun(@(k) sprintf( ...
            '(%s)~$\\Vz = %.2f$\\,eV, $\\Lth = %.2f$\\,nm', ...
            'a'+k-1, Vbi(k), Lthi(k)*1e9), 1:4, 'UniformOutput', false);
end
panel_list = strjoin(panel_strs, '; ');

cap = sprintf(['Transmission maps $T(E,\\,\\Lb[2])$ for four %s ' ...
    '(%s): %s. ' ...
    'White dotted curves trace the unity-transmission ridges and white ' ...
    'circles mark coalescence points. ' ...
    'Right panel: unity-transmission ridge envelopes versus $%s$ for a ' ...
    'denser sweep (%d curves), coloured by $%s$ (range $%.2f$--$%.2f$\\,%s); ' ...
    'filled circles mark the coalescence point of each curve. ' ...
    'Figure generated by MATLAB script \\texttt{Tsurf\\_Lth\\_opt.m}, option~6.'], ...
    swept_noun_pl, fixed_str, panel_list, ...
    sym, numParam, sym, ...
    min(param_axis), max(param_axis), unit);
end


% ---------------------------------------------------------------------
%   SHARED HELPER — compute_plot3_sweep
% ---------------------------------------------------------------------
function [param_vec, URs, Lths, Ecs] = compute_plot3_sweep(sweepParam, ...
    paramMin, paramMax, numParam, Lb, Lw, Vb, Vw, meff, ...
    Lc_vec, E_vec_3d, hbar, m0, eC)

param_vec = linspace(paramMin, paramMax, numParam);
URs  = cell(1, numParam);
Lths = zeros(1, numParam);
Ecs  = zeros(1, numParam);

fprintf('Computing plot3 sweep over %s (%d curves)...\n', sweepParam, numParam); tic;
for ip = 1:numParam
    Lb_i = Lb;  Lw_i = Lw;  Vb_i = Vb;
    switch sweepParam
        case 'Lb';  Lb_i = param_vec(ip);
        case 'Lw';  Lw_i = param_vec(ip);
        case 'Vb';  Vb_i = param_vec(ip);
    end
    [UR_i, Lth_i, Ec_i] = compute_branches_only(Lb_i, Lw_i, Lc_vec(end), E_vec_3d, ...
        Vb_i, Vw, meff, hbar, m0, eC);
    URs{ip}  = UR_i;
    Lths(ip) = Lth_i;
    Ecs(ip)  = Ec_i;
end
toc;
end


% ---------------------------------------------------------------------
%   SHARED HELPER — draw_plot3_panel
%   Populates the 3D ridge panel; returns Lth_max_nm and the parameter axis
%   used (nm for Lb/Lw, eV for Vb).
% ---------------------------------------------------------------------
function [Lth_max_nm, param_axis] = draw_plot3_panel(ax3, sweepParam, ...
    param_vec, URs, Lths, Ecs, E_vec_3d, Emin_3d, Emax_3d, ...
    LcMin_3d, LcMax_3d, FS, LW, FN)

hold(ax3,'on');  grid(ax3,'on');

numParam = numel(param_vec);
cmap = turbo(numParam);

if strcmp(sweepParam,'Vb')
    param_axis = param_vec;
else
    param_axis = param_vec * 1e9;
end

Lth_max_nm = max(Lths*1e9, [], 'omitnan');
if ~isfinite(Lth_max_nm) || Lth_max_nm <= 0;  Lth_max_nm = LcMax_3d*1e9;  end
% Clamp so global Lth (unbounded) doesn't push the plot3 z-axis far past
% where in-window peak markers actually sit.
Lth_max_nm = min(Lth_max_nm, LcMax_3d*1e9);

for ip = 1:numParam
    UR_i = URs{ip};
    if isempty(UR_i);  continue;  end
    switch sweepParam
        case 'Lb';  name_ip = sprintf('%.2f nm', param_axis(ip));
        case 'Lw';  name_ip = sprintf('%.2f nm', param_axis(ip));
        case 'Vb';  name_ip = sprintf('%.2f eV', param_axis(ip));
    end
    plot_branches_3D(ax3, E_vec_3d, UR_i, param_axis(ip), ...
        LcMax_3d*1e9, cmap(ip,:), LW, name_ip);
end
hold(ax3,'off');

xlabel(ax3,'\itE\rm (eV)','FontSize',FS,'FontName',FN);
switch sweepParam
    case 'Lb';  ylabel(ax3,'\itL\rm_b (nm)','FontSize',FS,'FontName',FN);
    case 'Lw';  ylabel(ax3,'\itL\rm_w (nm)','FontSize',FS,'FontName',FN);
    case 'Vb';  ylabel(ax3,'\itV\rm_b (eV)','FontSize',FS,'FontName',FN);
end
zlabel(ax3,'\itL\rm_{th} (nm)','FontSize',FS,'FontName',FN);

% Z-axis upper bound — sweep-dependent so the panel is well-zoomed on
% the actual Lth values for each parameter:
%   Lw sweep: peaks stay below ~1.5 nm in the typical range, so cap at 1.5
%   Lb / Vb : peaks can reach 2 nm in the typical range, so cap at 2.0
% Branches are still drawn up to LcMax_3d (the data cap); only the visible
% z-range is restricted.
switch sweepParam
    case 'Lw';  z_cap = 1.5;
    otherwise;  z_cap = 2.0;
end
z_top = min(LcMax_3d * 1e9, z_cap);

axis(ax3,[Emin_3d Emax_3d min(param_axis) max(param_axis) ...
          LcMin_3d*1e9 z_top]);
view(ax3, 45, 30);
ax3.FontSize = FS;
colormap(ax3, turbo);
clim(ax3, [min(param_axis) max(param_axis)]);

% Force the parameter (Lb/Lw/Vb) axis to show its minimum value as a tick.
% Default auto-tick algorithm sometimes drops a half-tick at the lower end.
p_min = min(param_axis);  p_max = max(param_axis);
auto_ticks = ax3.YTick;
auto_ticks = auto_ticks(auto_ticks >= p_min & auto_ticks <= p_max);
if isempty(auto_ticks) || abs(auto_ticks(1) - p_min) > 1e-9
    ax3.YTick = unique([p_min, auto_ticks]);
end
end


% ---------------------------------------------------------------------
%   OPTION 6 — build_slope_2x2  (Lth and Ec vs Lb and Lw, 2x2 grid)
%   Layout:
%       (a) Lth vs Lb     (b) Lth vs Lw
%       (c) Ec  vs Lb     (d) Ec  vs Lw
%   No fitted-slope annotations on the figure (slope reported in caption).
% ---------------------------------------------------------------------
function [fig, cap] = build_slope_2x2(paramMin, paramMax, numParam_sl, ...
                                       Lb, Lw, Vb, Vw, meff, Lc_vec, E_vec_3d, ...
                                       hbar, m0, eC, FS, LW, FN)
% --- Sweep both Lb and Lw on the dense grid ---
% Lw sweep starts higher (Lw=0.20 nm pushes the resonance off-window for
% V0=1 eV; the picker fails to converge below ~0.30 nm).
Lw_min  = max(paramMin, 0.30e-9);
param_Lb = linspace(paramMin, paramMax, numParam_sl);
param_Lw = linspace(Lw_min,   paramMax, numParam_sl);

Lth_Lb = nan(1, numParam_sl);  Ec_Lb = nan(1, numParam_sl);
Lth_Lw = nan(1, numParam_sl);  Ec_Lw = nan(1, numParam_sl);

fprintf('Slope-2x2: sweeping Lb (%d points)...\n', numParam_sl); tic;
for i = 1:numParam_sl
    [~, Lth_i, Ec_i] = compute_branches_only(param_Lb(i), Lw, Lc_vec(end), E_vec_3d, ...
        Vb, Vw, meff, hbar, m0, eC);
    Lth_Lb(i) = Lth_i;  Ec_Lb(i) = Ec_i;
end
toc;

fprintf('Slope-2x2: sweeping Lw (%d points)...\n', numParam_sl); tic;
for i = 1:numParam_sl
    [~, Lth_i, Ec_i] = compute_branches_only(Lb, param_Lw(i), Lc_vec(end), E_vec_3d, ...
        Vb, Vw, meff, hbar, m0, eC);
    Lth_Lw(i) = Lth_i;  Ec_Lw(i) = Ec_i;
end
toc;

% Convert to plot units (nm)
pLb_nm = param_Lb * 1e9;
pLw_nm = param_Lw * 1e9;
Lth_Lb_nm = Lth_Lb * 1e9;
Lth_Lw_nm = Lth_Lw * 1e9;

% Per-column x-limits (top and bottom panels in each column share these)
xlim_Lb = [param_Lb(1), param_Lb(end)] * 1e9;
xlim_Lw = [param_Lw(1), param_Lw(end)] * 1e9;

% --- Layout ---
% Inner labels suppressed (only far-left has y-labels, only bottom has
% x-labels), so the row gap can be tight.
pW = 3.0;  pH = 2.6;
gapX = 0.55;  gapY = 0.55;
mL = 0.95;  mR = 0.50;  mB = 0.95;  mT = 0.45;
fW = mL + 2*pW + gapX + mR;
fH = mB + 2*pH + gapY + mT;

fig = figure('Color','w','Units','inches','Position',[1 1 fW fH]);

panelTags = {'(a)','(b)','(c)','(d)'};

% Panel positions (row=1 top, row=2 bottom)
panel_specs = {
    {1, 1, pLb_nm, Lth_Lb_nm, xlim_Lb, '\itL\rm_b (nm)', '\itL\rm_{th} (nm)'};
    {1, 2, pLw_nm, Lth_Lw_nm, xlim_Lw, '\itL\rm_w (nm)',                  '\itL\rm_{th} (nm)'};
    {2, 1, pLb_nm, Ec_Lb,     xlim_Lb, '\itL\rm_b (nm)', '\itE\rm_c (eV)'};
    {2, 2, pLw_nm, Ec_Lw,     xlim_Lw, '\itL\rm_w (nm)',                  '\itE\rm_c (eV)'};
};

color_top = [0.85 0.15 0.55];   % Lth row — magenta
color_bot = [0.55 0.15 0.85];   % Ec  row — purple

% Shared y-lims: Lth row uses one common range, Ec row uses another.
ylim_Lth = compute_shared_ylim(Lth_Lb_nm, Lth_Lw_nm);
ylim_Ec  = compute_shared_ylim(Ec_Lb,     Ec_Lw);

for ip = 1:4
    spec = panel_specs{ip};
    row  = spec{1};  col  = spec{2};
    xv   = spec{3};  yv   = spec{4};
    xlim_target = spec{5};
    xlab = spec{6};  ylab = spec{7};

    x0 = (mL + (col-1)*(pW+gapX)) / fW;
    y0 = (mB + (2-row)*(pH+gapY)) / fH;

    ax = axes(fig,'Units','normalized','Position',[x0 y0 pW/fW pH/fH]);
    ax.PositionConstraint = 'innerposition';
    hold(ax,'on');  grid(ax,'on');

    valid = isfinite(yv);
    if row == 1
        plot(ax, xv(valid), yv(valid), '-','Color',color_top,'LineWidth',LW);
    else
        plot(ax, xv(valid), yv(valid), '-','Color',color_bot,'LineWidth',LW);
    end

    if row == 2
        xlabel(ax, xlab, 'FontSize',FS,'FontName',FN);
    end
    if col == 1
        ylabel(ax, ylab, 'FontSize',FS,'FontName',FN);
    end
    xlim(ax, xlim_target);
    if row == 1
        ylim(ax, ylim_Lth);
    else
        ylim(ax, ylim_Ec);
    end
    ax.FontSize = FS;

    % Panel tag — inside top-left
    text(ax, 0.04, 0.96, panelTags{ip}, 'Units','normalized', ...
        'FontSize',FS,'FontName',FN,'FontWeight','normal','Color','k', ...
        'HorizontalAlignment','left','VerticalAlignment','top');
end

cap = sprintf(['Coalescence threshold $\\Lth$ and energy $\\Ec$ versus ' ...
    'outer-barrier and well thicknesses ' ...
    '($V_b = %.2f$\\,eV, $m^* = 1.0\\,m_0$, dense sweep of %d points each). ' ...
    '(a)~$\\Lth$ vs $\\Lb$ (other parameter fixed at $\\Lw = %.2f$\\,nm); ' ...
    '(b)~$\\Lth$ vs $\\Lw$ (other parameter fixed at $\\Lb = %.2f$\\,nm); ' ...
    '(c)~$\\Ec$ vs $\\Lb$ (other parameter fixed at $\\Lw = %.2f$\\,nm); ' ...
    '(d)~$\\Ec$ vs $\\Lw$ (other parameter fixed at $\\Lb = %.2f$\\,nm). ' ...
    'Within the linear regime in (a), the slope is approximately $2$. ' ...
    'Figure generated by MATLAB script \\texttt{Tsurf\\_Lth\\_opt.m}, option~6.'], ...
    Vb, numParam_sl, Lw*1e9, Lb*1e9, Lw*1e9, Lb*1e9);
end


% ---------------------------------------------------------------------
%   OPTION 8 — build_plot3_slope_2x2  (plot3 + slope-2x2 combined)
%   Layout: [ plot3 ]  [ Lth(Lb) Lth(Lw) ]
%                      [ Ec (Lb) Ec (Lw) ]
%   plot3 spans the full vertical extent of the slope-2x2 block.
%   sweepParam selects whether plot3 sweeps Lb or Lw; slope-2x2 always shows
%   both. (Vb sweepParam falls back to Lb for the plot3.)
% ---------------------------------------------------------------------
function [fig, cap] = build_plot3_slope_2x2(sweepParam, paramMin, paramMax, ...
                                              numParam_3d, numParam_sl, ...
                                              Lb, Lw, Vb, Vw, meff, ...
                                              Lc_vec, E_vec_3d, ...
                                              Emin_3d, Emax_3d, LcMin_3d, LcMax_3d, ...
                                              hbar, m0, eC, FS, LW, FN)

% ---------- Plot3 sweep ----------
if strcmp(sweepParam, 'Vb')
    plot3_param = 'Lb';   % Vb plot3 doesn't make sense for this option; default
    fprintf('Note: option 8 plot3 panel uses Lb sweep (Vb not supported here).\n');
else
    plot3_param = sweepParam;
end
[param_vec, URs, Lths, Ecs] = compute_plot3_sweep(plot3_param, ...
    paramMin, paramMax, numParam_3d, Lb, Lw, Vb, Vw, meff, ...
    Lc_vec, E_vec_3d, hbar, m0, eC);

% ---------- Dense slope sweep (only the chosen parameter) ----------
param_dense = linspace(paramMin, paramMax, numParam_sl);
Lth_dense = nan(1, numParam_sl);
Ec_dense  = nan(1, numParam_sl);

fprintf('Opt8 slope: sweeping %s (%d points)...\n', plot3_param, numParam_sl); tic;
for i = 1:numParam_sl
    Lb_i = Lb;  Lw_i = Lw;
    switch plot3_param
        case 'Lb';  Lb_i = param_dense(i);
        case 'Lw';  Lw_i = param_dense(i);
    end
    [~, Lth_i, Ec_i] = compute_branches_only(Lb_i, Lw_i, Lc_vec(end), E_vec_3d, ...
        Vb, Vw, meff, hbar, m0, eC);
    Lth_dense(i) = Lth_i;  Ec_dense(i) = Ec_i;
end
toc;

p_nm     = param_dense * 1e9;
Lth_nm   = Lth_dense * 1e9;
xlim_p   = [paramMin paramMax]*1e9;

switch plot3_param
    case 'Lb';  xlab = '\itL\rm_b (nm)';
    case 'Lw';  xlab = '\itL\rm_w (nm)';
end

% ---------- Layout (inches) ----------
% Slope-2x1 column on the right (single column: Lth on top, Ec below)
% Slope panels — nearly square (w = h - 0.1).
% --- LAYOUT KNOBS (edit these to retune option 8) ---
spH = 1.9;            % slope panel HEIGHT (in)
spW = 2.5;            % slope panel WIDTH  (in) -- independent of height
sgapY = 0.55;         % vertical gap between slope panels b and c
H_slope = 2*spH + sgapY;

% Plot3 on the left — same dimensions as option 5's standalone plot3,
% so the rendering is consistent across every option that uses plot3.
p3H = 4.6;
p3W = 4.4;

% No colorbar in this option (legend replaces it). gap_mid is the only
% horizontal spacing between plot3 right edge and slope column left edge.
gap_mid  = 1.30;        % HORIZONTAL gap between plot3 and slope column (in)
mL = 0.85;  mR = 0.50;  mB = 0.95;  mT = 0.40;

fW = mL + p3W + gap_mid + spW + mR;
fH = mB + max(p3H, H_slope) + mT;

fig = figure('Color','w','Units','inches','Position',[1 1 fW fH]);

% ---------- Plot3 panel (a) ----------
p3X = mL;
p3Y = mB + (max(p3H, H_slope) - p3H) / 2;
ax3 = axes(fig,'Units','normalized', ...
    'Position',[p3X/fW p3Y/fH p3W/fW p3H/fH], 'Tag','plot3ax');
[~, param_axis] = draw_plot3_panel(ax3, plot3_param, param_vec, ...
    URs, Lths, Ecs, E_vec_3d, Emin_3d, Emax_3d, LcMin_3d, LcMax_3d, ...
    FS, LW, FN);

% (a) tag — vertically aligned with (b) tag of slope column (at the panel
% top), shifted left in plot3 normalized coords.
text(ax3, -0.05, 0.98, '(a)', 'Units','normalized', ...
    'FontSize',FS,'FontName',FN,'FontWeight','normal','Color','k', ...
    'HorizontalAlignment','center','VerticalAlignment','top');

% Plot3 legend — discrete entries for each Lb/Lw value (replaces colorbar).
% Sits inside the plot3 panel at top-left corner so plot3 keeps its size.
switch plot3_param
    case 'Lb';  leg_title = '\itL\rm_b';
    case 'Lw';  leg_title = '\itL\rm_w';
end
leg = legend(ax3, 'show');
leg.Interpreter = 'tex';
leg.FontSize    = FS - 1;
leg.FontName    = FN;
leg.Title.String = leg_title;
leg.Title.Interpreter = 'tex';
leg.Title.FontSize   = FS - 1;
leg.Title.FontWeight = 'normal';
leg.Box         = 'on';

% --- LEGEND POSITION (figure-normalized [x y w h]) ---
% Edit these four numbers to move/resize the legend within the figure.
leg.Units    = 'normalized';
leg.Position = [0.122632711517007, 0.517765546810555, ...
                0.114035087719297, 0.433419689119171];

% ---------- Slope column ----------
sX0 = mL + p3W + gap_mid;
sY0 = mB + (max(p3H, H_slope) - H_slope) / 2;

color_top = [0.85 0.15 0.55];   % Lth — magenta
color_bot = [0.55 0.15 0.85];   % Ec  — purple

% Panel (b): Lth vs param (top)
y0_top = (sY0 + spH + sgapY) / fH;
ax_b = axes(fig,'Units','normalized', ...
    'Position',[sX0/fW y0_top spW/fW spH/fH]);
ax_b.PositionConstraint = 'innerposition';
hold(ax_b,'on');  grid(ax_b,'on');
v = isfinite(Lth_nm);
plot(ax_b, p_nm(v), Lth_nm(v), '-','Color',color_top,'LineWidth',LW);
ylabel(ax_b, '\itL\rm_{th} (nm)', 'FontSize',FS,'FontName',FN);
xlim(ax_b, xlim_p);
ylim(ax_b, [0.0, 2.0]);    % FIXED Lth y-RANGE (nm)
ax_b.FontSize = FS;
text(ax_b, 0.04, 0.96, '(b)', 'Units','normalized', ...
    'FontSize',FS,'FontName',FN,'FontWeight','normal','Color','k', ...
    'HorizontalAlignment','left','VerticalAlignment','top');

% Panel (c): Ec vs param (bottom)
y0_bot = sY0 / fH;
ax_c = axes(fig,'Units','normalized', ...
    'Position',[sX0/fW y0_bot spW/fW spH/fH]);
ax_c.PositionConstraint = 'innerposition';
hold(ax_c,'on');  grid(ax_c,'on');
v = isfinite(Ec_dense);
plot(ax_c, p_nm(v), Ec_dense(v), '-','Color',color_bot,'LineWidth',LW);
xlabel(ax_c, xlab, 'FontSize',FS,'FontName',FN);
ylabel(ax_c, '\itE\rm_c (eV)', 'FontSize',FS,'FontName',FN);
xlim(ax_c, xlim_p);
ylim(ax_c, [0.0, 0.7]);
ax_c.FontSize = FS;
text(ax_c, 0.04, 0.96, '(c)', 'Units','normalized', ...
    'FontSize',FS,'FontName',FN,'FontWeight','normal','Color','k', ...
    'HorizontalAlignment','left','VerticalAlignment','top');

% Caption mentions slope ~2 only when sweepParam = 'Lb' (Lth vs Lb is the
% canonical linear regime; Lth vs Lw plateaus, so the "slope ~ 2" claim
% doesn't apply there).
if strcmp(plot3_param, 'Lb')
    slope_clause = 'Within the linear regime in (b), the slope is approximately~$2$. ';
else
    slope_clause = '';
end

cap = sprintf(['(a)~Unity-transmission ridge envelopes $\\Lth(E)$ versus ' ...
    '$%s$ for %d sweep values, coloured by the sweep parameter; filled ' ...
    'circles mark the coalescence point of each curve. ' ...
    '(b)~Coalescence threshold $\\Lth$ and ' ...
    '(c)~coalescence energy $\\Ec$ versus $%s$ on a dense sweep ' ...
    '(%d points, $V_b = %.2f$\\,eV, $m^* = 1.0\\,m_0$). ' ...
    '%s' ...
    'Figure generated by MATLAB script \\texttt{Tsurf\\_Lth\\_opt.m}, option~8.'], ...
    plot3_param, numParam_3d, plot3_param, numParam_sl, Vb, slope_clause);
end


% ---------------------------------------------------------------------
%   OPTION 9 — build_2x2_surf  (2x2 transmission maps + 3D Lth(Lb,Lw) surf)
%   Layout (left to right): [2x2 maps] [cb_T] [surf] [cb_Lth]
%   - 2x2 maps: four panels at four hardcoded (Lb, Lw) sample points,
%               same styling as option 4/6 (white branches, peak dots,
%               Ec/Lth ticks, top-left tag, top-center param + Lth annot.).
%   - surf:     Lth(Lb, Lw) on a numSurf x numSurf grid (turbo, view -52,10),
%               with black-edged white scatter markers at the four panel
%               points so they're visually pinned on the surface.
% ---------------------------------------------------------------------
function [fig, cap] = build_2x2_surf(numSurf, Lb, Lw, Vb, Vw, meff, ...
                                      Lc_vec, E_vec, E_vec_3d, ...
                                      Emin, Emax, LcMin, LcMax, ...
                                      hbar, m0, eC, FS, LW, FN)

% --- Hardcoded 4 sample points (Lb, Lw) in nm — edit here to change them
% --- Hardcoded 4 sample points (Lb, Lw) in nm — placed in the interior of
%     the surface domain so markers don't get swallowed by the axis edges.
sample_pts_nm = [0.30, 0.35; ...   % (a) - low Lb, low Lw
                 0.70, 0.35; ...   % (b) - high Lb, low Lw
                 0.30, 0.55; ...   % (c) - low Lb, high Lw
                 0.55, 0.45];      % (d) - mid Lb, mid Lw
panelTags = {'(a)','(b)','(c)','(d)'};

% --- Surface sweep ranges — fixed window, decoupled from the sample
%     points so they sit comfortably in the interior. Matches the reference
%     Lth_3D.m extents (Lb 0.2-0.8 nm, Lw 0.3-0.6 nm).
Lb_min_nm = 0.20;  Lb_max_nm = 0.80;
Lw_min_nm = 0.30;  Lw_max_nm = 0.60;
Lb_surf_vec = linspace(Lb_min_nm, Lb_max_nm, numSurf) * 1e-9;
Lw_surf_vec = linspace(Lw_min_nm, Lw_max_nm, numSurf) * 1e-9;

% --- Layout dimensions (inches) ---
% 2x2 panel grid (right side now)
pW = 2.5;  pH = 2.4;
gapX_2x2 = 0.50;  gapY_2x2 = 0.55;
W_2x2 = 2*pW + gapX_2x2;
H_2x2 = 2*pH + gapY_2x2;

% surf panel (left side now) — same dimensions as option 5 plot3 for consistency
sH = 4.6;  sW = 4.4;

% Layout (left to right):
%   [ surf ] gap_mid [ 2x2 ] [cb_T]
% (Lth colorbar removed — surf reads its values from the z-axis directly.)
cb_thick = 0.018;
gap_mid  = 1.10;        % gap between surf and 2x2
cb_gap_T = 0.25;        % gap between 2x2 right edge and T colorbar
mL = 0.85;  mR = 1.15;  mB = 0.85;  mT = 0.40;

fW = mL + sW + gap_mid + W_2x2 + cb_gap_T + cb_thick + mR;
fH = mB + max(H_2x2, sH) + mT;

fig = figure('Color','w','Units','inches','Position',[1 1 fW fH]);

% --- LEFT: 2x2 transmission maps --------------------
Ti_all = cell(1,4);  URi_all = cell(1,4);
Lthi   = zeros(1,4); Eci     = zeros(1,4);

for ip = 1:4
    Lb_i = sample_pts_nm(ip,1) * 1e-9;
    Lw_i = sample_pts_nm(ip,2) * 1e-9;
    fprintf('Panel %d/4: computing (Lb=%.2f nm, Lw=%.2f nm)...\n', ...
        ip, sample_pts_nm(ip,1), sample_pts_nm(ip,2));  tic;
    [Ti_all{ip}, URi_all{ip}, Lthi(ip), Eci(ip)] = compute_T_map( ...
        Lb_i, Lw_i, Lc_vec, E_vec, Vb, Vw, meff, hbar, m0, eC);
    toc;
end

% Common y-zoom — tallest in-window peak across the four panels
max_peak_nm = 0;
for k = 1:4
    ub = URi_all{k} * 1e9;
    ub(ub > LcMax*1e9 | ub <= 0) = NaN;
    pk = max(ub(:), [], 'omitnan');
    if isfinite(pk);  max_peak_nm = max(max_peak_nm, pk);  end
end
Lc_zm_common = min(LcMax*1e9, max(max_peak_nm * 1.25, 0.60));

% X-offset where the 2x2 grid begins (right of surf, with gap_mid between)
x0_2x2 = mL + sW + gap_mid;

for ip = 1:4
    row = ceil(ip/2);  col = mod(ip-1,2)+1;
    x0 = (x0_2x2 + (col-1)*(pW+gapX_2x2)) / fW;
    y0 = (mB + (2-row)*(pH+gapY_2x2)) / fH;

    T_i = Ti_all{ip};  UR_i = URi_all{ip};
    Lth_i = Lthi(ip);  Ec_i = Eci(ip);

    ax = axes(fig,'Units','normalized','Position',[x0 y0 pW/fW pH/fH]);
    ax.PositionConstraint = 'innerposition';
    hold(ax,'on');

    imagesc(ax, E_vec, Lc_vec*1e9, T_i);
    axis(ax,'xy');  colormap(ax, turbo);  clim(ax,[0 1]);
    xlim(ax,[Emin Emax]);  ylim(ax,[LcMin*1e9 Lc_zm_common]);
    ax.FontSize = FS - 3;  box(ax,'on');   % tick labels (panel-only, smaller)

    if col == 1
        ylabel(ax,'\itL\rm_{b2} (nm)','FontSize',FS,'FontName',FN);
    end
    if row == 2
        xlabel(ax,'\itE\rm (eV)','FontSize',FS,'FontName',FN);
    end

    plot_branches_2D(ax, E_vec, UR_i, Lc_zm_common, LW);

    if isfinite(Lth_i) && isfinite(Ec_i)
        ax = insert_special_ticks(ax, Ec_i, Lth_i*1e9, ...
            Emin, Emax, LcMin*1e9, Lc_zm_common, ...
            0.06, 0.10, 0.1:0.2:Emax, 0:0.3:LcMax*1e9);
    end

    % Per-panel annotation: multi-line block anchored top-left, descending.
    % Replaces the previous separate (a)-tag + center-param + center-Lth
    % which collided when rendered. Reads as:
    %   (a)
    %   Lb  = 0.20 nm
    %   Lw  = 0.30 nm
    %   Lth = 0.41 nm
    if isfinite(Lth_i)
        annot = sprintf(['%s\n' ...
                         '\\itL\\rm_b  = %.2f nm\n' ...
                         '\\itL\\rm_w  = %.2f nm\n' ...
                         '\\itL\\rm_{th} = %.2f nm'], ...
            panelTags{ip}, ...
            sample_pts_nm(ip,1), sample_pts_nm(ip,2), Lth_i*1e9);
    else
        annot = sprintf(['%s\n' ...
                         '\\itL\\rm_b  = %.2f nm\n' ...
                         '\\itL\\rm_w  = %.2f nm'], ...
            panelTags{ip}, sample_pts_nm(ip,1), sample_pts_nm(ip,2));
    end
    text(ax, 0.04, 0.96, annot, 'Units','normalized', ...
        'FontSize',FS-1,'FontName',FN,'FontWeight','normal','Color','w', ...
        'HorizontalAlignment','left','VerticalAlignment','top');
end

% Shared T colorbar — to the right of the 2x2 grid (now on the right side)
ax_2x2 = findobj(fig,'Type','axes');
cb_T = colorbar(ax_2x2(1));
cb_T.Label.String      = 'Transmission, {\itT}';
cb_T.Label.Interpreter = 'tex';
cb_T.Label.FontSize    = FS;
cb_T.Label.FontName    = FN;
cb_T.Ticks             = 0:0.2:1;
cb_T.Units             = 'normalized';
cb_T.Position          = [(x0_2x2 + W_2x2 + cb_gap_T)/fW, mB/fH, ...
                          cb_thick, H_2x2/fH];

% --- RIGHT: 3D surface Lth(Lb, Lw) ------------------
% Denser local E grid for the picker — the global numE_3d=2000 leaves
% Ec quantized at ~0.35 meV which produces visible stair-stepping in
% Lth(Lb,Lw). Bump to 3000 inside this option only (no impact elsewhere).
numE_surf = 3000;
E_vec_surf = linspace(E_vec_3d(1), E_vec_3d(end), numE_surf);

fprintf('Computing Lth(Lb,Lw) surface (%d x %d grid, numE=%d)...\n', ...
    numSurf, numSurf, numE_surf);  tic;
Lth_mat = nan(numSurf, numSurf);   % indexed (iLb, iLw)
for iLb = 1:numSurf
    for iLw = 1:numSurf
        [~, Lth_ij, ~] = compute_branches_only( ...
            Lb_surf_vec(iLb), Lw_surf_vec(iLw), Lc_vec(end), E_vec_surf, ...
            Vb, Vw, meff, hbar, m0, eC);
        Lth_mat(iLb, iLw) = Lth_ij;
    end
end
toc;

% 3x3 NaN-safe averaging filter to suppress any residual stepping from the
% picker grid quantization. Each cell is replaced by the mean of its
% 3x3 neighbourhood, ignoring NaNs at the boundary.
Lth_mat_smooth = nan(size(Lth_mat));
for iLb = 1:numSurf
    for iLw = 1:numSurf
        i_lo = max(iLb-1, 1);  i_hi = min(iLb+1, numSurf);
        j_lo = max(iLw-1, 1);  j_hi = min(iLw+1, numSurf);
        nb = Lth_mat(i_lo:i_hi, j_lo:j_hi);
        Lth_mat_smooth(iLb, iLw) = mean(nb(:), 'omitnan');
    end
end
Lth_mat = Lth_mat_smooth;

sX = mL;
sY = mB + (max(H_2x2, sH) - sH) / 2;
ax_s = axes(fig,'Units','normalized', ...
    'Position',[sX/fW sY/fH sW/fW sH/fH]);
hold(ax_s,'on');

% Note transpose: surf(X, Y, Z) expects Z to be size(numel(Y), numel(X)).
% Lth_mat is indexed (iLb, iLw), so Z = Lth_mat.' for surf(Lb, Lw, Z).
Lb_axis_nm = Lb_surf_vec * 1e9;
Lw_axis_nm = Lw_surf_vec * 1e9;
surf(ax_s, Lb_axis_nm, Lw_axis_nm, Lth_mat.' * 1e9, 'EdgeColor','none');
shading(ax_s, 'interp');
colormap(ax_s, turbo);
view(ax_s, -45, 30);   % mirror of the canonical plot3 view (opts 5/6/8)
grid(ax_s,'on');  box(ax_s,'on');
set(ax_s,'XDir','normal','YDir','normal','ZDir','normal');
ax_s.FontSize = FS - 4;       % tick labels (smaller for the 3D surf)

xlabel(ax_s, '\itL\rm_b (nm)',     'FontSize',FS,'FontName',FN);
ylabel(ax_s, '\itL\rm_w (nm)',     'FontSize',FS,'FontName',FN);
zlabel(ax_s, '\itL\rm_{th} (nm)',  'FontSize',FS,'FontName',FN);

axis(ax_s, 'tight');

% (Lth colorbar removed — z-axis ticks already report Lth values directly,
%  and the panel-tag labels next to markers identify which point is which.)

% childorder so markers added after surf render ON TOP of the mesh
% (default 'depth' can occlude markers at the surface's edge corners).
ax_s.SortMethod = 'childorder';

% Black-edged white scatter markers at the 4 sample points, with (a)-(d)
% text labels next to each so they pair to the 2x2 panels.
% z-lift = 5% of the surface z-range — generous enough that markers always
% sit clear of the mesh at any view angle.
Lth_min_nm = min(Lthi*1e9, [], 'omitnan');
Lth_max_nm = max(Lthi*1e9, [], 'omitnan');
z_lift = 0.05 * (Lth_max_nm - Lth_min_nm);
if ~isfinite(z_lift) || z_lift <= 0;  z_lift = 0.05;  end

xs = sample_pts_nm(:,1);
ys = sample_pts_nm(:,2);
zs = Lthi(:) * 1e9 + z_lift;
valid = isfinite(zs);
if any(valid)
    scatter3(ax_s, xs(valid), ys(valid), zs(valid), 70, 'w', 'filled', ...
        'MarkerEdgeColor','k', 'LineWidth', 1.0);
end

% Panel-tag labels next to each marker. White on the colorful surface so
% they're legible across the full Lth color range (red top, blue bottom).
for ip = 1:4
    if ~valid(ip);  continue;  end
    text(ax_s, xs(ip) + 0.015, ys(ip), zs(ip) + z_lift*0.4, panelTags{ip}, ...
        'FontSize',FS,'FontName',FN,'FontWeight','normal','Color','w', ...
        'HorizontalAlignment','left','VerticalAlignment','bottom');
end

% --- Caption ---
panel_strs = arrayfun(@(k) sprintf( ...
    '(%s)~$\\Lb = %.2f$\\,nm, $\\Lw = %.2f$\\,nm, $\\Lth = %.2f$\\,nm', ...
    'a'+k-1, sample_pts_nm(k,1), sample_pts_nm(k,2), Lthi(k)*1e9), ...
    1:4, 'UniformOutput', false);
panel_list = strjoin(panel_strs, '; ');

cap = sprintf(['Transmission maps $T(E,\\,\\Lb[2])$ at four sample ' ...
    '$(\\Lb,\\,\\Lw)$ points ' ...
    '($\\Vz = %.2f$\\,eV, $m^* = 1.0\\,m_0$): %s. ' ...
    'Right panel: coalescence threshold $\\Lth$ as a 3D surface over the ' ...
    '$(\\Lb,\\,\\Lw)$ plane, sampled on a $%d\\times%d$ grid spanning ' ...
    '$\\Lb\\in[%.2f,\\,%.2f]$\\,nm and $\\Lw\\in[%.2f,\\,%.2f]$\\,nm; ' ...
    'black-edged white markers indicate the four panel points. ' ...
    'Figure generated by MATLAB script \\texttt{Tsurf\\_Lth\\_opt.m}, option~9.'], ...
    Vb, panel_list, numSurf, numSurf, ...
    Lb_min_nm, Lb_max_nm, Lw_min_nm, Lw_max_nm);
end


% ---------------------------------------------------------------------
%   SHARED 2D PANEL  — draw_2D_panel
%   Full annotations: ridge, dot, dashed traces, Ec/Lth labels, arrow, legend
% ---------------------------------------------------------------------
function draw_2D_panel(ax, fig, E_vec, Lc_vec, T, UR, Lth, Ec, ...
                        Emin, Emax, LcMin, Lc_zoom_max, LcMax, ...
                        FS, LW, FN, tag, lth_mode)
% lth_mode (optional): 'full' (default) draws the horizontal+vertical Lth
% dashed traces and the Lth textarrow inside this helper. 'minimal' skips
% them so the caller can draw a customised version (e.g. option 3 which
% flips YAxisLocation and wants the dashed going to the right edge).
if nargin < 18 || isempty(lth_mode);  lth_mode = 'full';  end

hold(ax,'on');
imagesc(ax, E_vec, Lc_vec*1e9, T);
axis(ax,'xy');  colormap(ax, turbo);  clim(ax,[0 1]);
xlim(ax,[Emin Emax]);  ylim(ax,[LcMin*1e9 Lc_zoom_max]);
ax.FontSize = FS;  box(ax,'on');

xlabel(ax,'Energy, \itE\rm (eV)',                         'FontSize',FS,'FontName',FN);
ylabel(ax,'Central barrier thickness, \itL\rm_{b2} (nm)','FontSize',FS,'FontName',FN);

% Unity ridge — UR is a [numE x nBranch] matrix of rank-ordered branches.
% Plot each branch as its own dotted curve. The first non-empty branch
% line is captured into hRidge so the legend can attach a single label.
hRidge = [];
if ~isempty(UR) && size(UR, 2) >= 1
    UR_nm = UR * 1e9;
    nBranch = size(UR_nm, 2);
    for k = 1:nBranch
        yk = UR_nm(:, k);
        yk(yk > Lc_zoom_max | yk <= 0) = NaN;
        if all(isnan(yk));  continue;  end
        h = plot(ax, E_vec, yk, 'w:', 'LineWidth', LW);
        if isempty(hRidge);  hRidge = h;  end
    end

    % E1, E2 labels — anchor to the lowest-Ec branch (rank-1 column)
    b1 = UR_nm(:, 1);
    b1_in_window = isfinite(b1) & b1 > 0 & b1 <= Lc_zoom_max;
    if any(b1_in_window)
        idxAll = find(b1_in_window);
        e1i = idxAll(1);
        e2i = idxAll(min(round(0.95*numel(idxAll)), numel(idxAll)));
        y_lbl = b1(e1i) + 0.04;
        text(ax, E_vec(e1i)+0.012, y_lbl, '\itE\rm_1', ...
            'FontSize',FS,'FontName',FN,'Color','w', ...
            'HorizontalAlignment','left','VerticalAlignment','bottom');
        text(ax, E_vec(e2i)+0.012, y_lbl, '\itE\rm_2', ...
            'FontSize',FS,'FontName',FN,'Color','w', ...
            'HorizontalAlignment','left','VerticalAlignment','bottom');
    end
end

% Lth dot
hDot = plot(ax, Ec, Lth*1e9, 'w.','MarkerSize',20);

% Dashed drop-traces — vertical (down to x-axis) and horizontal (left to y-axis)
if strcmp(lth_mode, 'full')
    plot(ax, [Emin Ec], [Lth*1e9 Lth*1e9], 'w--','LineWidth',LW-0.5,'HandleVisibility','off');
    plot(ax, [Ec  Ec],  [LcMin*1e9 Lth*1e9],'w--','LineWidth',LW-0.5,'HandleVisibility','off');
else
    % Minimal: still draw the vertical drop so Ec is anchored to the x-axis;
    % skip the horizontal so the caller can draw a YAxisLocation-aware one.
    plot(ax, [Ec  Ec],  [LcMin*1e9 Lth*1e9],'w--','LineWidth',LW-0.5,'HandleVisibility','off');
end

% Tick insertion
ax = insert_special_ticks(ax, Ec, Lth*1e9, Emin, Emax, LcMin*1e9, Lc_zoom_max, ...
    0.06, 0.10, 0.1:0.1:Emax, 0:0.2:LcMax*1e9);

% Ec label (right of vertical trace)
yl_lim = ylim(ax);  xl_lim = xlim(ax);
text(ax, Ec + 0.018*(xl_lim(2)-xl_lim(1)), yl_lim(1)+0.06*(yl_lim(2)-yl_lim(1)), ...
    '\itE\rm_c','FontSize',FS,'FontName',FN,'Color','w', ...
    'HorizontalAlignment','left','VerticalAlignment','bottom');

% % Lth label
% text(ax, xl_lim(1)+0.03*(xl_lim(2)-xl_lim(1)), Lth*1e9, ...
%     '\itL\rm_{th}','FontSize',FS,'FontName',FN,'Color','w', ...
%     'HorizontalAlignment','left','VerticalAlignment','bottom');

% Legend
if ~isempty(hRidge)
    lg = legend(ax, [hRidge, hDot], ...
        {'Unity transmission ridge', 'Threshold central barrier thickness, $L_{\mathrm{th}}$'}, ...
        'Location','northwest','Box','off','TextColor','w', ...
        'FontSize',FS,'FontName',FN,'Interpreter','latex');
    lg.Color = 'none';
end

% Lth textarrow — tail upper-right of the dot, head pointing down-left at it.
if strcmp(lth_mode, 'full') && isfinite(Ec) && isfinite(Lth)
    ax_pos = ax.Position;
    xl_d = xlim(ax);  yl_d = ylim(ax);
    tip_n = data2norm(Ec, Lth*1e9, xl_d, yl_d, ax_pos);
    standoff = 0.018;
    tail_n   = tip_n + [0.04, 0.05];
    dir_u    = (tip_n - tail_n) / norm(tip_n - tail_n);
    tip_pull = tip_n - standoff * dir_u;
    if all(isfinite([tail_n tip_pull]))
        annotation(fig,'textarrow', ...
            [tail_n(1), tip_pull(1)], [tail_n(2), tip_pull(2)], ...
            'String', '\itL\rm_{th}', ...
            'FontSize',FS,'FontName',FN, ...
            'HorizontalAlignment','left','VerticalAlignment','bottom', ...
            'Color','w','TextColor','w', ...
            'HeadStyle','vback2','HeadLength',6,'HeadWidth',5,'LineWidth',LW);
    end
end

% Panel label
if ~isempty(tag)
    text(ax,-0.16,1.03,tag,'Units','normalized', ...
        'FontSize',FS,'FontName',FN,'FontWeight','normal','Color','k', ...
        'HorizontalAlignment','center','VerticalAlignment','bottom');
end
end


% ---------------------------------------------------------------------
%   SHARED HELPERS
% ---------------------------------------------------------------------

function ax = insert_special_ticks(ax, Ec, Lth_nm, xmin, xmax, ymin_nm, ymax_nm, ...
                                   x_clear, y_clear, x_base, y_base)
x_base  = x_base(x_base >= xmin & x_base <= xmax);
x_base  = x_base(abs(x_base - Ec) >= x_clear);
x_ticks = unique(sort([x_base, Ec]));
xticks(ax, x_ticks);
xticklabels(ax, arrayfun(@(v) fmtlbl(v,Ec), x_ticks, 'UniformOutput',false));

y_base  = y_base(y_base >= ymin_nm & y_base <= ymax_nm);
y_base  = y_base(abs(y_base - Lth_nm) >= y_clear);
y_ticks = unique(sort([y_base, Lth_nm]));
yticks(ax, y_ticks);
yticklabels(ax, arrayfun(@(v) fmtlbl(v,Lth_nm), y_ticks, 'UniformOutput',false));
end

function s = fmtlbl(v, special)
if abs(v - special) < 1e-9; s = sprintf('%.2f',v); else; s = sprintf('%.1f',v); end
end

function s = ifelse(cond, s_true, s_false)
if cond; s = s_true; else; s = s_false; end
end

function fn = data2norm(xd, yd, xl, yl, ax_pos)
fn = [ax_pos(1) + (xd-xl(1))/(xl(2)-xl(1))*ax_pos(3), ...
      ax_pos(2) + (yd-yl(1))/(yl(2)-yl(1))*ax_pos(4)];
end

function yl = compute_shared_ylim(varargin)
% Common y-limits across multiple data vectors with a small headroom pad.
all_data = [];
for k = 1:numel(varargin)
    v = varargin{k};
    all_data = [all_data; v(:)];
end
all_data = all_data(isfinite(all_data));
if isempty(all_data);  yl = [0 1];  return;  end
ymin = min(all_data);  ymax = max(all_data);
span = max(ymax - ymin, eps);
pad  = 0.05 * span;
yl   = [ymin - pad, ymax + pad];
end

function cap = make_2D_caption(Lb, Lw, Vb, Lth, Ec, opt)
cap = sprintf(['Transmission map $T(E,\\,\\Lb[2])$ for the symmetric ' ...
    'three-barrier RTS ($\\Lb = %.2f$\\,nm, $\\Lw = %.2f$\\,nm, ' ...
    '$\\Vz = %.2f$\\,eV, $m^* = 1.0\\,m_0$). ' ...
    'The white dotted curve traces the unity-transmission ridge ' ...
    '($E_1$, $E_2$ legs); dashed lines mark the coalescence point ' ...
    '$(\\Ec = %.3f$\\,eV, $\\Lth = %.3f$\\,nm$)$. ' ...
    'Figure generated by MATLAB script \\texttt{Tsurf\\_Lth\\_opt.m}, option~%d.'], ...
    Lb*1e9, Lw*1e9, Vb, Ec, Lth*1e9, opt);
end


% ---------------------------------------------------------------------
%   BRANCH PLOTTING HELPERS
% ---------------------------------------------------------------------

function peak_XY = plot_branches_2D(ax, E_vec, UnityBranches, Lc_zm_nm, LW)
% Plot each branch of UnityBranches(numE x nBranch) as a separate white
% dotted curve, then mark cusp peaks with white circles. Two-pass:
%   pass 1 — draw branches; collect every interior local maximum that
%            passes the prominence test (5% of the visible y-range)
%   pass 2 — cluster candidates by E-neighbourhood (within 1% of E-span);
%            keep only the highest-Lc representative in each cluster
%   pass 3 — plot one circle per surviving peak
% The clustering step kills duplicate dots that arise when a single
% physical cusp gets split across adjacent rank columns by the
% rank-reordering at very narrow peaks.
peak_XY = zeros(0, 2);
if isempty(UnityBranches); return; end

[~, nBranch] = size(UnityBranches);
Lc_nm = UnityBranches * 1e9;

prominence_floor = 0.05 * Lc_zm_nm;   % 5% of the visible y-range

% Pass 1: draw branches and collect candidate peaks
candidates = zeros(0, 2);   % each row: [E_peak, Lc_peak_nm]
for k = 1:nBranch
    yk = Lc_nm(:, k);
    yk_plot = yk;
    yk_plot(yk_plot > Lc_zm_nm | yk_plot <= 0) = NaN;
    if all(isnan(yk_plot));  continue;  end
    plot(ax, E_vec, yk_plot, 'w:', 'LineWidth', LW);

    n = numel(yk_plot);
    for i = 2:n-1
        yi = yk_plot(i);
        if ~isfinite(yi);  continue;  end

        % Nearest finite neighbours on each side (skip over NaN gaps)
        il = i - 1;
        while il >= 1 && ~isfinite(yk_plot(il));  il = il - 1;  end
        ir = i + 1;
        while ir <= n && ~isfinite(yk_plot(ir));  ir = ir + 1;  end
        if il < 1 || ir > n;  continue;  end   % at edge of finite run

        if yi <= yk_plot(il) || yi <= yk_plot(ir);  continue;  end

        % Locate the bounds of the finite run that contains i
        run_start = i;
        while run_start > 1 && isfinite(yk_plot(run_start-1))
            run_start = run_start - 1;
        end
        run_end = i;
        while run_end < n && isfinite(yk_plot(run_end+1))
            run_end = run_end + 1;
        end

        left_min  = min(yk_plot(run_start:i-1), [], 'omitnan');
        right_min = min(yk_plot(i+1:run_end),   [], 'omitnan');
        if ~isfinite(left_min);  left_min  = -Inf;  end
        if ~isfinite(right_min); right_min = -Inf;  end
        if (yi - max(left_min, right_min)) < prominence_floor;  continue;  end

        candidates(end+1, :) = [E_vec(i), yi];
    end
end

% Pass 2: cluster by E-neighbourhood (1% of E-span); keep highest Lc
if isempty(candidates)
    return;
end
E_span = E_vec(end) - E_vec(1);
E_tol  = 0.01 * E_span;

% Sort candidates by Lc descending so the first one we accept in each
% cluster is automatically the tallest.
[~, ord] = sort(candidates(:, 2), 'descend');
candidates = candidates(ord, :);

kept = false(size(candidates, 1), 1);
for c = 1:size(candidates, 1)
    Ec_c = candidates(c, 1);
    % Reject if a previously-kept candidate sits within E_tol
    too_close = false;
    for kk = find(kept).'
        if abs(candidates(kk, 1) - Ec_c) < E_tol
            too_close = true;  break;
        end
    end
    if ~too_close;  kept(c) = true;  end
end
peak_XY = candidates(kept, :);

% Pass 3: plot the surviving peaks
for r = 1:size(peak_XY, 1)
    plot(ax, peak_XY(r, 1), peak_XY(r, 2), 'o', ...
        'MarkerEdgeColor','w','MarkerFaceColor','w', ...
        'MarkerSize',6,'LineWidth',LW-0.5);
end
end


function plot_branches_3D(ax3, E_vec, UnityBranches, param_val, Lc_cap_nm, color, LW, name)
% plot3 sibling: one curve per branch, dot only at clear interior peaks.
% Three-pass to dedupe split branches:
%   1. draw all branch lines, collect candidate peaks per branch (with the
%      same prominence test as the 2D version),
%   2. cluster candidates by E-neighbourhood (1% of E-span) and keep the
%      tallest in each cluster — this kills duplicate dots that arise
%      from rank-reorder splits at very narrow cusps,
%   3. plot one dot per surviving peak.
% If `name` is supplied, the first plotted branch line gets that
% DisplayName so it appears in a legend; subsequent branches and dots
% are hidden from the legend.
if nargin < 8;  name = '';  end
if isempty(UnityBranches); return; end
[numE, nBranch] = size(UnityBranches);
Lc_nm = UnityBranches * 1e9;

prominence_floor = 0.05 * Lc_cap_nm;
named_done = isempty(name);
candidates = zeros(0, 2);   % each row: [E_peak, Lc_peak_nm]

% --- Pass 1: draw branch lines and collect candidates
for k = 1:nBranch
    yk = Lc_nm(:, k);
    yk_plot = yk;
    yk_plot(yk_plot > Lc_cap_nm | yk_plot <= 0) = NaN;
    if all(isnan(yk_plot));  continue;  end
    y_axis = param_val * ones(numE, 1);
    if ~named_done
        plot3(ax3, E_vec, y_axis, yk_plot, 'Color', color, ...
            'LineWidth', LW+0.2, 'DisplayName', name);
        named_done = true;
    else
        plot3(ax3, E_vec, y_axis, yk_plot, 'Color', color, ...
            'LineWidth', LW+0.2, 'HandleVisibility', 'off');
    end

    % Walk the branch and flag every interior local maximum.
    n = numel(yk_plot);
    for i = 2:n-1
        yi = yk_plot(i);
        if ~isfinite(yi);  continue;  end
        il = i - 1;
        while il >= 1 && ~isfinite(yk_plot(il));  il = il - 1;  end
        ir = i + 1;
        while ir <= n && ~isfinite(yk_plot(ir));  ir = ir + 1;  end
        if il < 1 || ir > n;  continue;  end
        if yi <= yk_plot(il) || yi <= yk_plot(ir);  continue;  end

        run_start = i;
        while run_start > 1 && isfinite(yk_plot(run_start-1))
            run_start = run_start - 1;
        end
        run_end = i;
        while run_end < n && isfinite(yk_plot(run_end+1))
            run_end = run_end + 1;
        end
        left_min  = min(yk_plot(run_start:i-1), [], 'omitnan');
        right_min = min(yk_plot(i+1:run_end),   [], 'omitnan');
        if ~isfinite(left_min);  left_min  = -Inf;  end
        if ~isfinite(right_min); right_min = -Inf;  end
        if (yi - max(left_min, right_min)) < prominence_floor;  continue;  end

        candidates(end+1, :) = [E_vec(i), yi];
    end
end

if isempty(candidates);  return;  end

% --- Pass 2: cluster by E-neighbourhood (1% of E-span); keep highest Lc
E_span = E_vec(end) - E_vec(1);
E_tol  = 0.01 * E_span;
[~, ord] = sort(candidates(:, 2), 'descend');
candidates = candidates(ord, :);
kept = false(size(candidates, 1), 1);
for c = 1:size(candidates, 1)
    Ec_c = candidates(c, 1);
    too_close = false;
    for kk = find(kept).'
        if abs(candidates(kk, 1) - Ec_c) < E_tol
            too_close = true;  break;
        end
    end
    if ~too_close;  kept(c) = true;  end
end
peaks = candidates(kept, :);

% --- Pass 3: plot one dot per surviving peak
for r = 1:size(peaks, 1)
    plot3(ax3, peaks(r, 1), param_val, peaks(r, 2), 'o', ...
        'Color', color, 'MarkerFaceColor', color, ...
        'MarkerSize', 4, 'HandleVisibility', 'off');
end
end


% ---------------------------------------------------------------------
%   PHYSICS
% ---------------------------------------------------------------------

function [T, UnityBranches, Lth, E_at_Lth] = compute_T_map(Lb, Lw, Lc_vec, E_vec, ...
                                                            Vb, Vw, meff, hbar, m0, eC)
% Returns:
%   T             [numLc x numE]    Transmission map.
%   UnityBranches [numE  x nBranch] Per-branch Lc(E) curves (NaN where the
%                                   branch does not yield a real positive
%                                   root at that energy). Rank-ordered:
%                                   column k is the k-th smallest real
%                                   positive root at that energy.
%   Lth, E_at_Lth                   Coalescence threshold and its energy
%                                   from pick_lowest_Ec_apex.
[k2, alpha, beta, pref] = compute_phys_arrays(E_vec, Lw, Lb, Vb, Vw, meff, hbar, m0, eC);

% Transmission map: P11 = pref .* (alpha .* cos(k2*Lc) + beta .* sin(k2*Lc))
% Vectorize over Lc and E together: c is [numLc x numE]
c       = Lc_vec(:) * k2(:).';                      % numLc x numE
P11     = pref(:).' .* (alpha(:).' .* cos(c) + beta(:).' .* sin(c));
T       = 1 ./ abs(P11).^2;

% Per-branch Lc roots at each energy (vectorized)
UnityBranches = unity_ridge_branches_vec(k2, alpha, beta, Lc_vec(end));

% Pick coalescence apex
[Lth, E_at_Lth] = pick_lowest_Ec_apex(UnityBranches, E_vec);
end


function [UnityBranches, Lth, E_at_Lth] = compute_branches_only(Lb, Lw, Lc_max_hint, E_vec, ...
                                                                  Vb, Vw, meff, hbar, m0, eC)
% Fast path for plot3 / slope sweeps that need only the unity-ridge
% branches and the Lth/Ec apex — skips the full transmission map.
[k2, alpha, beta, ~] = compute_phys_arrays(E_vec, Lw, Lb, Vb, Vw, meff, hbar, m0, eC);
UnityBranches = unity_ridge_branches_vec(k2, alpha, beta, Lc_max_hint);
[Lth, E_at_Lth] = pick_lowest_Ec_apex(UnityBranches, E_vec);
end


function [k2, alpha, beta, pref] = compute_phys_arrays(E_vec, Lw, Lb, Vb, Vw, meff, hbar, m0, eC)
% Vectorized physics core: compute k2(E), alpha(E), beta(E), pref(E) as
% row vectors over the entire energy grid. Sub-barrier (E < Vb) gives
% imaginary k2 = i*kappa; the formulas remain analytic in complex k2.
m = meff * m0;
E = E_vec(:).';                       % row vector
k1 = sqrt(2*m*eC*(E - Vw)) / hbar;

k2 = zeros(size(E));
sub = E < Vb;
k2(sub)  = 1i*sqrt(2*m*eC*(Vb - E(sub))) / hbar;
k2(~sub) =     sqrt(2*m*eC*(E(~sub) - Vb)) / hbar;

a = k1.*Lw;  b = k2.*Lb;
d = k1.*k2;  f = k1.^2 + k2.^2;  g = k1.^2 - k2.^2;

pref  = -1i ./ (2*d.^3);

alpha = 0.5*d .* ( -g.^2.*sin(2*a) + cos(2*b).*(-4i*d.^2.*sin(a).^2 + f.^2.*sin(2*a)) ...
                   + 2*exp(-2i*a).*d.*f.*sin(2*b) ) ...
        + 2i*d.^3 .* cos(a).^2 .* cos(2*b);

beta  = 0.125 * ( 2*f.*cos(2*b).*(-g.^2 + f.^2.*cos(2*a) - 4i*d.^2.*sin(2*a)) ...
                  + 4*sin(a).*( g.^2.*f.*sin(a) ...
                  - 2*d.*( f.^2.*cos(a) - 1i*(f.^2 - 2*d.^2).*sin(a) ).*sin(2*b) ) ) ...
        - 2i*d.^3 .* cos(a).^2 .* sin(2*b);
end


function UnityBranches = unity_ridge_branches_vec(k2, alpha, beta, Lc_hint)
% Vectorized branch computation, replacing the per-energy scalar helper.
% Returns a [numE x nBranch] rank-ordered matrix.
%
% Math: at each energy, Lc_n = (atan(beta/alpha) + n*pi) / k2.  The complex
% atan can give a complex phi_C that, divided by complex k2, yields real Lc
% on the physical sub-barrier branches. We enumerate n over a wide range,
% mask to real positive, then rank-order each row to align continuous
% physical ridges into single columns.
numE = numel(k2);

% n-range wide enough to cover Lc out to a few times the visible window
k2_max  = max(abs(k2), [], 'omitnan');
Lc_hint_use = max(Lc_hint, 10e-9);
nMax    = ceil(k2_max * Lc_hint_use / pi) + 10;
n_range = -nMax:nMax;
nBranch = numel(n_range);

% Guard: alpha = 0 makes beta/alpha = Inf; keep but mask later
phiC = atan(beta(:) ./ alpha(:));            % numE x 1, complex
% Lc(E, n) = (phiC + n*pi) / k2
LcAll = (phiC + n_range * pi) ./ k2(:);      % numE x nBranch, complex

real_mask = abs(imag(LcAll)) < 1e-9;
Lc_real   = real(LcAll);
keep_mask = real_mask & isfinite(Lc_real) & Lc_real > 0;

% Apply mask
Lc_n = nan(numE, nBranch);
Lc_n(keep_mask) = Lc_real(keep_mask);

% Rank-order each row ascending; pad with NaN
UB_rank = nan(numE, nBranch);
for idxE = 1:numE
    row = Lc_n(idxE, :);
    row = row(isfinite(row));
    if ~isempty(row)
        row = sort(row, 'ascend');
        UB_rank(idxE, 1:numel(row)) = row;
    end
end

% Drop trailing all-NaN columns
last_used = find(any(isfinite(UB_rank), 1), 1, 'last');
if isempty(last_used)
    UnityBranches = nan(numE, 0);
else
    UnityBranches = UB_rank(:, 1:last_used);
end
end


function [Lth, Ec] = pick_lowest_Ec_apex(UnityBranches, E_vec)
% Find each branch's apex (interior local max with non-trivial prominence)
% and return the apex of the lowest-Ec pair.
%
% Tie-breaking: when two branches share roughly the same apex energy
% (the upper and lower branches of a near-coalescence pair both peak at
% Ec), pick the HIGHER Lc value — that is the upper branch, which is
% the geometric Lth threshold of interest.
Lth = NaN;  Ec = NaN;
[~, nB] = size(UnityBranches);
if nB == 0;  return;  end

y_max_data = max(UnityBranches(:), [], 'omitnan');
if ~isfinite(y_max_data) || y_max_data <= 0;  return;  end
prominence_floor = 0.05 * y_max_data;

% Collect all valid apex candidates (Ek, yp) across branches
apex_E   = [];
apex_Lth = [];

for k = 1:nB
    yk = UnityBranches(:, k);
    yk(yk <= 0) = NaN;
    [yp, idx] = max(yk, [], 'omitnan');
    if ~isfinite(yp);  continue;  end

    finite_idx = find(isfinite(yk));
    if isempty(finite_idx);  continue;  end
    if idx == finite_idx(1) || idx == finite_idx(end);  continue;  end

    left_min  = min(yk(finite_idx(1):idx-1), [], 'omitnan');
    right_min = min(yk(idx+1:finite_idx(end)), [], 'omitnan');
    if ~isfinite(left_min);  left_min  = -Inf;  end
    if ~isfinite(right_min); right_min = -Inf;  end
    if (yp - max(left_min, right_min)) < prominence_floor;  continue;  end

    % Parabolic-interpolation refinement: fit a parabola through the three
    % grid points (idx-1, idx, idx+1) and locate its analytic peak. Gives
    % sub-grid-pixel accuracy on narrow cusps where the true apex lies
    % between samples — without this, sharp peaks at large Lb get
    % systematically undershot, producing the spurious Lth slope flattening.
    Ek_ref  = E_vec(idx);
    yp_ref  = yp;
    if idx > 1 && idx < numel(yk) && isfinite(yk(idx-1)) && isfinite(yk(idx+1))
        y0 = yk(idx-1);  y1 = yk(idx);  y2 = yk(idx+1);
        denom = y0 - 2*y1 + y2;
        if abs(denom) > eps
            % Fractional offset of the parabolic peak from idx (in units of
            % grid spacing). Range typically [-0.5, +0.5].
            delta = 0.5 * (y0 - y2) / denom;
            if isfinite(delta) && abs(delta) <= 1.0
                dE = (E_vec(idx+1) - E_vec(idx-1)) / 2;
                Ek_ref = E_vec(idx) + delta * dE;
                yp_ref = y1 - 0.25 * (y0 - y2) * delta;
            end
        end
    end

    apex_E(end+1)   = Ek_ref;
    apex_Lth(end+1) = yp_ref;
end

if isempty(apex_E);  return;  end

% Within an Ec-tolerance band of the lowest apex energy, pick the highest Lc.
% Ec_tol = small fraction of the energy range so co-coalescing branches
% (upper and lower of the same doublet, peaking at the same Ec) are grouped.
E_span = E_vec(end) - E_vec(1);
Ec_tol = 0.02 * E_span;
[E_min, ~] = min(apex_E);
near_lowest = apex_E <= E_min + Ec_tol;
[Lth, idx] = max(apex_Lth(near_lowest), [], 'omitnan');
nl = find(near_lowest);
Ec  = apex_E(nl(idx));
end