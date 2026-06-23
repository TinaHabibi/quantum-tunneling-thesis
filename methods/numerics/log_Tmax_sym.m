% log_Tmax_sym.m
% Tina Habibi | University of Southern California | 2026
%
% Single-panel figure: maximum transmission log10(Tmax) vs. central
% barrier thickness Lb2 for a symmetric triple-barrier RTS. Annotations
% mark the initially-quadratic and exponential-decay regimes with arrows.
% A dotted vertical marks Lth; a magenta dashed linear fit overlays the
% exponential decay region. Fit quality reported as log10(1 - R^2).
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
    S.magenta = [0.9  0.0  0.5 ]; S.dmagenta = [0.55 0.0  0.35];
    S.llgrey  = [0.92 0.92 0.95]; S.lgrey    = [0.72 0.72 0.8 ];
    S.grey    = [0.5  0.5  0.6 ]; S.dgrey    = [0.28 0.28 0.35];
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
FN  = S.fontName;

% --- Parameter selection -------------------------------------------------
% doThesis = 1: thesis layout — fit equation in caption only, not on figure.
% doThesis = 0: slides layout — fit equation displayed on figure.
doThesis = 1;

% --- Output directories --------------------------------------------------
out_fig = fullfile(pwd, 'Figures');
if ~exist(out_fig, 'dir'); mkdir(out_fig); end

doExport = 1;

% --- Figure layout ---------------------------
panel_W_in      = 5.2;
panel_H_in      = 3.6;
left_edge_in    = 0.95;
bottom_edge_in  = 0.70;
right_margin_in = 0.35 + 0.4;

fig_H_in = 4.05 + 0.65;
fig_W_in = left_edge_in + panel_W_in + right_margin_in;

pw = panel_W_in      / fig_W_in;
ph = panel_H_in      / fig_H_in;
x0 = left_edge_in    / fig_W_in;
y0 = bottom_edge_in  / fig_H_in;

pos_a = [x0, y0, pw, ph];

% --- Physical constants ----------------------
hbar = 1.0545715e-34;
m0   = 9.109382e-31;
eC   = 1.6021764e-19;

% --- System parameters -----------------------
meff = 1.0;
Vb   = 1.00;   % eV
Vw   = 0.00;   % eV
Lb   = 0.40e-9;
Lw   = 0.60e-9;

LcMin  = 0.0e-9;
LcMax  = 2.2e-9;
numLc  = 10000;

Emin   = 0.01;
Emax   = 0.70;
numE   = 1000;
E_vec   = linspace(Emin, Emax, numE);
Lb2_vec = linspace(LcMin, LcMax, numLc);

% ---------------------------------------------------------------------
% COMPUTE TRANSMISSION MAP
% ---------------------------------------------------------------------
fprintf('Computing transmission map...\n');
tic;
[T, UnityRidge, Lth, ~] = compute_T_map(Lb, Lw, Lb2_vec, E_vec, Vb, Vw, meff, hbar, m0, eC);
toc;

maxTrans = max(T, [], 2)';   % 1 x numLc
Lb2_nm   = Lb2_vec * 1e9;

% --- Derived quantities ----------------------
logT   = log10(maxTrans);
Lth_nm = Lth * 1e9;

xmin_plot = 0;
ymax_plot =  1.0;
ymin_plot = -4.0;

% xmax: interpolate to where logT crosses ymin_plot
idx_in_range = find(isfinite(logT) & logT >= ymin_plot);
last_idx = idx_in_range(end);
if last_idx < numel(Lb2_nm) && logT(last_idx+1) < ymin_plot
    x0_interp = Lb2_nm(last_idx);
    x1_interp = Lb2_nm(last_idx+1);
    y0_interp = logT(last_idx);
    y1_interp = logT(last_idx+1);
    xmax_plot = x0_interp + (ymin_plot - y0_interp) / (y1_interp - y0_interp) * (x1_interp - x0_interp);
else
    xmax_plot = Lb2_nm(last_idx);
end

% --- Linear fit ---
fit_x_start = Lth_nm + 0.18 * (xmax_plot - Lth_nm);
fit_mask     = Lb2_nm >= fit_x_start & Lb2_nm <= xmax_plot & isfinite(logT);
p_fit        = polyfit(Lb2_nm(fit_mask), logT(fit_mask), 1);
logT_fit     = polyval(p_fit, Lb2_nm(fit_mask));   % used for R² only

SS_res = sum((logT(fit_mask) - logT_fit).^2);
SS_tot = sum((logT(fit_mask) - mean(logT(fit_mask))).^2);
R2     = 1 - SS_res / SS_tot;

% Extended display range: clip to where fit agrees with curve
fit_x_disp    = Lb2_nm(Lb2_nm >= Lth_nm + 0.03*(xmax_plot - Lth_nm) & Lb2_nm <= xmax_plot);
logT_fit_disp = polyval(p_fit, fit_x_disp);
logT_curve_disp = interp1(Lb2_nm, logT, fit_x_disp);
close_mask    = abs(logT_fit_disp - logT_curve_disp) < 1;

% ANNOTATION POSITIONS
% Label sits to the LEFT of the arrow tail (right-aligned at tail x).
% Arrow tail starts immediately right of label at (tail_x, tail_y).
% Arrow head points to the curve.
% Both arrows share the same dx/dy offset for identical angle.
arr_dx = 0.08;   % x-offset from head to tail (nm)
arr_dy = 0.35;   % y-offset from head to tail (log10 units)

% Quadratic: head near Lth dot on curve
quad_Lb2    = Lth_nm + 0.04;
[~, qi]     = min(abs(Lb2_nm - quad_Lb2));
quad_logT   = logT(qi);
quad_arr_x1 = quad_Lb2  + 0.04;      % head x
quad_arr_y1 = quad_logT + 0.03;      % head y
quad_arr_x0 = quad_arr_x1 + arr_dx;  % tail x
quad_arr_y0 = quad_arr_y1 + arr_dy;  % tail y
% Label: right-aligned, baseline at tail height → sits left of tail
quad_txt_x  = quad_arr_x0 + 0.04;
quad_txt_y  = quad_arr_y0 + 0.12;

% Exponential: head on mid-slope
lin_Lb2    = Lth_nm + 0.46 * (xmax_plot - Lth_nm);
[~, li]    = min(abs(Lb2_nm - lin_Lb2));
lin_logT   = logT(li);
lin_arr_x1 = lin_Lb2  + 0.01;
lin_arr_y1 = lin_logT + 0.03;
lin_arr_x0 = lin_arr_x1 + arr_dx;
lin_arr_y0 = lin_arr_y1 + arr_dy;
lin_txt_x  = lin_arr_x0 + 0.04;
lin_txt_y  = lin_arr_y0 + 0.12;

% Helper: data -> figure normalised coords
data2fig = @(xd, yd) [...
    x0 + (xd - xmin_plot) / (xmax_plot - xmin_plot) * pw, ...
    y0 + (yd - ymin_plot) / (ymax_plot - ymin_plot) * ph];

% ---------------------------------------------------------------------
% PLOT
% ---------------------------------------------------------------------
fig = figure('Color', 'w', 'Units', 'inches', ...
    'Position', [8 0.5 fig_W_in fig_H_in]);

ax = axes(fig, 'Units', 'normalized', 'Position', pos_a);
hold(ax, 'on');
box(ax, 'on');

% Main curve
plot(ax, Lb2_nm, logT, 'LineWidth', LW, 'Color', 'k');

% Magenta dashed linear fit (shown only where it agrees with curve)
plot(ax, fit_x_disp(close_mask), logT_fit_disp(close_mask), '--', ...
    'LineWidth', LW - 0.4, 'Color', S.magenta);

% Dotted vertical line at Lth
plot(ax, [Lth_nm Lth_nm], [ymin_plot 0], ':', ...
    'LineWidth', LW - 0.4, 'Color', S.dgrey);

% Dot at (Lth, 0)
plot(ax, Lth_nm, 0, '.', 'MarkerSize', 18, 'Color', 'k');

% Lth label: right-aligned, sits left of its arrow tail
text(ax, Lth_nm - 0.13, -0.55, ...
    sprintf('\\itL_{\\rmth}\\rm = %.2f nm', Lth_nm), ...
    'FontSize', FS, 'FontName', FN, 'Color', 'k', ...
    'HorizontalAlignment', 'right', 'VerticalAlignment', 'middle', ...
    'Interpreter', 'tex');

% Quadratic label: right-aligned at tail position, middle-height
text(ax, quad_txt_x, quad_txt_y, 'initially quadratic', ...
    'FontSize', FS, 'FontName', FN, 'Color', 'k', ...
    'HorizontalAlignment', 'left', 'VerticalAlignment', 'middle', ...
    'Interpreter', 'tex');

% Exponential label: right-aligned at tail position, middle-height
text(ax, lin_txt_x, lin_txt_y, 'exponential', ...
    'FontSize', FS, 'FontName', FN, 'Color', 'k', ...
    'HorizontalAlignment', 'left', 'VerticalAlignment', 'middle', ...
    'Interpreter', 'tex');

% Fit equation + R² annotation — slides only; thesis version moves this to caption
if ~doThesis
    fit_range_str = sprintf('[%.2f, %.2f] nm', Lb2_nm(find(fit_mask,1,'first')), Lb2_nm(find(fit_mask,1,'last')));
    fit_line0 = sprintf('fit range: %s', fit_range_str);
    fit_line1 = sprintf('log_{10}(\\itT_{\\rmmax}\\rm) = %.2f\\itx\\rm + %.2f', ...
        p_fit(1), p_fit(2));
    fit_line2 = sprintf('\\itR\\rm^2 = %.2f', R2);
    text(ax, Lth_nm - 0.7, ymin_plot + 0.25, ...
        sprintf('%s\n%s\n%s', fit_line0, fit_line2, fit_line1), ...
        'FontSize', FS, 'FontName', FN, 'Color', S.magenta, ...
        'HorizontalAlignment', 'left', 'VerticalAlignment', 'bottom', ...
        'Interpreter', 'tex');
end

xlim(ax, [xmin_plot, xmax_plot]);
ylim(ax, [ymin_plot, ymax_plot]);
yticks(ax, -4:1:0);

ax.XTick = unique(sort([ax.XTick, round(Lth_nm, 2)]));

xlabel(ax, 'Central barrier thickness, \itL_{\rmb2}\rm (nm)', ...
    'FontSize', FS, 'FontName', FN);
ylabel(ax, 'Maximum transmission, log_{10}(\itT_{\rmmax}\rm)', ...
    'FontSize', FS, 'FontName', FN);

ax.FontSize = FS;
ax.FontName = FN;

% Arrows
drawnow;

p0q = data2fig(quad_arr_x0, quad_arr_y0);
p1q = data2fig(quad_arr_x1, quad_arr_y1);
annotation(fig, 'arrow', [p0q(1) p1q(1)], [p0q(2) p1q(2)], ...
    'HeadLength', 5, 'HeadWidth', 4, 'Color', 'k');

p0l = data2fig(lin_arr_x0, lin_arr_y0);
p1l = data2fig(lin_arr_x1, lin_arr_y1);
annotation(fig, 'arrow', [p0l(1) p1l(1)], [p0l(2) p1l(2)], ...
    'HeadLength', 5, 'HeadWidth', 4, 'Color', 'k');

% Lth arrow: tail starts right of label, head stops short of dot
p0th = data2fig(Lth_nm - 0.11, -0.55);
p1th = data2fig(Lth_nm - 0.04, -0.18);
annotation(fig, 'arrow', [p0th(1) p1th(1)], [p0th(2) p1th(2)], ...
    'HeadLength', 5, 'HeadWidth', 4, 'Color', 'k');

% ---------------------------------------------------------------------
% EXPORT AND CAPTION
% ---------------------------------------------------------------------
fit_xlo    = Lb2_nm(find(fit_mask, 1, 'first'));
fit_xhi    = Lb2_nm(find(fit_mask, 1, 'last'));
log10_1mR2 = log10(1 - R2);

fname_base = sprintf('log_Tmax_sym_Lb%.2f_Lw%.2f_Vb%.2f', Lb*1e9, Lw*1e9, Vb);
if doThesis
    fname = [fname_base '_thesis'];
else
    fname = [fname_base '_slides'];
end

caption = ['Maximum transmission $\log_{10}(T_{\rm max})$ vs. central barrier thickness $L_{\rm b2}$ ' ...
           'for a symmetric triple-barrier RTS ' ...
           '($L_{\rm b1} = L_{\rm b3} = ' num2str(Lb*1e9,'%.2f') '$\,nm, ' ...
           '$L_{\rm w1} = L_{\rm w2} = ' num2str(Lw*1e9,'%.2f') '$\,nm, ' ...
           '$V_0 = ' num2str(Vb,'%.2f') '$\,eV, $m^* = ' num2str(meff,'%.1f') '\,m_0$). ' ...
           'The curve is flat at unity for $L_{\rm b2} < L_{\rm th}$, ' ...
           'exhibits initially quadratic suppression near $L_{\rm th}$, ' ...
           'then decays exponentially. ' ...
           'The dotted vertical line marks the coalescence threshold ' ...
           '$L_{\rm th} = ' num2str(Lth_nm,'%.3f') '$\,nm. ' ...
           'The magenta dashed line is a least-squares linear fit in the ' ...
           'exponential-decay region ($L_{\rm b2} \in [' num2str(fit_xlo,'%.3f') ', ' num2str(fit_xhi,'%.3f') ']$\,nm): ' ...
           'slope $= ' num2str(p_fit(1),'%.3f') '$\,nm$^{-1}$, ' ...
           'intercept $= ' num2str(p_fit(2),'%.3f') '$, ' ...
           '$\log_{10}(1-R^2) = ' num2str(log10_1mR2,'%.2f') '$. ' ...
           'Figure generated by MATLAB script \texttt{log\_Tmax\_sym.m}.'];

fprintf('\nLth       = %.4f nm\n', Lth_nm);
fprintf('Fit slope = %.4f nm^-1,  intercept = %.4f\n', p_fit(1), p_fit(2));
fprintf('Fit range : [%.4f, %.4f] nm\n', fit_xlo, fit_xhi);
fprintf('log10(1-R2) = %.2f\n\n', log10_1mR2);

if doExport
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
    fprintf(fid, '%s\n', caption);
    fclose(fid);
    fprintf('Saved: %s\n', fullfile(out_fig, fname));
end

% --- Helper: compute_t_map -------------------
function [T, UnityRidge, Lth, E_at_Lth] = compute_T_map(Lb, Lw, Lb2_vec, E_vec, Vb, Vw, meff, hbar, m0, eC)

m      = meff * m0;
numE   = numel(E_vec);
numLb2 = numel(Lb2_vec);

T          = zeros(numLb2, numE);
UnityRidge = nan(1, numE);

for idxE = 1:numE
    E  = E_vec(idxE);
    k1 = sqrt(2*m*eC*(E - Vw)) / hbar;

    if E < Vb
        kappa = sqrt(2*m*eC*(Vb - E)) / hbar;
        k2    = 1i*kappa;
    else
        k2 = sqrt(2*m*eC*(E - Vb)) / hbar;
    end

    a = k1 * Lw;
    b = k2 * Lb;
    d = k1 * k2;
    f = k1^2 + k2^2;
    g = k1^2 - k2^2;

    pref = -1i / (2*d^3);

    alpha = 0.5*d * ( ...
        -g^2*sin(2*a) ...
        + cos(2*b) * (-4i*d^2*sin(a)^2 + f^2*sin(2*a)) ...
        + 2*exp(-2i*a) * d * f * sin(2*b) ) ...
        + 2i*d^3 * cos(a)^2 * cos(2*b);

    beta = 0.125 * ( ...
        2*f*cos(2*b) * (-g^2 + f^2*cos(2*a) - 4i*d^2*sin(2*a)) ...
        + 4*sin(a) * ( g^2*f*sin(a) ...
        - 2*d*( f^2*cos(a) - 1i*(f^2 - 2*d^2)*sin(a) )*sin(2*b) ) ) ...
        - 2i*d^3 * cos(a)^2 * sin(2*b);

    c_vec   = k2 .* Lb2_vec;
    P11_vec = pref .* (alpha.*cos(c_vec) + beta.*sin(c_vec));
    T(:, idxE) = 1 ./ abs(P11_vec).^2;

    UnityRidge(idxE) = unity_ridge_envelope(k2, alpha, beta, Lb2_vec(1), Lb2_vec(end));
end

[Lth, k0] = max(UnityRidge, [], 'omitnan');
E_at_Lth  = E_vec(k0);

end

% --- Helper: unity_ridge_envelope ------------
function U = unity_ridge_envelope(k2, alpha, beta, LcMin, LcMax)

if ~isfinite(k2) || abs(k2) < 1e-14
    U = NaN;
    return
end

phiC   = atan(beta ./ alpha);
nMax   = ceil(abs(k2)*LcMax/pi) + 6;
nTry   = (-nMax:nMax);
LcCand = (phiC + nTry*pi) ./ k2;

tolIm  = 1e-9;
LcCand = LcCand(abs(imag(LcCand)) < tolIm);
LcCand = real(LcCand);
LcCand = LcCand(LcCand >= LcMin & LcCand <= LcMax);

if isempty(LcCand)
    U = NaN;
else
    U = max(LcCand);
end

end