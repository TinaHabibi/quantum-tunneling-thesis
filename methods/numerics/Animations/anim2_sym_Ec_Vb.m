% anim2_sym_Ec_Vb.m
% Sweep Lb2 through coalescence then continue past it. The narrative
% on the T panel reads "Coalescence" while T near unity, then switches
% to "Transmission drops" once T at the locked Ec falls below the
% restoration threshold.
%
% Panels:
%   (a) Re{psi} / Im{psi}
%   (b) |psi|^2  (with optional phi overlay on right axis)
%   (c) T(E)
%
% Output: anim2_sym_Ec_Vb.mp4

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
    S.green   = [0.1  0.9  0.4 ]; S.lgreen  = [0.5  1.0  0.6 ];
    S.purple  = [0.4  0.0  0.8 ]; S.lpurple = [0.7  0.5  1.0 ];
    S.magenta = [0.9  0.0  0.5 ]; S.grey    = [0.5  0.5  0.6 ];
    S.llgrey  = [0.92 0.92 0.95]; S.lgrey   = [0.72 0.72 0.8 ];
    S.dgrey   = [0.28 0.28 0.35];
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

LW = S.lineWidth;
FN = S.fontName;

% --- Output directories --------------------------------------------------
out_anim = fullfile(pwd, 'Animations');
if ~exist(out_anim, 'dir'); mkdir(out_anim); end

% Font sizes (unified hierarchy)
FS_n    = 18;   % axes / ticks / axis labels
FS_par  = 16;   % header param text
FS_stmt = 20;   % header title
FS_lbl  = 15;   % E/T labels, panel letters, legends
FS_text = 18;   % statement text on T panel

% --- USER OPTIONS ----------------------------
run_mode    = 'final';    % 'test' or 'final'
save_video  = true;
fig_visible = 'on';      % 'on' or 'off'
show_phi    = 0;         % 1 = plot phi(x) on right axis of |psi|^2 panel; 0 = omit phi entirely

% text appears later only when coalesced and T(Ec) high enough
T_restore_thresh = 0.90;

% Resonance tracking — energy-based, not T-based
E_track_win    = [0.88, 1.05]; % eV — only track resonances in this window
coal_dE_thresh = 0.004;        % eV — declare coalesced when E2-E1 < this
max_dEc_step   = 0.004;        % eV — max Ec drift per frame after coalescence
% track_window is set automatically from Lb2 step size after mode block

E1_prev = [];   % tracked lower resonance (previous frame)
E2_prev = [];   % tracked upper resonance (previous frame)

% E/T label y positions (normalized axes coords, panel c)
lbl_y_E1 = 0.06;   lbl_y_T1 = 0.06;   % E1 / T(E1) row
lbl_y_E2 = 0.16;   lbl_y_T2 = 0.16;   % E2 / T(E2) row
lbl_x_E  = 0.05;   lbl_x_T  = 0.55;   % x positions

% panel label positions (manual, normalized in each axis)
panelA_xy = [0.03 0.97];
panelB_xy = [0.03 0.97];
panelC_xy = [0.03 0.97];

% Header positions (normalized in header axis with YLim=[-0.3, 1])
hdr_title = [0.00, 0.80];   % title (top of header band)
hdr_par   = [0.00, 0.10];   % param line

% ---------------------------------------------------------------------
% MODE
% ---------------------------------------------------------------------
switch lower(run_mode)
    case 'test'
        np_pre     = 3;
        nF_lb2     = 8;
        np_pause_c = 12;     % coalescence pause (long — main visual moment)
        np_end     = 3;
        anim_fps   = 8;
        nE         = 1500;
        nPsi       = 400;
        out_name   = fullfile(out_anim,'anim2_sym_Ec_Vb_TEST.avi');
        mp4_name   = fullfile(out_anim,'anim2_sym_Ec_Vb_TEST.mp4');

    case 'final'
        np_pre     = 26;
        nF_lb2     = 72;
        np_pause_c = 80;     % coalescence pause (long — main visual moment)
        np_end     = 50;
        anim_fps   = 12;
        nE         = 8000;
        nPsi       = 1500;
        out_name   = fullfile(out_anim,'anim2_sym_Ec_Vb.avi');
        mp4_name   = fullfile(out_anim,'anim2_sym_Ec_Vb.mp4');

    otherwise
        error('run_mode must be ''test'' or ''final''.');
end


% --- PHYSICAL CONSTANTS ----------------------
hbar     = 1.0545715e-34;
echarge  = 1.6021764e-19;
m0       = 9.109382e-31;
m        = 1.0*m0;

V0       = 1.00;
Vw0      = 0.00;
Vw1      = 0.00;
Vw2      = 0.00;

lead_L   = 1.10e-9;
lead_R   = 1.10e-9;

Emax         = 1.40;
E_plot_win   = [0.85 1.10];
V_ylim_shared = [0 1.60];

% EXACT psi_trans(3) REGIME, but animate Lb2
% ------------------------------------------------
% Working file had:
%   Lb1 = 1.1000 nm
%   Lb2 = 4.3000 nm
%   Lb3 = 0.7800 nm
%   Lw1 = 0.0460 nm
%   Lw2 = 0.0460 nm (pre-coalesced)
%   Lw2 = 0.0600 nm (coalesced comparison)
%   Vb1 = Vb2 = Vb3 = 1.000 eV
%
% Here we keep Lw2 fixed and animate Lb2.
Lb1_fix = 0.75e-9;
Lb3_fix = 0.75e-9;
Lw1_fix = 0.065e-9;
Lw2_fix = 0.065e-9;
Vb1_fix = 1.000;
Vb2_fix = 1.000;
Vb3_fix = 1.000;

Lb2_start = 2.20e-9;
Lb2_coal  = 2.95e-9;     % first stop — pause here (coalescence point)
Lb2_end   = 3.80e-9;     % final stop — "Transmission drops" reaches its endpoint

% Auto-scale track_window to frame density of the first sweep leg
% (coalescence is detected during this leg; post-coalescence the
% max_dEc_step cap takes over).
Lb2_step_nm  = (Lb2_coal - Lb2_start)*1e9 / max(nF_lb2-1, 1);
track_window = max(0.006, 3 * Lb2_step_nm * 0.008);

% FRAME SCHEDULE
%   1. pre-pause at Lb2_start
%   2. sweep Lb2_start  → Lb2_coal
%   3. pause at Lb2_coal           (let the coalescence settle on screen)
%   4. sweep Lb2_coal   → Lb2_end  (transmission drops over this leg)
%   5. final hold at Lb2_end
push_frame = @(Lb2) struct( ...
    'Lb1',Lb1_fix,'Lb2',Lb2,'Lb3',Lb3_fix, ...
    'Lw1',Lw1_fix,'Lw2',Lw2_fix, ...
    'Vb1',Vb1_fix,'Vb2',Vb2_fix,'Vb3',Vb3_fix);

smooth = @(t) t.^2 .* (3 - 2.*t);

% Frame counts for the second sweep leg are scaled from the first leg
% by the ratio of the two Lb2 spans, so the visual sweep speed stays even.
frac_drop = (Lb2_end - Lb2_coal) / (Lb2_coal - Lb2_start);
nF_lb2_2  = max(round(nF_lb2 * frac_drop), 1);

frames_p = {};

% 1. pre-pause at start
for kk = 1:np_pre
    frames_p{end+1} = push_frame(Lb2_start);
end

% 2. first sweep leg: Lb2_start → Lb2_coal
t_lin = linspace(0,1,nF_lb2);
for kk = 1:nF_lb2
    t = smooth(t_lin(kk));
    frames_p{end+1} = push_frame(Lb2_start + t*(Lb2_coal - Lb2_start));
end

% 3. pause at coalescence point
for kk = 1:np_pause_c
    frames_p{end+1} = push_frame(Lb2_coal);
end

% 4. second sweep leg: Lb2_coal → Lb2_end
t_lin2 = linspace(0,1,nF_lb2_2);
for kk = 1:nF_lb2_2
    t = smooth(t_lin2(kk));
    frames_p{end+1} = push_frame(Lb2_coal + t*(Lb2_end - Lb2_coal));
end

% 5. final hold at end
for kk = 1:np_end
    frames_p{end+1} = frames_p{end};
end

nFrames = numel(frames_p);

% ---------------------------------------------------------------------
% PRECOMPUTE PHYSICS
% ---------------------------------------------------------------------
fprintf('Pre-computing %d frames...\n', nFrames);

frames = struct([]);


for iF = 1:nFrames
    fp = frames_p{iF};

    [N,dL,V] = build_grid(3, ...
        fp.Lb1,fp.Lb2,fp.Lb3,fp.Lw1,fp.Lw2, ...
        fp.Vb1,fp.Vb2,fp.Vb3, Vw0,Vw1,Vw2, lead_L,lead_R);

    x_seg = [0 cumsum(dL)];
    E_arr = linspace(0.01,Emax,nE);
    T_arr = zeros(1,nE);

    for iE = 1:nE
        T_arr(iE) = calc_T(E_arr(iE),V,dL,N,m,echarge,hbar);
    end

    % ------------------------------------------------------------
    % Resonance tracking — energy-proximity based, not T-based.
    %
    % 1. Find ALL local maxima of T(E) — no height threshold.
    % 2. Keep only those inside E_track_win.
    % 3. Match to previous E1/E2 by nearest-neighbour within
    %    track_window. This makes tracking independent of T value.
    % 4. Declare coalescence when tracked E2-E1 < coal_dE_thresh.
    % ------------------------------------------------------------

    % All local maxima (no T threshold)
    locs_all = find(T_arr(2:end-1) > T_arr(1:end-2) & ...
                    T_arr(2:end-1) > T_arr(3:end)) + 1;
    E_all = E_arr(locs_all);
    E_all = E_all(E_all >= E_track_win(1) & E_all <= E_track_win(2));

    if isempty(E1_prev)
        % First frame: seed from the two lowest-energy peaks in window
        if numel(E_all) >= 2
            E1_new = E_all(1);  E2_new = E_all(2);
        elseif numel(E_all) == 1
            E1_new = E_all(1);  E2_new = [];
        else
            E1_new = [];        E2_new = [];
        end
    else
        % Track E1: nearest peak within track_window
        % Monotonicity: reject candidates that move E1 upward by more
        % than track_window (resonances converge, they don't diverge).
        E1_new = E1_prev;   % default: hold
        if ~isempty(E_all)
            dists = abs(E_all - E1_prev);
            [d1, i1] = min(dists);
            cand = E_all(i1);
            if d1 <= track_window && (cand <= E1_prev + track_window)
                E1_new = cand;
            end
        end

        % Track E2: nearest peak above E1_new, within track_window of E2_prev
        E2_new = [];
        if ~isempty(E2_prev)
            E_above = E_all(E_all > E1_new + coal_dE_thresh);
            if ~isempty(E_above)
                dists2 = abs(E_above - E2_prev);
                [d2, i2] = min(dists2);
                if d2 <= track_window
                    E2_new = E_above(i2);
                end
                % If candidate moved upward a lot, it's probably a different
                % peak — drop it rather than follow it
                if ~isempty(E2_new) && (E2_new - E2_prev) > track_window
                    E2_new = [];
                end
            end
        end
    end

    % Coalescence: E2 lost or dE < threshold
    if isempty(E2_new) || (~isempty(E1_new) && ~isempty(E2_new) && ...
            (E2_new - E1_new) < coal_dE_thresh)
        is_coal = ~isempty(E1_new);
        if is_coal
            % Cap step size post-coalescence
            if ~exist('coal_frame_idx','var')
                E_pair = E1_new;
            else
                step = E1_new - E1_prev;
                E_pair = E1_prev + sign(step)*min(abs(step), max_dEc_step);
            end
        else
            E_pair = [];
        end
    else
        E_pair  = [E1_new, E2_new];
        is_coal = false;
    end

    % Update trackers
    if numel(E_pair) >= 1; E1_prev = E_pair(1); end
    if numel(E_pair) >= 2; E2_prev = E_pair(2); else; E2_prev = []; end

    % Lock coal_frame_idx the first time coalescence is detected
    if is_coal && ~exist('coal_frame_idx','var')
        coal_frame_idx = iF;
    end

    if isempty(E_pair)
        E_probe = V0 - 5e-4;
    else
        E_probe = E_pair(1);
    end

    psi1 = compute_psi(E_probe,V,dL,N,x_seg,nPsi,m,echarge,hbar);

    % Once coalesced, drop psi2 — only track Ec
    if ~is_coal && numel(E_pair) >= 2
        psi2 = compute_psi(E_pair(2),V,dL,N,x_seg,nPsi,m,echarge,hbar);
    else
        psi2 = zeros(1,nPsi);
    end

    % Store raw (unnormalized) — global normalization applied after loop

    x_nm = linspace(0,x_seg(end)*1e9,nPsi);
    x_mid = 0.5*(x_nm(1)+x_nm(end));
    x_nm = x_nm - x_mid;
    x_edges_nm = x_seg*1e9 - x_mid;

    fprintf('frame %d: nPeaks=%d, E_pair = ', iF, numel(E_pair));
    fprintf('%.3f ', E_pair);
    fprintf('\n');

    frames(iF).Lb1 = fp.Lb1;  frames(iF).Lb2 = fp.Lb2;  frames(iF).Lb3 = fp.Lb3;
    frames(iF).Lw1 = fp.Lw1;  frames(iF).Lw2 = fp.Lw2;
    frames(iF).Vb1 = fp.Vb1;  frames(iF).Vb2 = fp.Vb2;  frames(iF).Vb3 = fp.Vb3;

    frames(iF).N   = N;
    frames(iF).dL  = dL;
    frames(iF).V   = V;
    frames(iF).x_seg = x_seg;
    frames(iF).x_nm = x_nm;
    frames(iF).x_edges_nm = x_edges_nm;

    frames(iF).E_arr = E_arr;
    frames(iF).T_arr = T_arr;
    frames(iF).E_pair = E_pair;
    frames(iF).is_coal = is_coal;

    frames(iF).psi1 = psi1;
    frames(iF).psi2 = psi2;
end

if ~exist('coal_frame_idx','var'); coal_frame_idx = nFrames + 1; end
fprintf('Coalescence first at frame %d/%d\n', coal_frame_idx, nFrames);

% NORMALIZE — incident amplitude = 1.
% Normalize by sqrt(2) * RMS in the far-left 10% of the left lead.
% That region has negligible reflected wave, so RMS ~ 1/sqrt(2).
% This gives a fixed scale independent of T (no wobble as T->1).
for iF = 1:nFrames
    if ~isempty(frames(iF).psi1)
        n1 = psi_inc_norm(frames(iF).psi1, frames(iF).x_seg, lead_L);
        frames(iF).psi1 = frames(iF).psi1 / max(n1, 1e-30);
    end
    if ~isempty(frames(iF).psi2) && any(frames(iF).psi2 ~= 0)
        n2 = psi_inc_norm(frames(iF).psi2, frames(iF).x_seg, lead_L);
        frames(iF).psi2 = frames(iF).psi2 / max(n2, 1e-30);
    end
end

% ---------------------------------------------------------------------
% GLOBAL AXIS LIMITS
% ---------------------------------------------------------------------
psi_pk = 0;
mag2_pk = 0;
phi_lo = Inf;
phi_hi = -Inf;

for iF = 1:nFrames
    psi_pk  = max(psi_pk, max(abs(frames(iF).psi1)));
    mag2_pk = max(mag2_pk, max(abs(frames(iF).psi1).^2));
    phi1 = unwrap(angle(frames(iF).psi1));
    phi_lo = min(phi_lo,min(phi1));
    phi_hi = max(phi_hi,max(phi1));

    if any(frames(iF).psi2 ~= 0)
        psi_pk  = max(psi_pk, max(abs(frames(iF).psi2)));
        mag2_pk = max(mag2_pk, max(abs(frames(iF).psi2).^2));
        phi2 = unwrap(angle(frames(iF).psi2));
        phi_lo = min(phi_lo,min(phi2));
        phi_hi = max(phi_hi,max(phi2));
    end
end

if ~isfinite(psi_pk) || psi_pk <= 0, psi_pk = 1; end
if ~isfinite(mag2_pk) || mag2_pk <= 0, mag2_pk = 1; end
if ~isfinite(phi_lo) || ~isfinite(phi_hi) || phi_hi <= phi_lo
    phi_lo = -1; phi_hi = 1;
end

psi_ylim   = [-1.30*psi_pk,  1.30*psi_pk];
frac_psi   = (1 - psi_ylim(1)) / (psi_ylim(2) - psi_ylim(1));
V_ylim_a   = [0, V0 / frac_psi];          % panel (a) right axis
psi2_top   = mag2_pk * 1.15;
psi2_ylim  = [0, psi2_top];
V_ylim_b   = [0, V0 * psi2_top / mag2_pk]; % panel (b) right axis
phi_rng    = max(phi_hi - phi_lo,1e-6);
phi_ylim   = [phi_lo - 0.12*phi_rng, phi_hi + 0.12*phi_rng];

% Precomputed fixed ticks (never change between frames)
psi_ticks  = unique(round(linspace(psi_ylim(1),  psi_ylim(2),  5), 1));
psi2_ticks = unique([1, round(mag2_pk, 1)]);
psi2_ticks = psi2_ticks(psi2_ticks > 0 & psi2_ticks <= psi2_top);

% ---------------------------------------------------------------------
% LAYOUT
% ---------------------------------------------------------------------
% Unified panel dimensions (matches anim3)
hdr_h_in  = 0.85;
gap_h_in  = 0.18;
sp_W      = 3.00;
sp_H      = 2.90;
sp_gap    = 1.80;
left_in   = 1.10;
right_in  = 1.10;
bot_in    = 0.90;
top_in    = hdr_h_in + gap_h_in + 0.20;

fig_W = left_in + 3*sp_W + 2*sp_gap + right_in;
fig_H = bot_in + sp_H + top_in;

pw   = sp_W   / fig_W;
ph   = sp_H   / fig_H;
gp   = sp_gap / fig_W;
x0   = left_in / fig_W;
y0   = bot_in  / fig_H;

pos = cell(1,3);
for k = 1:3
    pos{k} = [x0 + (k-1)*(pw+gp), y0, pw, ph];
end

hdr_y = (bot_in + sp_H + gap_h_in) / fig_H;
hdr_h = hdr_h_in / fig_H;
% Header axis spans exactly the leftmost-axis to rightmost-axis range,
% so right-aligned text lines up with the right edge of the last panel.
hdr_w   = 3*pw + 2*gp;
hdr_pos = [x0, hdr_y, hdr_w, hdr_h];

% ---------------------------------------------------------------------
% FIGURE + VIDEO
% ---------------------------------------------------------------------
fig = figure( ...
    'Color','w', ...
    'Units','inches', ...
    'Position',[2 2 fig_W fig_H], ...
    'Resize','off', ...
    'Visible',fig_visible);
drawnow;

% Lock to even pixel dimensions for H.264 encoder
fig.Units = 'pixels';
fig_px = round(fig.Position(3:4));
fig_px(1) = fig_px(1) - mod(fig_px(1),2);
fig_px(2) = fig_px(2) - mod(fig_px(2),2);
fig.Position = [fig.Position(1), fig.Position(2), fig_px(1), fig_px(2)];
fig.Units = 'inches';
drawnow;

axHdr = axes(fig, ...
    'Units','normalized', ...
    'Position',hdr_pos, ...
    'Visible','off', ...
    'XTick',[], ...
    'YTick',[], ...
    'Color','none', ...
    'XLim',[0 1], ...
    'YLim',[-0.3 1]);
drawnow;

vobj   = [];
ref_sz = [];
if save_video
    fprintf('Writing mp4: %s\n', out_name);
end

% --- RENDER LOOP -----------------------------
for iF = 1:nFrames
    fr = frames(iF);

    % Clear figure, recreate header axis, re-lock pixel size
    clf(fig);
    fig.Color = 'w';
    fig.Units = 'pixels';
    fig.Position(3:4) = fig_px;
    fig.Units = 'inches';
    axHdr = axes(fig, ...
        'Units','normalized', ...
        'Position',hdr_pos, ...
        'Visible','off', ...
        'XTick',[], ...
        'YTick',[], ...
        'Color','none', ...
        'XLim',[0 1], ...
        'YLim',[-0.3 1]);

    E_pair  = fr.E_pair;
    % Frame-index coalescence: once triggered, never reverts (matches psi_at_V0)
    is_coal  = (iF >= coal_frame_idx);
    if is_coal && numel(E_pair) >= 2; E_pair = E_pair(1); end
    has_pair = (~is_coal) && numel(E_pair) >= 2;

    if isempty(E_pair)
        E1 = []; E2 = [];
    elseif is_coal || numel(E_pair) < 2
        E1 = E_pair(1); E2 = [];
    else
        E1 = E_pair(1); E2 = E_pair(2);
    end
    has_pair = ~is_coal && ~isempty(E2);  % recompute after E2 assignment
    E1_plot = E1; if isempty(E1_plot); E1_plot = mean(E_plot_win); end

    % ------------------------------------------------------------
    % Build V(x) step profile + barrier spans
    % ------------------------------------------------------------
    x_en = fr.x_edges_nm;
    Nv   = fr.N;

    xV = zeros(1,2*Nv);
    VV = zeros(1,2*Nv);
    for n = 1:Nv
        xV(2*n-1) = x_en(n);
        xV(2*n)   = x_en(n+1);
        VV(2*n-1) = fr.V(n);
        VV(2*n)   = fr.V(n);
    end

    xlims = [fr.x_nm(1), fr.x_nm(end)];

    bspans = zeros(0,3);
    in_b = false;
    bl = 0;
    for n = 1:Nv
        if fr.V(n) > 0 && ~in_b
            bl = x_en(n);
            in_b = true;
        elseif fr.V(n) <= 0 && in_b
            bspans(end+1,:) = [bl, x_en(n), fr.V(n-1)];
            in_b = false;
        end
    end
    if in_b
        bspans(end+1,:) = [bl, x_en(end), fr.V(end)];
    end

    if isempty(bspans)
        vb_tks = 0;
    else
        vb_tks = unique([0, bspans(:,3)']);
    end

    x_ticks = unique([-3 -2 -1 0 1 2 3]);
    x_ticks = x_ticks(x_ticks >= xlims(1) & x_ticks <= xlims(2));

    % ============================================================
    % (a) Re/Im psi
    % ============================================================
    v2p = @(v) psi_ylim(1) + (v/V_ylim_shared(2))*(psi_ylim(2)-psi_ylim(1));

    axA = axes(fig,'Units','normalized','Position',pos{1});
    hold(axA,'on'); box(axA,'on');

    if ~isempty(bspans)
        draw_barrier_fills(axA,bspans(:,1:2),v2p(0),arrayfun(v2p,bspans(:,3)'),S.llgrey);
    end
    plot(axA,xV,arrayfun(v2p,VV),'-','Color',S.grey,'LineWidth',max(LW-0.3,0.5));

    if ~isempty(E1)
        plot(axA,xlims,[v2p(E1) v2p(E1)],':','Color',S.grey,'LineWidth',LW-0.1);
    end
    if ~isempty(E2)
        plot(axA,xlims,[v2p(E2) v2p(E2)],':','Color',S.grey,'LineWidth',LW-0.1);
    end

    h1re = plot(axA,fr.x_nm,real(fr.psi1),'-','Color',S.blue,'LineWidth',LW);
    h1im = plot(axA,fr.x_nm,imag(fr.psi1),'-','Color',S.red,'LineWidth',LW);

    if has_pair
        h2re = plot(axA,fr.x_nm,real(fr.psi2),'--','Color',S.blue,'LineWidth',LW);
        h2im = plot(axA,fr.x_nm,imag(fr.psi2),'--','Color',S.red,'LineWidth',LW);
        legend(axA,[h1re,h2re,h1im,h2im], ...
            '\Re\{\psi_1\}','\Re\{\psi_2\}','\Im\{\psi_1\}','\Im\{\psi_2\}', ...
            'Location','northeast','NumColumns',2, ...
            'FontSize',FS_lbl,'FontName',FN,'Box','off');
    else
        if is_coal
            legend(axA,[h1re,h1im],'\Re\{\psi_c\}','\Im\{\psi_c\}', ...
                'Location','northeast','NumColumns',2, ...
                'FontSize',FS_lbl,'FontName',FN,'Box','off');
        else
            legend(axA,[h1re,h1im],'\Re\{\psi_1\}','\Im\{\psi_1\}', ...
                'Location','northeast','NumColumns',2, ...
                'FontSize',FS_lbl,'FontName',FN,'Box','off');
        end
    end

    xlim(axA,xlims);
    ylim(axA,psi_ylim);
    axA.XTick = x_ticks;
    axA.YTick = psi_ticks;
    axA.YTickLabel = arrayfun(@(v)sprintf('%d',round(v)),psi_ticks,'UniformOutput',false);
    axA.FontSize = FS_n;
    axA.FontName = FN;
    xlabel(axA,'Position, \itx\rm (nm)','FontSize',FS_n,'FontName',FN);
    ylabel(axA,'\Re\{\psi\}, \Im\{\psi\} (norm.)','FontSize',FS_n,'FontName',FN);

    axAR = axes(fig, ...
        'Units','normalized', ...
        'Position',pos{1}, ...
        'YAxisLocation','right', ...
        'Color','none', ...
        'XTick',[]);
    xlim(axAR,xlims);
    ylim(axAR,V_ylim_shared);
    axAR.YColor = S.grey;
    axAR.YTick = [0, V0];
    axAR.YTickLabel = {'0','1.0'};
    axAR.FontSize = FS_n;
    axAR.FontName = FN;
    axAR.XAxis.Visible = 'off';
    ylabel(axAR,'\itV\rm(\itx\rm) (eV)','FontSize',FS_n,'FontName',FN);

    text(axA,panelA_xy(1),panelA_xy(2),'(a)', ...
        'Units','normalized','HorizontalAlignment','left','VerticalAlignment','top', ...
        'FontSize',FS_lbl,'FontName',FN);

    % ============================================================
    % (b) |psi|^2 + phi
    % ============================================================
    v2p2 = @(v) psi2_ylim(1) + (v/V_ylim_shared(2))*(psi2_ylim(2)-psi2_ylim(1));

    axB = axes(fig,'Units','normalized','Position',pos{2});
    hold(axB,'on'); box(axB,'on');

    if ~isempty(bspans)
        draw_barrier_fills(axB,bspans(:,1:2),v2p2(0),arrayfun(v2p2,bspans(:,3)'),S.llgrey);
    end
    plot(axB,xV,arrayfun(v2p2,VV),'-','Color',S.grey,'LineWidth',max(LW-0.3,0.5));

    if ~isempty(E1)
        plot(axB,xlims,[v2p2(E1) v2p2(E1)],':','Color',S.grey,'LineWidth',LW-0.1);
    end
    if ~isempty(E2)
        plot(axB,xlims,[v2p2(E2) v2p2(E2)],':','Color',S.grey,'LineWidth',LW-0.1);
    end

    hb1 = plot(axB,fr.x_nm,abs(fr.psi1).^2,'-','Color',S.purple,'LineWidth',LW);
    if has_pair
        hb2 = plot(axB,fr.x_nm,abs(fr.psi2).^2,'--','Color',S.lpurple,'LineWidth',LW);
    else
        hb2 = [];
    end

    xlim(axB,xlims);
    ylim(axB,psi2_ylim);
    axB.XTick = x_ticks;
    axB.YTick = psi2_ticks;
    axB.YTickLabel = arrayfun(@(v)sprintf('%d',round(v)),psi2_ticks,'UniformOutput',false);
    axB.FontSize = FS_n;
    axB.FontName = FN;
    xlabel(axB,'Position, \itx\rm (nm)','FontSize',FS_n,'FontName',FN);
    ylabel(axB,'|\psi|^2 (norm.)','FontSize',FS_n,'FontName',FN);

    % Right axis on panel (b): grey V(x) ticks/label when phi is off,
    % phi(x) when show_phi=1.
    axBR = axes(fig, ...
        'Units','normalized', ...
        'Position',pos{2}, ...
        'YAxisLocation','right', ...
        'Color','none', ...
        'XTick',[]);
    hold(axBR,'on');

    hphi1 = []; hphi2 = [];
    if show_phi
        hphi1 = plot(axBR,fr.x_nm,unwrap(angle(fr.psi1)),'-','Color',S.green,'LineWidth',LW);
        if has_pair
            hphi2 = plot(axBR,fr.x_nm,unwrap(angle(fr.psi2)),'--','Color',S.lgreen,'LineWidth',LW);
        end
        xlim(axBR,xlims);
        ylim(axBR,phi_ylim);
        axBR.YColor = [0 0 0];
        axBR.FontSize = FS_n;
        axBR.FontName = FN;
        axBR.XAxis.Visible = 'off';
        ylabel(axBR,'\phi(\itx\rm) (rad)','FontSize',FS_n,'FontName',FN);
    else
        xlim(axBR,xlims);
        ylim(axBR,V_ylim_shared);
        axBR.YColor = S.grey;
        axBR.YTick = [0, V0];
        axBR.YTickLabel = {'0','1.0'};
        axBR.FontSize = FS_n;
        axBR.FontName = FN;
        axBR.XAxis.Visible = 'off';
        ylabel(axBR,'\itV\rm(\itx\rm) (eV)','FontSize',FS_n,'FontName',FN);
    end

    % Legend: include phi only if plotted; right-align (NE) when phi off,
    % keep North alignment when phi is shown so the 4-entry legend is centered.
    if show_phi
        if has_pair
            legend(axB,[hb1,hb2,hphi1,hphi2],'|\psi_1|^2','|\psi_2|^2','\phi_1','\phi_2', ...
                'Location','northeast','NumColumns',2, ...
                'FontSize',FS_lbl,'FontName',FN,'Box','off');
        else
            legend(axB,[hb1,hphi1],'|\psi_1|^2','\phi_1', ...
                'Location','northeast','NumColumns',2, ...
                'FontSize',FS_lbl,'FontName',FN,'Box','off');
        end
    else
        if has_pair
            legend(axB,[hb1,hb2],'|\psi_1|^2','|\psi_2|^2', ...
                'Location','northeast','NumColumns',2, ...
                'FontSize',FS_lbl,'FontName',FN,'Box','off');
        else
            legend(axB,hb1,'|\psi_1|^2', ...
                'Location','northeast', ...
                'FontSize',FS_lbl,'FontName',FN,'Box','off');
        end
    end

    text(axB,panelB_xy(1),panelB_xy(2),'(b)', ...
        'Units','normalized','HorizontalAlignment','left','VerticalAlignment','top', ...
        'FontSize',FS_lbl,'FontName',FN);

    % ============================================================
    % (c) T(E)
    % ============================================================
    axC = axes(fig,'Units','normalized','Position',pos{3});
    hold(axC,'on'); box(axC,'on');

    plot(axC,fr.T_arr,fr.E_arr,'-','Color','k','LineWidth',LW);

    T1 = [];

    if ~isempty(E1)
        plot(axC,[0 1],[E1 E1],':','Color',S.grey,'LineWidth',LW-0.1,'HandleVisibility','off');
        if is_coal
            txt1 = sprintf('\\itE\\rm_c = %.2f eV',E1);
        else
            txt1 = sprintf('\\itE\\rm_1 = %.2f eV',E1);
        end
        text(axC,lbl_x_E,lbl_y_E1,txt1,'Units','normalized', ...
            'HorizontalAlignment','left','VerticalAlignment','bottom', ...
            'FontSize',FS_lbl,'FontName',FN);
        T1 = calc_T(E1,fr.V,fr.dL,fr.N,m,echarge,hbar);
        if is_coal
            t1_str = sprintf('\\itT\\rm(\\itE\\rm_c) = %.2f',T1);
        else
            t1_str = sprintf('\\itT\\rm(\\itE\\rm_1) = %.2f',T1);
        end
        text(axC,lbl_x_T,lbl_y_T1,t1_str,'Units','normalized', ...
            'HorizontalAlignment','left','VerticalAlignment','bottom', ...
            'FontSize',FS_lbl,'FontName',FN);
    end

    if ~isempty(E2)
        plot(axC,[0 1],[E2 E2],':','Color',S.grey,'LineWidth',LW-0.1,'HandleVisibility','off');
        txt2 = sprintf('\\itE\\rm_2 = %.2f eV',E2);
        text(axC,lbl_x_E,lbl_y_E2,txt2,'Units','normalized', ...
            'HorizontalAlignment','left','VerticalAlignment','bottom', ...
            'FontSize',FS_lbl,'FontName',FN);
        T2 = calc_T(E2,fr.V,fr.dL,fr.N,m,echarge,hbar);
        t2_str = sprintf('\\itT\\rm(\\itE\\rm_2) = %.2f',T2);
        text(axC,lbl_x_T,lbl_y_T2,t2_str,'Units','normalized', ...
            'HorizontalAlignment','left','VerticalAlignment','bottom', ...
            'FontSize',FS_lbl,'FontName',FN);
    end

    % Statement text: "Coalescence" while T near unity, switches to
    % "Transmission drops" once T at the locked Ec falls below the threshold.
    if is_coal && ~isempty(T1)
        if T1 >= T_restore_thresh
            stmt_str = 'Coalescence';
            stmt_col = S.magenta;
        else
            stmt_str = 'Transmission drops';
            stmt_col = S.blue;
        end
        text(axC,0.50,0.35,stmt_str, ...
            'Units','normalized', ...
            'HorizontalAlignment','center', ...
            'VerticalAlignment','middle', ...
            'FontSize',FS_text, ...
            'FontName',FN, ...
            'Color',stmt_col, ...
            'Interpreter','none');
    end

    xlim(axC,[0 1]);
    ylim(axC,E_plot_win);
    axC.FontSize = FS_n;
    axC.FontName = FN;
    xlabel(axC,'Transmission, \itT','FontSize',FS_n,'FontName',FN);
    ylabel(axC,'Energy, \itE\rm (eV)','FontSize',FS_n,'FontName',FN);

    text(axC,panelC_xy(1),panelC_xy(2),'(c)', ...
        'Units','normalized','HorizontalAlignment','left','VerticalAlignment','top', ...
        'FontSize',FS_lbl,'FontName',FN);

    % ============================================================
    % HEADER
    % ============================================================
    % Line 1: title (left-aligned)
    text(axHdr,hdr_title(1),hdr_title(2),'\bfIncreasing \itL\rm_{\bfb2}', ...
        'Units','data', ...
        'FontSize',FS_stmt, ...
        'FontName',FN, ...
        'Interpreter','tex', ...
        'HorizontalAlignment','left', ...
        'VerticalAlignment','middle', ...
        'Clipping','off');

    % Param line: Lb2 (varying, magenta) leads with a big gap, then
    % the fixed groups in Lb | Lw | Vb order.
    par_str = sprintf( ...
        ['{\\color[rgb]{0.75,0,0.75}\\itL\\rm_{b2} = %.3f nm}                ' ...
         '\\itL\\rm_{b1}=\\itL\\rm_{b3}=%.3f nm     ' ...
         '\\itL\\rm_{w1}=\\itL\\rm_{w2}=%.3f nm     ' ...
         '\\itV\\rm_b=\\itV\\rm_0=%.3f eV'], ...
        fr.Lb2*1e9, fr.Lb1*1e9, fr.Lw1*1e9, fr.Vb1);
    text(axHdr, 0.50, hdr_par(2), par_str, ...
        'Units','data', ...
        'FontSize',FS_par, ...
        'FontName',FN, ...
        'Interpreter','tex', ...
        'HorizontalAlignment','center', ...
        'VerticalAlignment','middle', ...
        'Clipping','off');


    % ============================================================
    % CAPTURE
    % ============================================================
    fig.Units = 'pixels';
    fig.Position(3:4) = fig_px;
    fig.Units = 'inches';
    drawnow; drawnow;   % two drawnow calls flush any pending resize events

    if save_video
        drawnow;
        frame    = getframe(fig);
        im_frame = frame2im(frame);   % uint8 RGB — consistent size
        % Enforce even dims for H.264
        h = size(im_frame,1);  w = size(im_frame,2);
        h = h - mod(h,2);      w = w - mod(w,2);
        im_frame = im_frame(1:h, 1:w, :);
        if isempty(vobj)
            % Open VideoWriter with exact frame size known
            vobj = VideoWriter(out_name,'Uncompressed AVI');
            vobj.FrameRate = anim_fps;
            open(vobj);
            ref_sz = [h, w];
        end
        % Crop to ref_sz if any drift
        if any([h w] ~= ref_sz)
            im_frame = im_frame(1:ref_sz(1), 1:ref_sz(2), :);
        end
        writeVideo(vobj, im_frame);
    end

    fprintf('Rendered frame %d/%d   Lb2 = %.3f nm\n', iF, nFrames, fr.Lb2*1e9);
end

if save_video && ~isempty(vobj)
    close(vobj);
    fprintf('AVI saved: %s\n', out_name);


% --- Caption -------------------------------------------------------------
cap = sprintf(['Animation sweeping $L_{\\rm b2}$ through coalescence ' ...
    'for a symmetric triple-barrier RTS. ' ...
    'Generated by \\texttt{anim2\\_sym\\_Ec\\_Vb.m}. Run mode: %s.'], run_mode);
fid = fopen(fullfile(out_anim, 'anim2_sym_Ec_Vb_caption.txt'), 'w');
fprintf(fid, '%s\n', cap); fclose(fid);
    % Convert to mp4 via ffmpeg
    ffmpeg_candidates = {'/opt/homebrew/bin/ffmpeg','/usr/local/bin/ffmpeg','/usr/bin/ffmpeg'};
    ffmpeg_bin = '';
    for ic = 1:numel(ffmpeg_candidates)
        if exist(ffmpeg_candidates{ic},'file'); ffmpeg_bin = ffmpeg_candidates{ic}; break; end
    end
    if isempty(ffmpeg_bin)
        [~, ffmpeg_bin] = system('which ffmpeg 2>/dev/null');
        ffmpeg_bin = strtrim(ffmpeg_bin);
    end

    if ~isempty(ffmpeg_bin) && exist(ffmpeg_bin,'file')
        cmd = sprintf('%s -y -i "%s" -c:v libx264 -pix_fmt yuv420p -crf 18 "%s"', ...
            ffmpeg_bin, out_name, mp4_name);
        fprintf('Converting: %s\n', cmd);
        status = system(cmd);
        if status == 0
            fprintf('mp4 saved: %s\n', mp4_name);
        else
            fprintf('ffmpeg failed (exit %d). AVI is still at:\n  %s\n', status, out_name);
        end
    else
        fprintf('ffmpeg not found. Convert manually:\n');
        fprintf('  /opt/homebrew/bin/ffmpeg -y -i "%s" -c:v libx264 -pix_fmt yuv420p -crf 18 "%s"\n', ...
            out_name, mp4_name);
    end
end

% ---------------------------------------------------------------------
% LOCAL FUNCTIONS
% ---------------------------------------------------------------------
function draw_barrier_fills(ax,spans,y_lo,y_hi_vec,fc)
    if isempty(spans), return; end
    if isscalar(y_hi_vec)
        y_hi_vec = repmat(y_hi_vec,size(spans,1),1);
    end
    for ib = 1:size(spans,1)
        xl = spans(ib,1);
        xr = spans(ib,2);
        yh = y_hi_vec(ib);
        patch(ax,[xl xr xr xl],[y_lo y_lo yh yh],fc, ...
            'EdgeColor','none','FaceAlpha',0.35,'HandleVisibility','off');
    end
end

function [N,dL,V] = build_grid(nBarriers,Lb1,Lb2,Lb3,Lw1,Lw2,Vb1,Vb2,Vb3,Vw0,Vw1,Vw2,lead_L,lead_R)
    seg = 20;

    if nBarriers == 3
        regions = { ...
            lead_L,Vw0;
            Lb1,Vb1;
            Lw1,Vw1;
            Lb2,Vb2;
            Lw2,Vw2;
            Lb3,Vb3;
            lead_R,Vw0};
    else
        error('This script expects nBarriers = 3.');
    end

    nReg = size(regions,1);
    N = nReg*seg;
    dL = zeros(1,N);
    V  = zeros(1,N);

    for r = 1:nReg
        idx = (r-1)*seg + (1:seg);
        dL(idx) = regions{r,1}/seg;
        V(idx)  = regions{r,2};
    end
end

function T = calc_T(E_val,V,dL,N,m,echarge,hbar)
    k = zeros(1,N);
    for i = 1:N
        if E_val >= V(i)
            k(i) = sqrt(2*echarge*m*(E_val - V(i))) / hbar;
        else
            k(i) = -1i * sqrt(2*echarge*m*(V(i) - E_val)) / hbar;
        end
    end

    bigP = eye(2);
    for n = 1:(N-1)
        bigP = bigP * tmat(k(n),k(n+1),dL(n));
    end

    T = abs(1/bigP(1,1))^2;
end

function p = tmat(kn,kn1,dl)
    r  = kn1/kn;
    ec = exp(-1i*kn*dl);
    ed = exp( 1i*kn*dl);
    p  = 0.5 * [ ...
        (1+r)*ec, (1-r)*ec;
        (1-r)*ed, (1+r)*ed];
end

function psi = compute_psi(E_probe,V,dL,N,x_seg,nPts,m,echarge,hbar)
    k = zeros(1,N);
    for i = 1:N
        if E_probe >= V(i)
            k(i) = sqrt(2*echarge*m*(E_probe - V(i))) / hbar;
        else
            k(i) = -1i * sqrt(2*echarge*m*(V(i) - E_probe)) / hbar;
        end
    end

    bigP = eye(2);
    for n = 1:(N-1)
        bigP = bigP * tmat(k(n),k(n+1),dL(n));
    end

    B_r = bigP(2,1)/bigP(1,1);

    C = zeros(1,N);
    D = zeros(1,N);
    C(1) = 1;
    D(1) = B_r;

    for n = 1:(N-1)
        CD = tmat(k(n),k(n+1),dL(n)) \ [C(n); D(n)];
        C(n+1) = CD(1);
        D(n+1) = CD(2);
    end

    x_d = linspace(x_seg(1),x_seg(end),nPts);
    psi = zeros(1,nPts);

    for ip = 1:nPts
        x = x_d(ip);
        seg = N;
        for s = 1:(N-1)
            if x <= x_seg(s+1)
                seg = s;
                break;
            end
        end
        x0s = x_seg(seg);
        psi(ip) = C(seg)*exp(1i*k(seg)*(x-x0s)) + D(seg)*exp(-1i*k(seg)*(x-x0s));
    end
end

function n_inc = psi_lead_norm(psi_d,x_seg,lead_L)
    nPts = numel(psi_d);
    x_f  = linspace(x_seg(1),x_seg(end),nPts);

    mask = x_f >= (x_seg(1)+0.25*lead_L) & x_f <= (x_seg(1)+0.75*lead_L);
    if sum(mask) < 4
        mask = x_f < (x_seg(1)+lead_L);
    end

    n_inc = sqrt(mean(abs(psi_d(mask)).^2));
    if n_inc < 1e-30
        n_inc = 1;
    end
end

function n_inc = psi_inc_norm(psi_d,x_seg,lead_L)
% Normalize by incident amplitude only (far-left 10% of left lead).
% In that region psi ~ exp(ikx) with negligible reflection,
% so RMS ~ 1/sqrt(2) and sqrt(2)*RMS ~ 1. This is T-independent,
% eliminating the wobble caused by |B|^2 = 1-T varying with frame.
    nPts = numel(psi_d);
    x_f  = linspace(x_seg(1),x_seg(end),nPts);
    x0   = x_seg(1);
    mask = x_f >= (x0 + 0.05*lead_L) & x_f <= (x0 + 0.15*lead_L);
    if sum(mask) < 4
        mask = x_f <= (x0 + 0.20*lead_L);
    end
    if sum(mask) < 4
        % fallback to standard lead norm
        n_inc = sqrt(mean(abs(psi_d).^2));
    else
        n_inc = sqrt(2) * sqrt(mean(abs(psi_d(mask)).^2));
    end
    if n_inc < 1e-30; n_inc = 1; end
end

function pair_id = assign_resonance_pairs(E_pk)
    % Simple nearest-neighbor pairing:
    % first two lowest peaks = pair 1, next two = pair 2, ...
    n = numel(E_pk);
    pair_id = zeros(size(E_pk));
    for k = 1:n
        pair_id(k) = ceil(k/2);
    end
end