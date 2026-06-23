% tmm_schematic.m
% Tina Habibi | University of Southern California | 2026
%
% Schematic diagram of the transfer matrix method (TMM) for a single
% rectangular barrier. Shows the three-region potential profile, plane-
% wave basis functions in each region, boundary conditions at the two
% interfaces, and the incident electron energy. Pure schematic; no
% physics computed.
%
% Output: Figures/ (.pdf and .png) and caption .txt

clear; close all; clc;

% --- Style defaults (fallback if style_defaults.m is not on path) -------
try
    S = style_defaults();
catch
    S.fontName  = 'Times New Roman';
    S.fontSize  = 16;  S.fontSize2 = 14;  S.fontSize3 = 12;
    S.lineWidth = 1.6; S.axisLineW = 1.0;
    S.interpreter = 'tex';
    S.blue    = [0.0  0.6  0.9 ]; S.dblue  = [0.0  0.42 0.82];
    S.llgrey  = [0.92 0.92 0.95]; S.lgrey  = [0.72 0.72 0.8 ];
    S.grey    = [0.5  0.5  0.6 ]; S.dgrey  = [0.28 0.28 0.35];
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

FS = S.fontSize;
LW = S.lineWidth;

% --- Output directories --------------------------------------------------
out_fig = fullfile(pwd, 'Figures');
if ~exist(out_fig, 'dir'); mkdir(out_fig); end

doExport = 1;

% --- GEOMETRY  — equal region widths ---------
Lb     = 1.0;
lead_L = 1.6;
lead_R = 1.6;
V0     = 1.0;

x0 = 0;
x1 = x0 + lead_L;
x2 = x1 + Lb;
x3 = x2 + lead_R;

% --- AXIS LIMITS -----------------------------
yBot = -0.40;
yTop =  2.6;
xL   =  x0 - 0.05;
xR   =  x3 + 0.05;

% --- FIGURE LAYOUT ---------------------------
panel_W_in = 6.2;
panel_H_in = 4.4;
margin_L   = 0.85;
margin_R   = 0.55;
margin_B   = 0.70;
margin_T   = 0.45;

fig_W = panel_W_in + margin_L + margin_R;
fig_H = panel_H_in + margin_B + margin_T;
pw  = panel_W_in / fig_W;
ph  = panel_H_in / fig_H;
x0f = margin_L / fig_W;
y0f = margin_B / fig_H;

fig = figure('Color','w','Units','inches','Position',[1 1 fig_W fig_H]);
ax  = axes(fig,'Units','normalized','Position',[x0f y0f pw ph]);
hold(ax,'on'); box(ax,'on');

% --- DATA -> FIGURE COORDINATE HELPERS -------
toFigX = @(xd) (xd - xL)/(xR - xL) * pw + x0f;
toFigY = @(yd) (yd - yBot)/(yTop - yBot) * ph + y0f;

% --- POTENTIAL PROFILE -----------------------
fill(ax, [x1 x2 x2 x1], [0 0 V0 V0], llgrey, ...
    'EdgeColor', dgrey, 'LineWidth', LW);
plot(ax, [x0, x1], [0 0], '-k', 'LineWidth', LW);
plot(ax, [x2, x3], [0 0], '-k', 'LineWidth', LW);

% --- REGION SEPARATOR DASHES  — full panel height, blue -
plot(ax, [x1 x1], [0 yTop], '--', 'Color', sblue, 'LineWidth', 1.3);
plot(ax, [x2 x2], [0 yTop], '--', 'Color', sblue, 'LineWidth', 1.3);

% --- V0 BRACE  (right of barrier) ------------
xV0  = x2 + 0.15;
tkV0 = 0.07;
plot(ax, [xV0 xV0],       [0 V0],   '-k', 'LineWidth', 0.9, 'Color', S.grey);
plot(ax, [xV0-tkV0 xV0], [0   0],   '-k', 'LineWidth', 0.9, 'Color', S.grey);
plot(ax, [xV0-tkV0 xV0], [V0 V0],   '-k', 'LineWidth', 0.9, 'Color', S.grey);
text(ax, xV0 + 0.09, V0/2, '\itV\rm_b', ...
    'Color', S.grey, ...
    'Interpreter','tex','FontSize',FS, ...
    'HorizontalAlignment','left','VerticalAlignment','middle');

% --- Lb MARKER  — brace above barrier top ----
yLbLine = -0.15;
tkLb    = 0.05;
plot(ax, [x1 x2],   [yLbLine yLbLine],      '-k', 'LineWidth', 0.9, 'Color', S.grey);
plot(ax, [x1 x1],   [yLbLine yLbLine+tkLb], '-k', 'LineWidth', 0.9, 'Color', S.grey);
plot(ax, [x2 x2],   [yLbLine yLbLine+tkLb], '-k', 'LineWidth', 0.9, 'Color', S.grey);
text(ax, (x1+x2)/2, yLbLine - 0.04, '\itL\rm_{b}', ...
    'Color', S.grey, ...
    'Interpreter','tex','FontSize',FS, ...
    'HorizontalAlignment','center','VerticalAlignment','top');

% --- b1 LABEL INSIDE BARRIER -----------------
text(ax, (x1+x2)/2, V0*0.50, 'b_1', ...
    'Interpreter','tex','FontSize',FS, ...
    'HorizontalAlignment','center','VerticalAlignment','middle', ...
    'Color',[0.30 0.30 0.30]);

% --- INCIDENT ARROW --------------------------
Earr   = 0.40;
arr_x1 = x0 + 0.25;
arr_x2 = x1 - 0.30;
annotation(fig,'arrow', ...
    [toFigX(arr_x1) toFigX(arr_x2)], ...
    [toFigY(Earr)-0.05   toFigY(Earr)-0.05], ...
    'HeadStyle','vback2','HeadLength',7,'HeadWidth',6, ...
    'Color',S.dgrey,'LineWidth',1.1);
text(ax, x0+0.25, toFigY(Earr)-0.05, '\itE', ...
    'Interpreter','tex','FontSize',FS, ...
    'HorizontalAlignment','left','VerticalAlignment','bottom', ...
    'Color',S.dgrey);

% --- REGION LABELS ---------------------------
yReg = yTop * 0.90;
text(ax, (x0+x1)/2, yReg, 'Region 1', ...
    'Interpreter','tex','FontSize',FS,'FontWeight','normal', ...
    'HorizontalAlignment','center','VerticalAlignment','middle','Color',sblue);
text(ax, (x1+x2)/2, yReg, 'Region 2', ...
    'Interpreter','tex','FontSize',FS,'FontWeight','normal', ...
    'HorizontalAlignment','center','VerticalAlignment','middle','Color',sblue);
text(ax, (x2+x3)/2, yReg, 'Region 3', ...
    'Interpreter','tex','FontSize',FS,'FontWeight','normal', ...
    'HorizontalAlignment','center','VerticalAlignment','middle','Color',sblue);

% --- WAVEFUNCTION LABELS  — moved higher -----
yPsi_a = yTop * 0.75;
yPsi_b = yPsi_a - 0.15;

% Region 1
text(ax, (x0+x1)/2, yPsi_a, ...
    '\psi_1 = \itA \rme^{i\itk\rm_1\itx}', ...
    'Interpreter','tex','FontSize',FS, ...
    'HorizontalAlignment','center','VerticalAlignment','middle');
text(ax, (x0+x1)/2+0.12, yPsi_b, ...
    '+ \itB \rme^{-i\itk\rm_1\itx}', ...
    'Interpreter','tex','FontSize',FS, ...
    'HorizontalAlignment','center','VerticalAlignment','middle');

% Region 2
text(ax, (x1+x2)/2, yPsi_a, ...
    '\psi_2 = \itC \rme^{i\itk\rm_2\itx}', ...
    'Interpreter','tex','FontSize',FS, ...
    'HorizontalAlignment','center','VerticalAlignment','middle');
text(ax, (x1+x2)/2+0.12, yPsi_b, ...
    '+ \itD \rme^{-i\itk\rm_2\itx}', ...
    'Interpreter','tex','FontSize',FS, ...
    'HorizontalAlignment','center','VerticalAlignment','middle');

% Region 3
text(ax, (x2+x3)/2, yPsi_a, ...
    '\psi_3 = \itF \rme^{i\itk\rm_3\itx}', ...
    'Interpreter','tex','FontSize',FS, ...
    'HorizontalAlignment','center','VerticalAlignment','middle');

% BOUNDARY CONDITIONS — lower band, same FS as psi labels
% Leader-line style: short horizontal stub near text,
% then diagonal to the interface, tip marked with small dot.
yBCtxt = V0 + 0.25;   % vertical centre of BC text block
yBCptr = V0 - 0.1;    % y where leader line touches the interface dash
LCcol  = [0.15 0.15 0.15];
LClw   = 0.9;

% ---- LEFT interface (x = x1) ----
% Text sits to the left of x1; leader goes: text right-edge
% short horizontal stub -> diagonal up-right -> tip at x1
xLtip   = x1 - 0.00;   % tip x (just left of the blue dash)
xLcorner= x1 - 0.20;   % where stub meets diagonal
xLstub  = x1 - 0.32;   % left end of stub (under text right edge)

% leader line: stub then diagonal
plot(ax, [xLstub xLcorner], [yBCtxt yBCtxt],  '-', 'Color',LCcol,'LineWidth',LClw);
plot(ax, [xLcorner xLtip],  [yBCtxt yBCptr],  '-', 'Color',LCcol,'LineWidth',LClw);
% small filled circle at tip
plot(ax, xLtip, yBCptr, 'o', 'MarkerSize',4, ...
    'MarkerFaceColor',LCcol,'MarkerEdgeColor',LCcol);

% BC text, right-aligned at stub left end
text(ax, xLstub - 0.05, yBCtxt + 0.1, ...
    '\psi_1(0) = \psi_2(0)', ...
    'Interpreter','tex','FontSize',FS, ...
    'HorizontalAlignment','right','VerticalAlignment','middle','Color','k');
text(ax, xLstub - 0.05, yBCtxt - 0.10, ...
    '\psi_1''(0) = \psi_2''(0)', ...
    'Interpreter','tex','FontSize',FS, ...
    'HorizontalAlignment','right','VerticalAlignment','middle','Color','k');

% ---- RIGHT interface (x = x2) ----
% Mirror: text to the right, leader goes left to x2
xRtip    = x2 + 0.00;
xRcorner = x2 + 0.20;
xRstub   = x2 + 0.32;

plot(ax, [xRstub xRcorner], [yBCtxt yBCtxt],  '-', 'Color',LCcol,'LineWidth',LClw);
plot(ax, [xRcorner xRtip],  [yBCtxt yBCptr],  '-', 'Color',LCcol,'LineWidth',LClw);
plot(ax, xRtip, yBCptr, 'o', 'MarkerSize',4, ...
    'MarkerFaceColor',LCcol,'MarkerEdgeColor',LCcol);

text(ax, xRstub + 0.05, yBCtxt + 0.1, ...
    '\psi_2(\itL\rm_b) = \psi_3(\itL\rm_b)', ...
    'Interpreter','tex','FontSize',FS, ...
    'HorizontalAlignment','left','VerticalAlignment','middle','Color','k');
text(ax, xRstub + 0.05, yBCtxt - 0.10, ...
    '\psi_2''(\itL\rm_b) = \psi_3''(\itL\rm_b)', ...
    'Interpreter','tex','FontSize',FS, ...
    'HorizontalAlignment','left','VerticalAlignment','middle','Color','k');

% --- AXES FORMATTING -------------------------
xlabel(ax, 'Position,  \itx \rm(nm)', 'FontSize', FS);
ylabel(ax, 'Potential energy,  \itV\rm(\itx\rm)  (eV)', 'FontSize', FS);
xlim(ax, [xL, xR]);
ylim(ax, [yBot, yTop]);

% x ticks on the axis at the barrier edges, with standard tick marks
ax.XTick      = [x1, x2];
ax.XTickLabel = {'\itx\rm = 0', '\itx\rm = \itL\rm_b'};
ax.YTick      = [0, V0];
ax.YTickLabel = {'0', '\itV\rm_0'};
ax.FontSize   = FS;
ax.TickLength = [0.012 0];   % standard tick marks on x axis

% ---------------------------------------------------------------------
% EXPORT
% ---------------------------------------------------------------------
if doExport
    fname = 'tmm_schematic';

    cap = sprintf(['Schematic of the transfer matrix method for a single ' ...
        'rectangular barrier of height $V_b$ and thickness $L_b$. ' ...
        'Three regions are separated by dashed blue lines at $x=0$ and $x=L_b$. ' ...
        'Plane-wave basis functions are labelled in each region: ' ...
        '$\\psi_1 = A e^{ik_1 x} + B e^{-ik_1 x}$ (incident and reflected), ' ...
        '$\\psi_2 = C e^{ik_2 x} + D e^{-ik_2 x}$ (inside barrier), ' ...
        '$\\psi_3 = F e^{ik_3 x}$ (transmitted). ' ...
        'Boundary conditions at each interface are indicated with leader lines. ' ...
        'The arrow marks the incident electron at energy $E = %.2g$\\,eV $< V_b$. ' ...
        'Figure generated by MATLAB script \\texttt{tmm\\_schematic.m}.'], Earr);

    try
        export_fig(fig, fname, fig_W, fig_H, out_fig);
    catch
        set(fig, 'PaperUnits','inches', 'PaperSize',[fig_W fig_H], ...
            'PaperPosition',[0 0 fig_W fig_H], 'PaperPositionMode','manual');
        print(fig, fullfile(out_fig, [fname '.pdf']), '-dpdf', '-painters');
        print(fig, fullfile(out_fig, [fname '.png']), '-dpng', '-r300');
    end
    fid = fopen(fullfile(out_fig, [fname '_caption.txt']), 'w');
    fprintf(fid, '%s\n', cap);
    fclose(fid);
    fprintf('Saved: %s\n', fullfile(out_fig, fname));
end