% sym_3b_schematic.m
% Tina Habibi | University of Southern California | 2026
%
% Schematic potential profile V(x) for the symmetric triple-barrier RTS.
% Three rectangular barriers of height V0 are separated by two quantum
% wells of width Lw1 and Lw2. Outer barriers have thickness Lb1 = Lb3;
% central barrier has thickness Lb2. An electron of energy E < V0 is
% incident from the left. No physics computed; pure schematic drawing.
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

% ---------------------------------------------------------------------
% SCHEMATIC DIMENSIONS  (arbitrary units, chosen for visual clarity)
% ---------------------------------------------------------------------
Lb  = 1.0;   % outer barrier thickness  (Lb1 = Lb3)
Lb2  = 1.0;   % central barrier thickness 
Lw  = 1.4;   % well width
V0  = 1.0;   % barrier height (normalised)
E   = 0.38;  % illustrative incident energy  (E < V0)

lead_L = 1.6;   % left lead
lead_R = 1.6;   % right lead
fade_W = 0.9;   % span of fading dashed lines (must be <= lead_L/R)

% Derived x-coordinates of region boundaries
x0  = 0;
x1  = x0 + lead_L;          % left edge  barrier 1
x2  = x1 + Lb;              % right edge barrier 1
x3  = x2 + Lw;              % left edge  barrier 2 (central)
x4  = x3 + Lb2;              % right edge barrier 2
x5  = x4 + Lw;              % left edge  barrier 3
x6  = x5 + Lb;              % right edge barrier 3
x7  = x6 + lead_R;          % right end

% ---------------------------------------------------------------------
% FIGURE LAYOUT  — define panel, then derive fig from equal margins
% ---------------------------------------------------------------------
panel_W_in = 5.8;
panel_H_in = 3.4;

margin_L_in = 0.70;  % left   (room for y-label)
margin_R_in = 0.70;  % right
margin_B_in = 0.70;  % bottom (room for x-label + braces)
margin_T_in = 0.70;  % top

fig_W_in = panel_W_in + margin_L_in + margin_R_in;
fig_H_in = panel_H_in + margin_B_in + margin_T_in;

pw  = panel_W_in / fig_W_in;
ph  = panel_H_in / fig_H_in;
x0f = margin_L_in / fig_W_in;
y0f = margin_B_in / fig_H_in;

fig = figure('Color','w','Units','inches', ...
    'Position',[8 1 fig_W_in fig_H_in]);
ax = axes(fig,'Units','normalized','Position',[x0f y0f pw ph]);
hold(ax,'on');  box(ax,'on');

% --- DRAW POTENTIAL PROFILE ------------------
% Build piecewise V(x) as a polyline: lead | barrier | well | ... | lead
xs = [x0, x1, x1, x2, x2, x3, x3, x4, x4, x5, x5, x6, x6, x7];
ys = [ 0,  0, V0, V0,  0,  0, V0, V0,  0,  0, V0, V0,  0,  0];

% Barrier fill (S.llgrey) with edge (S.grey)
fill(ax, [x1 x2 x2 x1], [0 0 V0 V0], S.llgrey, 'EdgeColor', S.dgrey, 'LineWidth', LW);
fill(ax, [x3 x4 x4 x3], [0 0 V0 V0], S.llgrey, 'EdgeColor', S.dgrey, 'LineWidth', LW);
fill(ax, [x5 x6 x6 x5], [0 0 V0 V0], S.llgrey, 'EdgeColor', S.dgrey, 'LineWidth', LW);
% Re-draw baseline and lead lines on top
plot(ax, [x0, x1], [0 0], '-', 'Color', 'k', 'LineWidth', LW);
plot(ax, [x2, x3], [0 0], '-', 'Color', 'k', 'LineWidth', LW);
plot(ax, [x4, x5], [0 0], '-', 'Color', 'k', 'LineWidth', LW);
plot(ax, [x6, x7], [0 0], '-', 'Color', 'k', 'LineWidth', LW);

% Infinity fading dashed verticals removed.
yFadeBot = -0.30;   % retained for arrow annotation below
yFadeTop = V0 * 1.40;

% --- ENERGY LEVEL  (dashed, incident electron) -
plot(ax, [x0, x7], [E E], '--', 'Color', [0.4 0.4 0.4], ...
    'LineWidth', LW - 0.5);

% --- ANNOTATIONS -----------------------------
yV0    = V0;
yE     = E;
yBase  = 0;
yTop   = V0 * 1.40;   % axis ceiling
xRange = x7 - x0;

% --- Vb labels: to the right of each barrier at V0 height ---
xVbOff = 0.08;   % gap from right barrier edge
text(ax, x2 + xVbOff, V0, '\itV\rm_{b1}', ...
    'FontSize', FS, 'HorizontalAlignment','left', 'VerticalAlignment','middle');
text(ax, x4 + xVbOff, V0, '\itV\rm_{b2}', ...
    'FontSize', FS, 'HorizontalAlignment','left', 'VerticalAlignment','middle');
text(ax, x6 + xVbOff, V0, '\itV\rm_{b3}', ...
    'FontSize', FS, 'HorizontalAlignment','left', 'VerticalAlignment','middle');

% --- E label on dashed line ---
text(ax, x0 + 0.05, E + 0.035, '\itE', ...
    'FontSize', FS, 'HorizontalAlignment','left', ...
    'VerticalAlignment','bottom', 'Color',[0.25 0.25 0.25]);

% --- Lb1 (outer left barrier): horizontal brace below baseline ---
yLb  = -0.07;
tickH = 0.03;
% left barrier
plot(ax, [x1 x2],   [yLb yLb],   '-','Color','k','LineWidth',0.8);
plot(ax, [x1 x1],   [yLb yLb+tickH], '-','Color','k','LineWidth',0.8);
plot(ax, [x2 x2],   [yLb yLb+tickH], '-','Color','k','LineWidth',0.8);
text(ax, (x1+x2)/2, yLb - 0.02, '\itL\rm_{b1}', ...
    'FontSize', FS, 'HorizontalAlignment','center', ...
    'VerticalAlignment','top');

% central barrier (Lb2)
yLb2 = yLb;
plot(ax, [x3 x4],   [yLb2 yLb2],   '-','Color','k','LineWidth',0.8);
plot(ax, [x3 x3],   [yLb2 yLb2+tickH], '-','Color','k','LineWidth',0.8);
plot(ax, [x4 x4],   [yLb2 yLb2+tickH], '-','Color','k','LineWidth',0.8);
text(ax, (x3+x4)/2, yLb2 - 0.02, '\itL\rm_{b2}', ...
    'FontSize', FS, 'HorizontalAlignment','center', ...
    'VerticalAlignment','top');

% right barrier (Lb3 = Lb)
plot(ax, [x5 x6],   [yLb yLb],   '-','Color','k','LineWidth',0.8);
plot(ax, [x5 x5],   [yLb yLb+tickH], '-','Color','k','LineWidth',0.8);
plot(ax, [x6 x6],   [yLb yLb+tickH], '-','Color','k','LineWidth',0.8);
text(ax, (x5+x6)/2, yLb - 0.02, '\itL\rm_{b3}', ...
    'FontSize', FS, 'HorizontalAlignment','center', ...
    'VerticalAlignment','top');

% --- Lw: well widths (braces just above baseline, inset from barrier edges) ---
yLw   = 0.08;
tickHw = 0.03;
LwGap  = 0.10;   % inset from each barrier face so bar doesn't touch
% left well
plot(ax, [x2+LwGap x3-LwGap],   [yLw yLw],   '-','Color','k','LineWidth',0.8);
plot(ax, [x2+LwGap x2+LwGap],   [yLw yLw-tickHw], '-','Color','k','LineWidth',0.8);
plot(ax, [x3-LwGap x3-LwGap],   [yLw yLw-tickHw], '-','Color','k','LineWidth',0.8);
text(ax, (x2+x3)/2, yLw + 0.03, '\itL\rm_{w1}', ...
    'FontSize', FS, 'HorizontalAlignment','center', ...
    'VerticalAlignment','bottom');
% right well
plot(ax, [x4+LwGap x5-LwGap],   [yLw yLw],   '-','Color','k','LineWidth',0.8);
plot(ax, [x4+LwGap x4+LwGap],   [yLw yLw-tickHw], '-','Color','k','LineWidth',0.8);
plot(ax, [x5-LwGap x5-LwGap],   [yLw yLw-tickHw], '-','Color','k','LineWidth',0.8);
text(ax, (x4+x5)/2, yLw + 0.03, '\itL\rm_{w2}', ...
    'FontSize', FS, 'HorizontalAlignment','center', ...
    'VerticalAlignment','bottom');

% --- Incident arrow: left lead ---
arr_y = E;
arr_x1 = x0 + 0.15;
arr_x2 = x1 - 0.15;
annotation(fig,'arrow', ...
    [arr_x1, arr_x2] / x7 * pw + x0f, ...
    repmat((arr_y - yFadeBot)/(yFadeTop - yFadeBot) * ph + y0f, 1, 2), ...
    'HeadStyle','vback2','HeadLength',6,'HeadWidth',5, ...
    'Color',[0.25 0.25 0.25],'LineWidth',1.0);

% --- Barrier labels (inside, slightly above centre) ---
yMid = V0 * 0.62;
text(ax, (x1+x2)/2, yMid, 'b_1', ...
    'FontSize', FS2, 'HorizontalAlignment','center', ...
    'VerticalAlignment','middle', 'Color',[0.30 0.30 0.30]);
text(ax, (x3+x4)/2, yMid, 'b_2', ...
    'FontSize', FS2, 'HorizontalAlignment','center', ...
    'VerticalAlignment','middle', 'Color',[0.30 0.30 0.30]);
text(ax, (x5+x6)/2, yMid, 'b_3', ...
    'FontSize', FS2, 'HorizontalAlignment','center', ...
    'VerticalAlignment','middle', 'Color',[0.30 0.30 0.30]);

% --- x-axis label and axis formatting ---
xlabel(ax, 'Position, \itx \rm(nm)', 'FontSize', FS);
ylabel(ax, 'Potential Energy, \itV\rm(\itx\rm)  (eV)', 'FontSize', FS);

xlim(ax, [x0 - 0.35, x7 + 0.35]);
ylim(ax, [-0.30, yTop]);

% ±∞ labels at the extreme edges of the leads
text(ax, x0 + 0.1, yTop * -0.10, '$\leftarrow -\infty$', ...
    'Interpreter', 'latex', ...
    'FontSize', FS2, 'HorizontalAlignment','left', ...
    'VerticalAlignment','bottom', 'Color', [0.35 0.35 0.35]);
text(ax, x7 - 0.1, yTop * -0.10, '$+\infty \rightarrow$', ...
    'Interpreter', 'latex', ...
    'FontSize', FS2, 'HorizontalAlignment','right', ...
    'VerticalAlignment','bottom', 'Color', [0.35 0.35 0.35]);
ax.XTick = [];   % schematic: no numerical ticks on x
ax.YTick = [0, V0];
ax.YTickLabel = {'0', '\itV\rm_0'};
ax.FontSize = FS;

% ---------------------------------------------------------------------
% EXPORT
% ---------------------------------------------------------------------
if doExport
    fname = sprintf('sym_3b_schematic_Lb%.2f_Lb2%.2f_Lw%.2f_V0%.2f', ...
        Lb, Lb2, Lw, V0);

    cap = sprintf(['Schematic potential profile $V(x)$ for the symmetric ' ...
        'triple-barrier resonant tunneling structure. ' ...
        'Three rectangular barriers of height $V_0 = %.2g$\\,eV are separated by ' ...
        'two quantum wells of width $L_{\\rm w1} = L_{\\rm w2} = %.2g$\\,a.u. ' ...
        'Outer barriers have thickness $L_{\\rm b1} = L_{\\rm b3} = %.2g$\\,a.u. ' ...
        'and the central barrier has thickness $L_{\\rm b2} = %.2g$\\,a.u. ' ...
        'A dashed line marks the illustrative incident energy $E = %.2g$\\,eV $< V_0$; ' ...
        'the arrow indicates the direction of incidence. ' ...
        'Axis dimensions are in arbitrary units chosen for visual clarity. ' ...
        'Figure generated by MATLAB script \\texttt{sym\\_3b\\_schematic.m}.'], ...
        V0, Lw, Lb, Lb2, E);

    try
        export_fig(fig, fname, fig_W_in, fig_H_in, out_fig);
    catch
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