% psi_series.m
% Tina Habibi | University of Southern California | 2026
%
% Wavefunction series figure for the symmetric triple-barrier RTS at three
% central barrier thicknesses (Lb2 << Lth, Lb2 = Lth, Lb2 > Lth):
%   Col 1: Re{psi} and Im{psi} with V(x) on the right axis
%   Col 2: |psi|^2 (purple) and phase phi(x) (green) on dual axes
%
% Two layout modes:
%   slides = 0: publication — 3 rows x 2 cols  (rows = cases)
%   slides = 1: slides      — 2 rows x 3 cols  (cols = cases)
%
% Normalization: incident-amplitude convention — psi_lead_norm divides by
% the RMS of psi over the inner 50% of the left lead, so that the spatial
% mean of |psi|^2 there equals 1.
%
% Structure: [lead | Lb | Lw | Lb2 | Lw | Lb | lead]
% Method:    Transfer matrix method (TMM), piecewise plane-wave basis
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
    S.blue    = [0.0  0.6  0.9 ]; S.red     = [0.95 0.0  0.25];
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

% --- Output directories --------------------------------------------------
out_fig = fullfile(pwd, 'Figures');
if ~exist(out_fig, 'dir'); mkdir(out_fig); end

% FLAGS
%   slides    = 0  ->  3-row x 2-col publication layout
%                     (rows=cases, col1=Re/Im, col2=|psi|^2)
%   slides    = 1  ->  2-row x 3-col slides layout (larger fonts,
%                     row1=Re/Im, row2=|psi|^2, cols=cases)
%   doexport  = 1  ->  write PNG/PDF via export_fig
%   doexport  = 0  ->  display only
%   show_psi2 = true  -> plot psi1 (solid) AND psi2 (dashed) when the
%                        resonance pair is resolved
%   show_psi2 = false -> plot only psi1 (legacy single-resonance mode)
slides    = 0;
doexport  = 1;
show_psi2 = true;   % true  : plot both psi1 (solid) and psi2 (dashed)
                    % false : plot only psi1 (legacy single-resonance mode)

if slides
    FS  = S.fontSize  + 3;
    FS2 = S.fontSize2 + 3;
    FS3 = S.fontSize3 + 3;
else
    FS  = S.fontSize  + 3;
    FS2 = S.fontSize2 + 3;
    FS3 = S.fontSize3 + 3;
end
LW  = S.lineWidth;
FN  = S.fontName;

% --- PHYSICAL CONSTANTS ----------------------
hbar    = 1.0545715e-34;
echarge = 1.6021764e-19;
m0      = 9.109382e-31;
meff    = 1.0;
m       = meff * m0;

% --- STRUCTURE PARAMETERS --------------------
Lb_out  = 0.40e-9;
Lw      = 0.60e-9;
Vb      = 1.00;
Lb2_vals = [0.20, 0.81, 1.20] * 1e-9;
nCases  = 3;

% Equal-span leads: compute the active structure length for each case
% (Lb_out + Lw + Lb2 + Lw + Lb_out, i.e. 2*Lb_out + 2*Lw + Lb2),
% then pad leads symmetrically so every case has the same total grid span.
active_L    = 2*Lb_out + 2*Lw + Lb2_vals;         % one value per case (m)
max_active  = max(active_L);
lead_fixed  = 0.8e-9;                              % minimum lead on each side
total_span  = max_active + 2*lead_fixed;           % same for all cases
lead_per_case = (total_span - active_L) / 2;       % per-case lead (m)

% COLOURS  (match psi_trans.m conventions)
% psi1 solid / psi2 dashed use the SAME colour so only the line style
% distinguishes them; same rule for phi1/phi2.
col_re   = S.blue;       % Re{psi}
col_im   = S.red;        % Im{psi}
col_pot  = S.grey;       % V(x) outline + V-axis tick colour
col_mag  = S.purple;     % |psi|^2
col_phi  = S.green;      % phi(x)
col_fill = S.llgrey;     % barrier fill colour (lightest grey)
col_axB  = [0, 0, 0];    % black left axis on |psi|^2 panel
col_axPh = [0, 0, 0];    % black right axis on phi panel

% --- ENERGY / SPATIAL RESOLUTION -------------
nE            = 600;
refine_window = 0.005;
refine_pts    = 8000;
nPsi          = 2000;

% COMPUTE PHYSICS FOR EACH CASE
% Detect the lowest resonance PAIR (E1, E2) in the T(E) scan:
%   - Lb2 < Lth : two peaks, (E1, E2) well separated    -> psi1, psi2
%   - Lb2 = Lth : pair merges at the cusp               -> single psi_c
%   - Lb2 > Lth : single coalesced resonance Ec         -> single psi_c
% Case (ii) and (iii) here are flagged as coalesced by Lb2 >= Lth.
% Each peak is refined on a dense sub-grid before the wavefunction is
% propagated so ψ is evaluated at the true resonance centre.
Lth = 0.81e-9;                                  % coalescence threshold
coalesced_flag = (Lb2_vals >= Lth - 1e-12);     % 1x3 logical

res = struct();

for ic = 1:nCases
    Lb2 = Lb2_vals(ic);

    lead_L = lead_per_case(ic);
    lead_R = lead_per_case(ic);
    [N, dL, V] = build_grid(Lb_out, Lb2, Lb_out, Lw, Lw, Vb, lead_L, lead_R);
    x_seg   = [0, cumsum(dL)];
    x_edges = x_seg;

    E_arr = linspace(1e-4, Vb*1.02, nE);
    T_arr = zeros(1, nE);
    for iE = 1:nE
        T_arr(iE) = calc_T(E_arr(iE), V, dL, N, m, echarge, hbar);
    end

    % Find all peaks, then refine each on a dense sub-grid
    [~, locs] = findpeaks(T_arr, 'MinPeakHeight', 0.05, 'MinPeakProminence', 0.02);
    E_res_all = [];  T_res_all = [];
    for ip = 1:length(locs)
        Ef = linspace(E_arr(locs(ip))-refine_window, E_arr(locs(ip))+refine_window, refine_pts);
        Ef = Ef(Ef>0 & Ef<Vb);
        if isempty(Ef); continue; end
        Tf = arrayfun(@(e) calc_T(e,V,dL,N,m,echarge,hbar), Ef);
        [Tm, im] = max(Tf);
        E_res_all(end+1) = Ef(im); 
        T_res_all(end+1) = Tm;     
    end
    [E_sorted, ord] = sort(E_res_all);
    T_sorted        = T_res_all(ord);

    % Pick the lowest-pair energies per the coalesced flag
    if coalesced_flag(ic)
        % Pair has merged: take only the lowest peak as Ec.  Any higher
        % peaks belong to the next pair and must be ignored.
        if isempty(E_sorted)
            [Tc, ix] = max(T_arr);  Ec = E_arr(ix);
        else
            Ec = E_sorted(1);  Tc = T_sorted(1);
        end
        E_pair = Ec;    T_pair = Tc;
    else
        % Pre-coalescence: the two lowest peaks are E1 and E2.
        if length(E_sorted) >= 2
            E_pair = E_sorted(1:2);  T_pair = T_sorted(1:2);
        elseif length(E_sorted) == 1
            E_pair = E_sorted(1);    T_pair = T_sorted(1);
        else
            [Tc, ix] = max(T_arr);
            E_pair = E_arr(ix);      T_pair = Tc;
        end
    end

    % Propagate ψ at each member of the pair
    x_dense = linspace(x_seg(1), x_seg(end), nPsi);
    psi1 = local_compute_psi(E_pair(1), V, dL, N, x_seg, x_dense, m, echarge, hbar);
    if numel(E_pair) >= 2
        psi2 = local_compute_psi(E_pair(2), V, dL, N, x_seg, x_dense, m, echarge, hbar);
    else
        psi2 = zeros(1, nPsi);
    end

    res(ic).E_pair  = E_pair;
    res(ic).T_pair  = T_pair;
    res(ic).is_coal = numel(E_pair) == 1;
    res(ic).x_nm    = x_dense * 1e9;
    res(ic).psi     = psi1;
    res(ic).psi2    = psi2;
    res(ic).V       = V;
    res(ic).dL      = dL;
    res(ic).x_edges = x_edges;
    res(ic).x_seg   = x_seg;
    res(ic).N       = N;
    res(ic).lead_L  = lead_L;
end

% NORMALISATION — incident-amplitude convention (matches psi_trans.m)
% Dividing psi by psi_lead_norm sets the spatial mean of |psi|^2 over
% the left lead to 1, consistent with a unit incident plane wave.
for ic = 1:nCases
    n1 = psi_lead_norm(res(ic).psi,  res(ic).x_seg, res(ic).lead_L);
    res(ic).psi_n  = res(ic).psi  / n1;
    if any(res(ic).psi2 ~= 0)
        n2 = psi_lead_norm(res(ic).psi2, res(ic).x_seg, res(ic).lead_L);
        res(ic).psi2_n = res(ic).psi2 / n2;
    else
        res(ic).psi2_n = zeros(size(res(ic).psi2));
    end
    res(ic).phi  = unwrap(angle(res(ic).psi_n));
    res(ic).phi2 = unwrap(angle(res(ic).psi2_n));
end

% Diagnostic: detected resonance energies per case
for ic_d = 1:nCases
    ep = res(ic_d).E_pair;
    if numel(ep) == 1
        fprintf('Case %d (Lb2=%.2f nm): Ec = %.6f eV\n', ...
            ic_d, Lb2_vals(ic_d)*1e9, ep(1));
    else
        fprintf('Case %d (Lb2=%.2f nm): E1 = %.6f eV,  E2 = %.6f eV,  dE = %.6f eV\n', ...
            ic_d, Lb2_vals(ic_d)*1e9, ep(1), ep(2), ep(2)-ep(1));
    end
end

% CENTRE STRUCTURE ON X-AXIS — computed per case
% Each case has a different Lb2 so a different total grid length.
% Shift each case independently so its midpoint sits at x=0.
% Because lead_L = lead_R the physical structure (barriers+wells) is
% already symmetric; this just removes the lead offset.
for ic = 1:nCases
    x_mid = (res(ic).x_nm(1) + res(ic).x_nm(end)) / 2;   % nm
    res(ic).x_nm    = res(ic).x_nm    - x_mid;
    res(ic).x_edges = res(ic).x_edges - x_mid*1e-9;        % edges are in m
end

% SHARED AXIS LIMITS  (psi_trans conventions)
% All cases share the same total x-span by construction.
% psi y-limits are symmetric around 0 with 1.15× headroom over the
% largest |Re/Im| across both psi1 and psi2.  mag2 y-limit is driven
% by the observed peak.  V_ylim has extra headroom above V0 so that
% the horizontal E-level dotted lines never visually touch V(x).
half_span = (res(1).x_nm(end) - res(1).x_nm(1)) / 2;
xlims     = [-half_span, half_span];

psi_pk = 0;
for ic = 1:nCases
    psi_pk = max(psi_pk, max(abs([real(res(ic).psi_n),  imag(res(ic).psi_n)])));
    if show_psi2 && any(res(ic).psi2_n ~= 0)
        psi_pk = max(psi_pk, max(abs([real(res(ic).psi2_n), imag(res(ic).psi2_n)])));
    end
end
psi_ylim = [-1.15*psi_pk, 1.15*psi_pk];

mag2_pk = 0;
for ic = 1:nCases
    mag2_pk = max(mag2_pk, max(abs(res(ic).psi_n).^2));
    if show_psi2 && any(res(ic).psi2_n ~= 0)
        mag2_pk = max(mag2_pk, max(abs(res(ic).psi2_n).^2));
    end
end
mag2_ylim = [-0.04*mag2_pk, 1.18*mag2_pk];   % zero just above axis bottom

V_ylim    = [0, Vb * 1.60];                   % headroom above V0

% ---------------------------------------------------------------------
% FIGURE LAYOUT
% ---------------------------------------------------------------------
if ~slides
    % ---- PUBLICATION: 3 rows x 2 cols ----
    % Col 1: Re+Im    Col 2: |psi|^2
    % Row 1: case i   Row 2: case ii   Row 3: case iii
    % Full axes (ticks + labels) on every panel.
    panel_W_in = 3.00;
    panel_H_in = 2.10;
    col_gap_in = 1.50;
    row_gap_in = 0.50;
    left_in    = 0.85;
    bottom_in  = 0.85;
    top_in     = 0.55;

    fig_W_in = 2*panel_W_in + col_gap_in + 2*left_in;
    fig_H_in = bottom_in + 3*panel_H_in + 2*row_gap_in + top_in;

    pw = panel_W_in / fig_W_in;
    ph = panel_H_in / fig_H_in;
    cg = col_gap_in / fig_W_in;
    rg = row_gap_in / fig_H_in;
    x0 = left_in   / fig_W_in;
    x1 = x0 + pw + cg;

    % y positions (row 1 = top = case i)
    y_row(3) = bottom_in / fig_H_in;
    y_row(2) = y_row(3) + ph + rg;
    y_row(1) = y_row(2) + ph + rg;

    % pos{case, col}  col1=Re/Im, col2=|psi|^2
    pos = cell(3,2);
    for ir = 1:3
        pos{ir,1} = [x0, y_row(ir), pw, ph];
        pos{ir,2} = [x1, y_row(ir), pw, ph];
    end
else
    % ---- SLIDES: 2 rows x 3 cols ----
    % Row 1: Re+Im    Row 2: |psi|^2
    % Col 1: case i   Col 2: case ii   Col 3: case iii

    panel_W_in = 2.25;
    panel_H_in = 2.25;
    col_gap_in = 1.50;
    row_gap_in = 0.60;
    left_in    = 1.20;
    right_in   = 1.20;
    bottom_in  = 0.80;
    top_in     = 0.55;

    fig_H_in = bottom_in + 2*panel_H_in + row_gap_in   + top_in;
    fig_W_in = left_in   + 3*panel_W_in + 2*col_gap_in + right_in;

    pw = panel_W_in / fig_W_in;
    ph = panel_H_in / fig_H_in;
    cg = col_gap_in / fig_W_in;
    rg = row_gap_in / fig_H_in;
    x0 = left_in   / fig_W_in;
    y1 = bottom_in / fig_H_in;
    y2 = y1 + ph + rg;

    col_x = [x0, x0+pw+cg, x0+2*(pw+cg)];
    % pos{row, col}  row1=Re/Im, row2=|psi|^2
    pos = cell(2,3);
    for ic = 1:3
        pos{1,ic} = [col_x(ic), y2, pw, ph];
        pos{2,ic} = [col_x(ic), y1, pw, ph];
    end
end

% --- COLUMN TITLES ---------------------------
col_titles = { ...
    '$L_{\mathrm{b2}} = 0.20\ \mathrm{nm} \ll L_{\mathrm{th}}$', ...
    '$L_{\mathrm{b2}} = L_{\mathrm{th}} = 0.81\ \mathrm{nm}$', ...
    '$L_{\mathrm{b2}} = 1.20\ \mathrm{nm} \gg L_{\mathrm{th}}$' ...
};

% --- PANEL LABELS ----------------------------
if ~slides
    % Publication: 3x2 — col1=(a)(c)(e), col2=(b)(d)(f)
    panel_labels_s = {'(a)','(b)'; '(c)','(d)'; '(e)','(f)'};
else
    % Slides: 2x3 — row1=(a)(b)(c), row2=(d)(e)(f)
    panel_labels = {'(a)','(b)','(c)'; '(d)','(e)','(f)'};
end

% LABEL POSITIONS  (normalized axes units, [x, y])
% Four labels: 're', 'im', 'mag2', 'phi'
% Indexed by case 1..3; shared across pub and slides layouts.
% Edit these to reposition any annotation without touching plot code.
lpos.re   = [0.69, 0.56;  0.55, 0.62;  0.38, 0.10];   % Re{psi}
lpos.im   = [0.04, 0.56;  0.04, 0.56;  0.56, 0.30];   % Im{psi}
lpos.mag2 = [0.08, 0.04;  0.08, 0.04;  0.46, 0.04];   % |psi|^2
lpos.phi  = [0.75, 0.81;  0.75, 0.81;  0.75, 0.81];   % phi(x)

% --- BUILD FIGURE ----------------------------
fig = figure('Color','w','Units','inches','Position',[1 1 fig_W_in fig_H_in]);

ax  = cell(2,3);   % used for slides layout
axR = cell(2,3);

if ~slides
% PUBLICATION LAYOUT: 3 rows x 2 cols
%   col 1 = Re+Im psi,  col 2 = |psi|^2 + phi
%   row   = case (i, ii, iii)
%   Full y-axes on every panel.
ax_s  = cell(3,2);   % primary axes
axR_s = cell(3,2);   % right axes

for ir = 1:nCases
    xnm      = res(ir).x_nm;
    psi1_n   = res(ir).psi_n;
    psi2_n   = res(ir).psi2_n;
    phi1_r   = res(ir).phi;
    phi2_r   = res(ir).phi2;
    E_pair_r = res(ir).E_pair;
    is_coal  = res(ir).is_coal;
    has_psi2 = show_psi2 && ~is_coal && any(psi2_n ~= 0);

    if is_coal || numel(E_pair_r) < 2
        E1_r = E_pair_r(1);  E2_r = [];
    else
        E1_r = E_pair_r(1);  E2_r = E_pair_r(2);
    end

    % Step-function V(x) array (for the grey outline inside each panel)
    xe_nm = res(ir).x_edges * 1e9;
    Vstep = res(ir).V;
    nN    = res(ir).N;
    xV    = zeros(1, 2*nN);  VV = zeros(1, 2*nN);
    for n = 1:nN
        xV(2*n-1) = xe_nm(n);    xV(2*n) = xe_nm(n+1);
        VV(2*n-1) = Vstep(n);    VV(2*n) = Vstep(n);
    end

    % Barrier x-spans in nm (for the grey fill)
    barrier_spans = zeros(0,3);            % [x_left, x_right, Vb]
    in_b = false;  bl = 0;  bV = 0;
    for n = 1:nN
        if Vstep(n) > 0 && ~in_b
            bl = xe_nm(n);  bV = Vstep(n);  in_b = true;
        elseif Vstep(n) <= 0 && in_b
            barrier_spans(end+1,:) = [bl, xe_nm(n), bV]; 
            in_b = false;
        end
    end
    if in_b; barrier_spans(end+1,:) = [bl, xe_nm(end), bV]; end

    % ------------------------------------------------------------
    % COL 1: Re{psi} / Im{psi}  +  V(x) right axis
    % ------------------------------------------------------------
    ax_s{ir,1} = axes(fig, 'Units','normalized', 'Position', pos{ir,1});
    hold(ax_s{ir,1},'on');  box(ax_s{ir,1},'on');

    psi_span = psi_ylim(2) - psi_ylim(1);
    V_top    = V_ylim(2);
    v2p = @(v) psi_ylim(1) + (v / V_top) * psi_span;   % V-coord -> psi-coord

    draw_barrier_fills(ax_s{ir,1}, barrier_spans(:,1:2), v2p(0), ...
        arrayfun(v2p, barrier_spans(:,3)'), col_fill);
    plot(ax_s{ir,1}, xV, arrayfun(v2p, VV), '-', ...
        'Color',col_pot, 'LineWidth',max(LW-0.3,0.5));
    if ~isempty(E1_r)
        plot(ax_s{ir,1}, xlims, [v2p(E1_r) v2p(E1_r)], ':', ...
            'Color',S.grey, 'LineWidth',max(LW-0.3,0.5));
    end
    if ~isempty(E2_r)
        plot(ax_s{ir,1}, xlims, [v2p(E2_r) v2p(E2_r)], ':', ...
            'Color',S.grey, 'LineWidth',max(LW-0.3,0.5));
    end

    % Psi lines on top
    plot(ax_s{ir,1}, xnm, real(psi1_n), '-', 'Color',col_re, 'LineWidth',LW);
    plot(ax_s{ir,1}, xnm, imag(psi1_n), '-', 'Color',col_im, 'LineWidth',LW);
    if has_psi2
        plot(ax_s{ir,1}, xnm, real(psi2_n), '--', 'Color',col_re, 'LineWidth',LW);
        plot(ax_s{ir,1}, xnm, imag(psi2_n), '--', 'Color',col_im, 'LineWidth',LW);
    end

    % Line labels (positions unchanged)
    text(ax_s{ir,1}, lpos.re(ir,1), lpos.re(ir,2), 'Re\{\psi\}', ...
        'Units','normalized', 'Color',col_re, 'FontSize',FS3, 'FontName',FN, ...
        'HorizontalAlignment','left', 'VerticalAlignment','bottom', 'Interpreter','tex');
    text(ax_s{ir,1}, lpos.im(ir,1), lpos.im(ir,2), 'Im\{\psi\}', ...
        'Units','normalized', 'Color',col_im, 'FontSize',FS3, 'FontName',FN, ...
        'HorizontalAlignment','left', 'VerticalAlignment','bottom', 'Interpreter','tex');

    xlim(ax_s{ir,1}, xlims);  ylim(ax_s{ir,1}, psi_ylim);
    ylabel(ax_s{ir,1}, '\psi (norm.)', 'FontSize',FS2, 'FontName',FN);
    if ir < nCases
        ax_s{ir,1}.XTickLabel = {};
    else
        xlabel(ax_s{ir,1}, 'Position, \itx\rm (nm)', 'FontSize',FS2, 'FontName',FN);
    end

    % Right axis: V(x) tick labels only
    axR_s{ir,1} = axes(fig, 'Units','normalized', 'Position', pos{ir,1}, ...
        'YAxisLocation','right', 'Color','none', 'XTick',[]);
    xlim(axR_s{ir,1}, xlims);  ylim(axR_s{ir,1}, V_ylim);
    axR_s{ir,1}.XAxis.Visible = 'off';
    axR_s{ir,1}.YColor = col_pot;
    vb_ticks = unique([0, barrier_spans(:,3)']);
    axR_s{ir,1}.YTick      = vb_ticks;
    axR_s{ir,1}.YTickLabel = arrayfun(@(v) sprintf('%.1f',v), vb_ticks, 'UniformOutput',false);
    ylabel(axR_s{ir,1}, '\itV\rm(\itx\rm) (eV)', 'FontSize',FS2, 'FontName',FN);

    % Compact combined energy label (single "eV", no spaces around "=")
    if is_coal || isempty(E2_r)
        elbl = sprintf('\\itE\\rm_c=%.2f eV', E1_r);
    else
        elbl = sprintf('\\itE\\rm_1=%.2f, \\itE\\rm_2=%.2f eV', E1_r, E2_r);
    end
    text(axR_s{ir,1}, 0.50, 0.86, elbl, ...
        'Units','normalized', 'HorizontalAlignment','center', 'VerticalAlignment','top', ...
        'FontSize',FS3, 'FontName',FN, 'Color',S.grey, 'Interpreter','tex');

    % Title: case label on every row's col-1 axes
    title(ax_s{ir,1}, col_titles{ir}, ...
        'FontSize',FS2, 'FontWeight','normal', 'FontName',FN, 'Interpreter','latex');

    % Panel label
    text(ax_s{ir,1}, 0.04, 0.96, panel_labels_s{ir,1}, ...
        'Units','normalized', 'FontSize',FS2, 'FontName',FN, ...
        'FontWeight','normal', 'HorizontalAlignment','left', 'VerticalAlignment','top');

    % ------------------------------------------------------------
    % COL 2: |psi|^2 left axis  +  phi(x) right axis
    % ------------------------------------------------------------
    ax_s{ir,2} = axes(fig, 'Units','normalized', 'Position', pos{ir,2});
    hold(ax_s{ir,2},'on');  box(ax_s{ir,2},'on');

    mag2_span = mag2_ylim(2) - mag2_ylim(1);
    v2p2 = @(v) mag2_ylim(1) + (v / V_top) * mag2_span;   % V-coord -> mag2-coord

    draw_barrier_fills(ax_s{ir,2}, barrier_spans(:,1:2), v2p2(0), ...
        arrayfun(v2p2, barrier_spans(:,3)'), col_fill);
    plot(ax_s{ir,2}, xV, arrayfun(v2p2, VV), '-', ...
        'Color',col_pot, 'LineWidth',max(LW-0.3,0.5));
    if ~isempty(E1_r)
        plot(ax_s{ir,2}, xlims, [v2p2(E1_r) v2p2(E1_r)], ':', ...
            'Color',S.grey, 'LineWidth',max(LW-0.3,0.5));
    end
    if ~isempty(E2_r)
        plot(ax_s{ir,2}, xlims, [v2p2(E2_r) v2p2(E2_r)], ':', ...
            'Color',S.grey, 'LineWidth',max(LW-0.3,0.5));
    end

    plot(ax_s{ir,2}, xnm, abs(psi1_n).^2, '-',  'Color',col_mag, 'LineWidth',LW);
    if has_psi2
        plot(ax_s{ir,2}, xnm, abs(psi2_n).^2, '--', 'Color',col_mag, 'LineWidth',LW);
    end

    text(ax_s{ir,2}, lpos.mag2(ir,1), lpos.mag2(ir,2), '|\psi|^2', ...
        'Units','normalized', 'Color',col_mag, 'FontSize',FS3, 'FontName',FN, ...
        'HorizontalAlignment','left', 'VerticalAlignment','bottom', 'Interpreter','tex');

    xlim(ax_s{ir,2}, xlims);  ylim(ax_s{ir,2}, mag2_ylim);
    ax_s{ir,2}.YColor = col_axB;            % black left axis
    ylabel(ax_s{ir,2}, '|\psi|^2 (norm.)', 'FontSize',FS2, 'FontName',FN, 'Color',col_axB);
    if ir < nCases
        ax_s{ir,2}.XTickLabel = {};
    else
        xlabel(ax_s{ir,2}, 'Position, \itx\rm (nm)', 'FontSize',FS2, 'FontName',FN);
    end

    % Right axis: phi1 solid S.green + phi2 dashed S.green
    phi_lo = min(phi1_r);  phi_hi = max(phi1_r);
    if has_psi2
        phi_lo = min(phi_lo, min(phi2_r));
        phi_hi = max(phi_hi, max(phi2_r));
    end
    phi_rng = phi_hi - phi_lo;
    if phi_rng < 1e-6;  phi_rng = 1;  end
    phi_ylim_ic = [phi_lo - 0.12*phi_rng, phi_hi + 0.12*phi_rng];

    axR_s{ir,2} = axes(fig, 'Units','normalized', 'Position', pos{ir,2}, ...
        'YAxisLocation','right', 'Color','none', 'XTick',[]);
    hold(axR_s{ir,2},'on');
    plot(axR_s{ir,2}, xnm, phi1_r, '-',  'Color',col_phi, 'LineWidth',LW);
    if has_psi2
        plot(axR_s{ir,2}, xnm, phi2_r, '--', 'Color',col_phi, 'LineWidth',LW);
    end

    text(axR_s{ir,2}, lpos.phi(ir,1), lpos.phi(ir,2), '\phi(\itx\rm)', ...
        'Units','normalized', 'Color',col_phi, 'FontSize',FS3, 'FontName',FN, ...
        'HorizontalAlignment','left', 'VerticalAlignment','bottom', 'Interpreter','tex');

    xlim(axR_s{ir,2}, xlims);  ylim(axR_s{ir,2}, phi_ylim_ic);
    axR_s{ir,2}.XAxis.Visible = 'off';
    axR_s{ir,2}.YColor = col_axPh;          % black right axis
    ylabel(axR_s{ir,2}, '\phi(\itx\rm) (rad)', 'FontSize',FS2, 'FontName',FN, 'Color',col_axPh);

    % Title on top row only
    if ir == 1
        title(ax_s{ir,2}, '|\psi(\itx\rm)|^2  and  \phi(\itx\rm)', ...
            'FontSize',FS2, 'FontWeight','normal', 'FontName',FN, 'Interpreter','tex');
    end

    % Panel label
    text(ax_s{ir,2}, 0.04, 0.96, panel_labels_s{ir,2}, ...
        'Units','normalized', 'FontSize',FS2, 'FontName',FN, ...
        'FontWeight','normal', 'HorizontalAlignment','left', 'VerticalAlignment','top');
end

else
% SLIDES LAYOUT: 2 rows x 3 cols
%   row 1 = Re+Im psi,  row 2 = |psi|^2 + phi
%   col   = case (i, ii, iii)
ax  = cell(2,3);
axR = cell(2,3);

for ic = 1:nCases
    xnm      = res(ic).x_nm;
    psi1_n   = res(ic).psi_n;
    psi2_n   = res(ic).psi2_n;
    phi1_r   = res(ic).phi;
    phi2_r   = res(ic).phi2;
    E_pair_r = res(ic).E_pair;
    is_coal  = res(ic).is_coal;
    has_psi2 = show_psi2 && ~is_coal && any(psi2_n ~= 0);

    if is_coal || numel(E_pair_r) < 2
        E1_r = E_pair_r(1);  E2_r = [];
    else
        E1_r = E_pair_r(1);  E2_r = E_pair_r(2);
    end

    % Step-function V(x) array and barrier spans
    xe_nm = res(ic).x_edges * 1e9;
    Vstep = res(ic).V;
    nN    = res(ic).N;
    xV    = zeros(1, 2*nN);  VV = zeros(1, 2*nN);
    for n = 1:nN
        xV(2*n-1) = xe_nm(n);    xV(2*n) = xe_nm(n+1);
        VV(2*n-1) = Vstep(n);    VV(2*n) = Vstep(n);
    end
    barrier_spans = zeros(0,3);
    in_b = false;  bl = 0;  bV = 0;
    for n = 1:nN
        if Vstep(n) > 0 && ~in_b
            bl = xe_nm(n);  bV = Vstep(n);  in_b = true;
        elseif Vstep(n) <= 0 && in_b
            barrier_spans(end+1,:) = [bl, xe_nm(n), bV]; 
            in_b = false;
        end
    end
    if in_b; barrier_spans(end+1,:) = [bl, xe_nm(end), bV]; end

    % --------------------------------------------------
    % ROW 1: Re{psi} / Im{psi} + V(x) right axis
    % --------------------------------------------------
    ax{1,ic} = axes(fig, 'Units','normalized', 'Position', pos{1,ic});
    hold(ax{1,ic},'on');  box(ax{1,ic},'on');

    psi_span = psi_ylim(2) - psi_ylim(1);
    V_top    = V_ylim(2);
    v2p = @(v) psi_ylim(1) + (v / V_top) * psi_span;

    draw_barrier_fills(ax{1,ic}, barrier_spans(:,1:2), v2p(0), ...
        arrayfun(v2p, barrier_spans(:,3)'), col_fill);
    plot(ax{1,ic}, xV, arrayfun(v2p, VV), '-', ...
        'Color',col_pot, 'LineWidth',max(LW-0.3,0.5));
    if ~isempty(E1_r)
        plot(ax{1,ic}, xlims, [v2p(E1_r) v2p(E1_r)], ':', ...
            'Color',S.grey, 'LineWidth',max(LW-0.3,0.5));
    end
    if ~isempty(E2_r)
        plot(ax{1,ic}, xlims, [v2p(E2_r) v2p(E2_r)], ':', ...
            'Color',S.grey, 'LineWidth',max(LW-0.3,0.5));
    end

    plot(ax{1,ic}, xnm, real(psi1_n), '-', 'Color',col_re, 'LineWidth',LW);
    plot(ax{1,ic}, xnm, imag(psi1_n), '-', 'Color',col_im, 'LineWidth',LW);
    if has_psi2
        plot(ax{1,ic}, xnm, real(psi2_n), '--', 'Color',col_re, 'LineWidth',LW);
        plot(ax{1,ic}, xnm, imag(psi2_n), '--', 'Color',col_im, 'LineWidth',LW);
    end

    text(ax{1,ic}, lpos.re(ic,1), lpos.re(ic,2), 'Re\{\psi\}', ...
        'Units','normalized', 'Color',col_re, 'FontSize',FS3, 'FontName',FN, ...
        'HorizontalAlignment','left', 'VerticalAlignment','bottom', 'Interpreter','tex');
    text(ax{1,ic}, lpos.im(ic,1), lpos.im(ic,2), 'Im\{\psi\}', ...
        'Units','normalized', 'Color',col_im, 'FontSize',FS3, 'FontName',FN, ...
        'HorizontalAlignment','left', 'VerticalAlignment','bottom', 'Interpreter','tex');

    xlim(ax{1,ic}, xlims);  ylim(ax{1,ic}, psi_ylim);
    ax{1,ic}.XTickLabel = {};
    ylabel(ax{1,ic}, '\psi (norm.)', 'FontSize',FS2, 'FontName',FN);

    % Right axis: V(x) tick labels
    axR{1,ic} = axes(fig, 'Units','normalized', 'Position', pos{1,ic}, ...
        'YAxisLocation','right', 'Color','none', 'XTick',[]);
    xlim(axR{1,ic}, xlims);  ylim(axR{1,ic}, V_ylim);
    axR{1,ic}.XAxis.Visible = 'off';
    axR{1,ic}.YColor = col_pot;
    vb_ticks = unique([0, barrier_spans(:,3)']);
    axR{1,ic}.YTick      = vb_ticks;
    axR{1,ic}.YTickLabel = arrayfun(@(v) sprintf('%.1f',v), vb_ticks, 'UniformOutput',false);
    ylabel(axR{1,ic}, '\itV\rm(\itx\rm) (eV)', 'FontSize',FS2, 'FontName',FN);

    % Compact combined E label
    if is_coal || isempty(E2_r)
        elbl = sprintf('\\itE\\rm_c=%.2f eV', E1_r);
    else
        elbl = sprintf('\\itE\\rm_1=%.2f, \\itE\\rm_2=%.2f eV', E1_r, E2_r);
    end
    text(axR{1,ic}, 0.50, 0.86, elbl, ...
        'Units','normalized', 'HorizontalAlignment','center', 'VerticalAlignment','top', ...
        'FontSize',FS3, 'FontName',FN, 'Color',S.grey, 'Interpreter','tex');

    % Panel label
    text(ax{1,ic}, 0.04, 0.96, panel_labels{1,ic}, ...
        'Units','normalized', 'FontSize',FS2, 'FontName',FN, ...
        'FontWeight','normal', 'HorizontalAlignment','left', 'VerticalAlignment','top');

    % --------------------------------------------------
    % ROW 2: |psi|^2 (black left axis) + phi (black right axis)
    % --------------------------------------------------
    ax{2,ic} = axes(fig, 'Units','normalized', 'Position', pos{2,ic});
    hold(ax{2,ic},'on');  box(ax{2,ic},'on');

    mag2_span = mag2_ylim(2) - mag2_ylim(1);
    v2p2 = @(v) mag2_ylim(1) + (v / V_top) * mag2_span;

    draw_barrier_fills(ax{2,ic}, barrier_spans(:,1:2), v2p2(0), ...
        arrayfun(v2p2, barrier_spans(:,3)'), col_fill);
    plot(ax{2,ic}, xV, arrayfun(v2p2, VV), '-', ...
        'Color',col_pot, 'LineWidth',max(LW-0.3,0.5));
    if ~isempty(E1_r)
        plot(ax{2,ic}, xlims, [v2p2(E1_r) v2p2(E1_r)], ':', ...
            'Color',S.grey, 'LineWidth',max(LW-0.3,0.5));
    end
    if ~isempty(E2_r)
        plot(ax{2,ic}, xlims, [v2p2(E2_r) v2p2(E2_r)], ':', ...
            'Color',S.grey, 'LineWidth',max(LW-0.3,0.5));
    end

    plot(ax{2,ic}, xnm, abs(psi1_n).^2, '-',  'Color',col_mag, 'LineWidth',LW);
    if has_psi2
        plot(ax{2,ic}, xnm, abs(psi2_n).^2, '--', 'Color',col_mag, 'LineWidth',LW);
    end

    text(ax{2,ic}, lpos.mag2(ic,1), lpos.mag2(ic,2), '|\psi|^2', ...
        'Units','normalized', 'Color',col_mag, 'FontSize',FS3, 'FontName',FN, ...
        'HorizontalAlignment','left', 'VerticalAlignment','bottom', 'Interpreter','tex');

    xlim(ax{2,ic}, xlims);  ylim(ax{2,ic}, mag2_ylim);
    ax{2,ic}.YColor = col_axB;              % black left axis
    xlabel(ax{2,ic}, 'Position, \itx\rm (nm)', 'FontSize',FS2, 'FontName',FN);
    ylabel(ax{2,ic}, '|\psi|^2 (norm.)', 'FontSize',FS2, 'FontName',FN, 'Color',col_axB);

    % Right axis: phi1 solid S.green + phi2 dashed S.green
    phi_lo = min(phi1_r);  phi_hi = max(phi1_r);
    if has_psi2
        phi_lo = min(phi_lo, min(phi2_r));
        phi_hi = max(phi_hi, max(phi2_r));
    end
    phi_rng = phi_hi - phi_lo;
    if phi_rng < 1e-6;  phi_rng = 1;  end
    phi_ylim_ic = [phi_lo - 0.12*phi_rng, phi_hi + 0.12*phi_rng];

    axR{2,ic} = axes(fig, 'Units','normalized', 'Position', pos{2,ic}, ...
        'YAxisLocation','right', 'Color','none', 'XTick',[]);
    hold(axR{2,ic},'on');
    plot(axR{2,ic}, xnm, phi1_r, '-',  'Color',col_phi, 'LineWidth',LW);
    if has_psi2
        plot(axR{2,ic}, xnm, phi2_r, '--', 'Color',col_phi, 'LineWidth',LW);
    end

    text(axR{2,ic}, lpos.phi(ic,1), lpos.phi(ic,2), '\phi(\itx\rm)', ...
        'Units','normalized', 'Color',col_phi, 'FontSize',FS3, 'FontName',FN, ...
        'HorizontalAlignment','left', 'VerticalAlignment','bottom', 'Interpreter','tex');

    xlim(axR{2,ic}, xlims);  ylim(axR{2,ic}, phi_ylim_ic);
    axR{2,ic}.XAxis.Visible = 'off';
    axR{2,ic}.YColor = col_axPh;            % black right axis
    ylabel(axR{2,ic}, '\phi(\itx\rm) (rad)', 'FontSize',FS2, 'FontName',FN, 'Color',col_axPh);

    % Panel label
    text(ax{2,ic}, 0.04, 0.96, panel_labels{2,ic}, ...
        'Units','normalized', 'FontSize',FS2, 'FontName',FN, ...
        'FontWeight','normal', 'HorizontalAlignment','left', 'VerticalAlignment','top');
end

% Column titles (slides 2x3)
for ic = 1:nCases
    title(ax{1,ic}, col_titles{ic}, ...
        'FontSize',FS2, 'FontWeight','normal', 'FontName',FN, 'Interpreter','latex');
end

end % slides branch

% ---------------------------------------------------------------------
% EXPORT AND CAPTION
% ---------------------------------------------------------------------
fname_base = sprintf('sym_3b_psi_series_Lb%.2f_Lw%.2f_Vb%.2f', ...
    Lb_out*1e9, Lw*1e9, Vb);
if slides
    base_name = [fname_base '_slides'];
else
    base_name = fname_base;
end

% Build caption with computed resonance energies
cap_lines = {base_name};
cap_lines{end+1} = sprintf(['Wavefunction structure at the lowest resonance pair ' ...
    'for the symmetric triple-barrier RTS ' ...
    '($L_{\\rm b} = %.2f$\\,nm, $L_{\\rm w} = %.2f$\\,nm, ' ...
    '$V_b = %.2f$\\,eV, $m^* = %.1f\\,m_0$) ' ...
    'at three central barrier thicknesses.'], Lb_out*1e9, Lw*1e9, Vb, meff);
for ic = 1:nCases
    ep = res(ic).E_pair;
    if numel(ep) == 1
        cap_lines{end+1} = sprintf('Case %d ($L_{\\rm b2} = %.2f$\\,nm): coalesced, $E_c = %.4f$\\,eV, $T(E_c) = %.4f$.', ...
            ic, Lb2_vals(ic)*1e9, ep(1), res(ic).T_pair(1));
    else
        cap_lines{end+1} = sprintf('Case %d ($L_{\\rm b2} = %.2f$\\,nm): $E_1 = %.4f$\\,eV, $E_2 = %.4f$\\,eV, $\\Delta E = %.4f$\\,eV.', ...
            ic, Lb2_vals(ic)*1e9, ep(1), ep(2), ep(2)-ep(1));
    end
end
cap_lines{end+1} = ['Each case shows Re$\\{\\psi\\}$ (blue) and Im$\\{\\psi\\}$ (red) ' ...
    'on panel col~1, and $|\\psi(x)|^2$ (purple) with accumulated phase $\\phi(x)$ ' ...
    '(green) on panel col~2. Solid lines: $\\psi_1$; dashed: $\\psi_2$. ' ...
    'Barrier regions shaded grey; $V(x)$ drawn as grey outline. ' ...
    'Figure generated by MATLAB script \\texttt{psi\\_series.m}.'];
cap_str = strjoin(cap_lines, ' ');

if doexport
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
    fprintf(fid, '%s\n', cap_str);
    fclose(fid);
    fprintf('Saved: %s\n', fullfile(out_fig, base_name));
end


% --- LOCAL HELPERS ---------------------------
function [N, dL, V] = build_grid(Lb1, Lb2, Lb3, Lw1, Lw2, Vb, lead_L, lead_R)
    seg     = 20;
    regions = {lead_L,0; Lb1,Vb; Lw1,0; Lb2,Vb; Lw2,0; Lb3,Vb; lead_R,0};
    nReg    = size(regions,1);
    N       = nReg * seg;
    dL      = zeros(1,N);
    V       = zeros(1,N);
    for r = 1:nReg
        idx     = (r-1)*seg + (1:seg);
        dL(idx) = regions{r,1} / seg;
        V(idx)  = regions{r,2};
    end
end

function k = compute_k(E_val, V, N, m, echarge, hbar)
    k = zeros(1,N);
    for i = 1:N
        if E_val >= V(i)
            k(i) =  sqrt(2*echarge*m*(E_val - V(i))) / hbar;
        else
            k(i) = -1i*sqrt(2*echarge*m*(V(i) - E_val)) / hbar;
        end
    end
end

function T = calc_T(E_val, V, dL, N, m, echarge, hbar)
    k    = compute_k(E_val, V, N, m, echarge, hbar);
    bigP = eye(2);
    for n = 1:(N-1)
        bigP = bigP * tmat(k(n), k(n+1), dL(n));
    end
    T = abs(1/bigP(1,1))^2;
end

function p = tmat(kn, kn1, dl)
    r  = kn1 / kn;
    ec = exp(-1i*kn*dl);
    ed = exp( 1i*kn*dl);
    p  = 0.5 * [(1+r)*ec, (1-r)*ec; (1-r)*ed, (1+r)*ed];
end

function psi = local_compute_psi(E_probe, V, dL, N, x_seg, x_dense, m, echarge, hbar)
% Propagate a forward-incident plane wave through the structure at energy
% E_probe, using the same tmat-product convention as calc_T.  Returns psi
% sampled on x_dense.
    k = compute_k(E_probe, V, N, m, echarge, hbar);
    bigP = eye(2);
    for n = 1:(N-1)
        bigP = bigP * tmat(k(n), k(n+1), dL(n));
    end
    B_refl = bigP(2,1) / bigP(1,1);
    C_amp = zeros(1,N);  D_amp = zeros(1,N);
    C_amp(1) = 1;  D_amp(1) = B_refl;
    for n = 1:(N-1)
        CD = tmat(k(n), k(n+1), dL(n)) \ [C_amp(n); D_amp(n)];
        C_amp(n+1) = CD(1);
        D_amp(n+1) = CD(2);
    end
    nPts = numel(x_dense);
    psi  = zeros(1, nPts);
    for ip = 1:nPts
        x   = x_dense(ip);
        seg = N;
        for s = 1:(N-1)
            if x <= x_seg(s+1);  seg = s;  break;  end
        end
        x0s     = x_seg(seg);
        psi(ip) = C_amp(seg)*exp( 1i*k(seg)*(x-x0s)) + ...
                  D_amp(seg)*exp(-1i*k(seg)*(x-x0s));
    end
end

function n_inc = psi_lead_norm(psi_dense, x_seg, lead_L)
% Incident-amplitude normaliser: RMS of psi over the inner 50% of the
% left lead.  Dividing psi by n_inc sets the spatial mean of |psi|^2
% there to 1, consistent with a unit-amplitude incident plane wave.
    nPts   = numel(psi_dense);
    x_full = linspace(x_seg(1), x_seg(end), nPts);
    mask = x_full >= (x_seg(1) + 0.25*lead_L) & x_full <= (x_seg(1) + 0.75*lead_L);
    if sum(mask) < 4
        mask = x_full < (x_seg(1) + lead_L);
    end
    n_inc = sqrt(mean(abs(psi_dense(mask)).^2));
    if n_inc < 1e-30;  n_inc = 1;  end
end

function draw_barrier_fills(ax, spans, y_lo, y_hi_vec, fc)
% Shade barrier regions on axis ax with light grey fill.
%   spans    : Nx2 matrix of [x_left, x_right] in nm.
%   y_lo     : scalar bottom of fill in data coords.
%   y_hi_vec : scalar or 1xN vector — top of each barrier fill.
%   fc       : face colour (RGB triplet).
    if isscalar(y_hi_vec)
        y_hi_vec = repmat(y_hi_vec, size(spans,1), 1);
    end
    for ib = 1:size(spans,1)
        xl = spans(ib,1);  xr = spans(ib,2);  yh = y_hi_vec(ib);
        patch(ax, [xl xr xr xl], [y_lo y_lo yh yh], fc, ...
            'EdgeColor','none', 'FaceAlpha',0.35, 'HandleVisibility','off');
    end
end