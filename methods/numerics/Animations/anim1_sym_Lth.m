% =========================================================================
% anim1_sym_Lth.m
% Tina Habibi | University of Southern California | 2026
%
% Animation sweeping Lb2 through the coalescence threshold for a symmetric
% triple-barrier RTS. Narrative labels on the T(E) panel mark coalescence
% and subsequent transmission drop.
%
% panel_mode: 'comps' (Re/Im + T), 'mag2' (|psi|^2 + T), 'all' (3 panels)
% run_mode:   'test' (coarse, fast) | 'final' (production quality)
% Output:     Animations/ (.avi and .mp4 via ffmpeg)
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
    S.blue    = [0.0  0.6  0.9 ]; S.red     = [0.95 0.0  0.25];
    S.green   = [0.1  0.9  0.4 ]; S.purple  = [0.4  0.0  0.8 ];
    S.magenta = [0.9  0.0  0.5 ]; S.grey    = [0.5  0.5  0.6 ];
    S.llgrey  = [0.92 0.92 0.95]; S.dgrey   = [0.28 0.28 0.35];
    S.lgrey   = [0.72 0.72 0.8 ];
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

% --- USER FLAGS ------------------------------
run_mode    = 'final';    % 'test' | 'final'
save_video  = true;
fig_visible = 'on';      % 'on' or 'off'
show_phi    = 0;         % 1 = plot phi(x) on |psi|^2-panel right axis; 0 = show grey V(x) instead
panel_mode  = 'all';     % 'comps' | 'mag2' | 'all'

% Filename suffix follows panel_mode directly
switch lower(panel_mode)
    case {'comps','mag2','all'}
        fname_tag = lower(panel_mode);
    otherwise
        error('panel_mode must be ''comps'', ''mag2'', or ''all''.');
end

% --- MODE ------------------------------------
switch lower(run_mode)
    case 'test'
        nE       = 1200;
        nPsi     = 300;
        nFrames  = 40;
        anim_fps      = 8;
        pause_coal = 8;
        out_name = fullfile(out_anim, sprintf('anim1_sym_Lth_%s_TEST.avi', fname_tag));
        mp4_name = fullfile(out_anim, sprintf('anim1_sym_Lth_%s_TEST.mp4', fname_tag));
    case 'final'
        nE       = 5000;
        nPsi     = 800;
        nFrames  = 200;
        anim_fps      = 12;
        pause_coal = 45;
        out_name = fullfile(out_anim, sprintf('anim1_sym_Lth_%s.avi', fname_tag));
        mp4_name = fullfile(out_anim, sprintf('anim1_sym_Lth_%s.mp4', fname_tag));
    otherwise
        error('run_mode must be ''test'' or ''final''.');
end

% --- FIXED GEOMETRY --------------------------
Lb1_fix = 0.40e-9;
Lb3_fix = 0.40e-9;
Lw_fix  = 0.60e-9;
V0      = 1.00;
Vw0     = 0.00;  Vw1 = 0.00;  Vw2 = 0.00;
lead_L  = 1.20e-9;
lead_R  = 1.20e-9;

Lth_known = 0.8090e-9;   % symmetric Lth for Lb=0.40 nm, Lw=0.60 nm

% --- SWEEP RANGE -----------------------------
sweepMin = 0.10e-9;
sweepMax = 1.70e-9;
sweepVec = linspace(sweepMin, sweepMax, nFrames);

% --- PHYSICS CONSTANTS -----------------------
hbar    = 1.0545715e-34;
echarge = 1.6021764e-19;
m0      = 9.109382e-31;
m       = 1.0 * m0;

Emax    = 1.40;
E_vec   = linspace(0.01, Emax, nE);
coal_dE = 0.008;   % eV — merge threshold

% --- PRE-COMPUTE ALL FRAMES ------------------
fprintf('Pre-computing %d frames...\n', nFrames);
frames = struct();
for fi = 1:nFrames
    Lb2_f = sweepVec(fi);
    [N_f, dL_f, V_f] = build_grid_3b(Lb1_fix, Lb2_f, Lb3_fix, Lw_fix, Lw_fix, ...
        V0, V0, V0, Vw0, Vw1, Vw2, lead_L, lead_R);
    x_seg_f = [0, cumsum(dL_f)];

    T_f = zeros(1,nE);
    for iE = 1:nE
        T_f(iE) = calc_T_3b(E_vec(iE), V_f, dL_f, N_f, m, echarge, hbar);
    end

    % Peak detection — moderate thresholds: low enough that broad low-T
    % peaks persist past the coalescence drop (so ψ doesn't vanish after
    % T falls), high enough to ignore numerical grid-noise bumps.
    [~, locs] = findpeaks(T_f, 'MinPeakHeight',0.005,'MinPeakProminence',0.002);
    % Keep only resonances at or below V0 (bound-like states)
    locs = locs(E_vec(locs) <= V0*1.001);
    % Sort by energy and keep the first two
    [~, si] = sort(E_vec(locs));
    locs = locs(si);
    if numel(locs) > 2; locs = locs(1:2); end

    % Refine each coarse peak to sub-grid precision using a parabolic fit
    % through (T(i-1), T(i), T(i+1)) in log space. This removes the ~1 meV
    % grid-snap jitter that otherwise causes visible phase wobble in ψ
    % (a 1 meV energy drift gives ~0.1 rad phase shift across the structure).
    E_res_f = zeros(1, numel(locs));
    for kk = 1:numel(locs)
        i0 = locs(kk);
        if i0 > 1 && i0 < nE
            y1 = log(max(T_f(i0-1), 1e-30));
            y2 = log(max(T_f(i0  ), 1e-30));
            y3 = log(max(T_f(i0+1), 1e-30));
            denom = (y1 - 2*y2 + y3);
            if abs(denom) > 1e-20
                delta = 0.5 * (y1 - y3) / denom;   % in grid-spacing units
                delta = max(-1, min(1, delta));    % safety clamp
                dE = E_vec(2) - E_vec(1);
                E_res_f(kk) = E_vec(i0) + delta * dE;
            else
                E_res_f(kk) = E_vec(i0);
            end
        else
            E_res_f(kk) = E_vec(i0);
        end
    end

    % Compute psi at the refined resonance energies (normalization deferred)
    psi1_f = []; psi2_f = [];
    if numel(E_res_f) >= 1
        psi1_f = compute_psi_3b(E_res_f(1), V_f, dL_f, N_f, x_seg_f, nPsi, m, echarge, hbar);
    end
    if numel(E_res_f) >= 2
        psi2_f = compute_psi_3b(E_res_f(2), V_f, dL_f, N_f, x_seg_f, nPsi, m, echarge, hbar);
    end

    xnm_f = linspace(0, x_seg_f(end)*1e9, nPsi);
    % Anchor x on the centre of Lb2 (the only varying segment).
    % Layout: [lead_L | Lb1 | Lw1 | Lb2 | Lw2 | Lb3 | lead_R].
    % This keeps Lb1, Lb3, the wells, and the lead extents at fixed
    % positions on screen — only Lb2 grows symmetrically about x=0.
    x_Lb2_centre_nm = (lead_L + Lb1_fix + Lw_fix + Lb2_f/2) * 1e9;
    xnm_f = xnm_f - x_Lb2_centre_nm;

    frames(fi).Lb2       = Lb2_f;
    frames(fi).T_arr     = T_f;
    frames(fi).E_res     = E_res_f;
    frames(fi).E_display = E_res_f;
    frames(fi).psi1      = psi1_f;
    frames(fi).psi2      = psi2_f;
    frames(fi).xnm       = xnm_f;
    frames(fi).V         = V_f;
    frames(fi).N         = N_f;
    frames(fi).dL        = dL_f;
    frames(fi).x_seg     = x_seg_f;
    frames(fi).x_centre_nm = x_Lb2_centre_nm;
end
fprintf('Pre-computation done.\n');

% PSI NORMALIZATION
% ---------------------------------------------------------
% compute_psi_3b sets C_amp(1) = 1 explicitly — the incident wave
% amplitude is already 1 by construction. Any post-hoc rescaling
% by lead-RMS introduces a frame-dependent factor that depends on
% how an integer number of fringes happens to fit inside the mask
% region (which varies as the resonance energy E shifts and k(E)
% with it). That's the source of the |ψ|² peak wobble.
%
% Solution: skip post-hoc normalization. ψ is already in the
% correct frame-stable scale. The downside is that the left-lead
% |ψ|² shows standing-wave fringes between 0 and 4 (depending on
% reflectivity), which is physically correct: |A+B|^2 to |A-B|^2
% with |A|=1 and |B|=1-T at full reflection.
% (Intentionally no normalization loop here.)

% --- DETECT COALESCENCE FRAME ----------------
[~, coal_frame] = min(abs(sweepVec - Lth_known));
fprintf('Coalescence at frame %d (Lb2=%.4f nm)\n', ...
    coal_frame, sweepVec(coal_frame)*1e9);

% Transmission drop frame — uses E_display (per-frame findpeaks)
tdrop_frame = coal_frame + round(nFrames * 0.12);
for fi = coal_frame:nFrames
    ed = frames(fi).E_display;
    if ~isempty(ed)
        t1 = calc_T_3b(ed(1), frames(fi).V, frames(fi).dL, frames(fi).N, m, echarge, hbar);
        if t1 < 0.90; tdrop_frame = fi; break; end
    end
end
fprintf('Transmission drop frame: %d\n', tdrop_frame);

% PSI PERSISTENCE PAST T-DROP
% ---------------------------------------------------------
% After the transmission drops, findpeaks may return nothing or pick up
% spurious low-T noise peaks at unrelated energies, leaving ψ₁ either
% empty or jumpy. The physics is still Hermitian — ψ at the last known
% Ec is still well-defined, just scattering-like rather than resonant.
%
% Lock E_persist to the resonance energy from the frame *just before* the
% T-drop. From tdrop_frame onward, all ψ₁ are recomputed at this fixed
% energy, regardless of what findpeaks returns. This both:
%   (a) prevents post-drop ψ from disappearing in late frames (small T)
%   (b) prevents post-drop ψ from wobbling onto unrelated noise peaks
E_persist = [];
for fi = (tdrop_frame-1):-1:1
    if ~isempty(frames(fi).E_res)
        E_persist = frames(fi).E_res(1);
        break;
    end
end
if ~isempty(E_persist)
    fprintf('Persistence energy locked at E = %.4f eV (from frame %d)\n', E_persist, fi);
    for fi = tdrop_frame:nFrames
        V_i  = frames(fi).V;
        dL_i = frames(fi).dL;
        N_i  = frames(fi).N;
        x_i  = [0, cumsum(dL_i)];
        % No post-hoc normalization — compute_psi_3b sets unit incident amp
        frames(fi).psi1  = compute_psi_3b(E_persist, V_i, dL_i, N_i, x_i, nPsi, m, echarge, hbar);
        frames(fi).E_res = E_persist;
        % E_display intentionally NOT overwritten — the dotted E-line and
        % E_c label in panel (c) reflect the actual findpeaks result, so
        % they correctly disappear when no real peak exists.
    end
end

% --- FIXED AXIS LIMITS -----------------------
psi_pk  = 0; mag2_pk = 0;
phi_lo  = Inf; phi_hi = -Inf;
for fi = 1:nFrames
    if ~isempty(frames(fi).psi1)
        psi_pk  = max(psi_pk,  max(abs(frames(fi).psi1)));
        mag2_pk = max(mag2_pk, max(abs(frames(fi).psi1).^2));
        ph = unwrap(angle(frames(fi).psi1));
        phi_lo = min(phi_lo, min(ph)); phi_hi = max(phi_hi, max(ph));
    end
    if ~isempty(frames(fi).psi2)
        psi_pk  = max(psi_pk,  max(abs(frames(fi).psi2)));
        mag2_pk = max(mag2_pk, max(abs(frames(fi).psi2).^2));
        ph = unwrap(angle(frames(fi).psi2));
        phi_lo = min(phi_lo, min(ph)); phi_hi = max(phi_hi, max(ph));
    end
end
if ~isfinite(psi_pk)  || psi_pk  <= 0; psi_pk  = 1; end
if ~isfinite(mag2_pk) || mag2_pk <= 0; mag2_pk = 1; end
if ~isfinite(phi_lo) || ~isfinite(phi_hi) || phi_hi <= phi_lo
    phi_lo = -1; phi_hi = 1;
end
psi_ylim  = [-1.30*psi_pk, 1.30*psi_pk];
mag2_ylim = [0, mag2_pk * 1.20];
phi_rng   = max(phi_hi - phi_lo, 1e-6);
phi_ylim  = [phi_lo - 0.12*phi_rng, phi_hi + 0.12*phi_rng];
E_ylim    = [0, 1.40];          % full-window E axis (kept for all options)
V_ylim_sh = [0, 1.40];

% Precomputed fixed ticks
psi_ticks  = unique(round(linspace(psi_ylim(1), psi_ylim(2), 5), 1));
psi2_ticks = unique([1, round(mag2_pk, 1)]);
psi2_ticks = psi2_ticks(psi2_ticks > 0 & psi2_ticks <= mag2_ylim(2));

% --- LAYOUT + FONT SIZES ---------------------
switch lower(panel_mode)
    case {'comps','mag2'};  nPanels = 2;
    case 'all';             nPanels = 3;
    otherwise;              error('panel_mode must be ''comps'', ''mag2'', or ''all''.');
end

% Unified panel dimensions (matches anim3)
panel_W_in     = 3.00;
panel_H_in     = 2.90;
panel_gap_h_in = 1.80;
left_in        = 1.10;
right_in       = 1.10;
bot_in         = 0.90;
hdr_h_in       = 0.85;
hdr_gap_in     = 0.18;
top_in         = hdr_h_in + hdr_gap_in + 0.20;

% Fonts: unified hierarchy
FS_n    = 18;   % axes / ticks / axis labels
FS_text = 18;   % statement text ("Coalescence", "Transmission drops")
FS_stmt = 20;   % header title
FS_par  = 16;   % header params line
FS_lbl  = 15;   % E/T labels, panel letters, legends

fig_W_in = left_in + nPanels*panel_W_in + (nPanels-1)*panel_gap_h_in + right_in;
fig_H_in = bot_in + panel_H_in + top_in;

pw   = panel_W_in     / fig_W_in;
ph   = panel_H_in     / fig_H_in;
gapH = panel_gap_h_in / fig_W_in;
x0n  = left_in / fig_W_in;
y0n  = bot_in  / fig_H_in;

pos_panel = cell(1, nPanels);
for kP = 1:nPanels
    pos_panel{kP} = [x0n + (kP-1)*(pw + gapH), y0n, pw, ph];
end

% Header axis spans exactly the panel range (leftmost left edge to
% rightmost right edge).
hdr_y     = (bot_in + panel_H_in + hdr_gap_in) / fig_H_in;
hdr_h_n   = hdr_h_in / fig_H_in;
hdr_w_n   = nPanels*pw + (nPanels-1)*gapH;
hdr_pos   = [x0n, hdr_y, hdr_w_n, hdr_h_n];

% Header text positions (normalized in header axis with YLim=[-0.3, 1])
hdr_y_title = 0.80;   % title (top of header band)
hdr_y_par   = 0.10;   % param line (unified across all anims)

% Convenience aliases
switch lower(panel_mode)
    case {'comps','mag2'}
        pos_a = pos_panel{1};   % psi panel (comps or mag2)
        pos_b = pos_panel{2};   % T(E)
    case 'all'
        pos_a  = pos_panel{1};  % Re/Im psi
        pos_b  = pos_panel{2};  % |psi|^2
        pos_c  = pos_panel{3};  % T(E)
end

% --- FRAME SEQUENCE --------------------------
frame_seq  = [1:coal_frame, repmat(coal_frame,1,pause_coal), (coal_frame+1):nFrames];
nTotal     = numel(frame_seq);

% --- CREATE FIGURE + VIDEO -------------------
fig_a = figure('Color','w','Units','inches', ...
    'Position',[1 1 fig_W_in fig_H_in], ...
    'Resize','off','Visible','on');
drawnow;

% Lock to even pixel dimensions for H.264 encoder
fig_a.Units = 'pixels';
fig_px = round(fig_a.Position(3:4));
fig_px(1) = fig_px(1) - mod(fig_px(1),2);
fig_px(2) = fig_px(2) - mod(fig_px(2),2);
fig_a.Position = [fig_a.Position(1), fig_a.Position(2), fig_px(1), fig_px(2)];
fig_a.Units = 'inches';
drawnow;
fig_pos_lock = get(fig_a,'Position');

% Deferred VideoWriter: open on first captured frame with known pixel size
vobj   = [];
ref_sz = [];
if save_video
    fprintf('Writing AVI: %s  (%d frames)\n', out_name, nTotal);
end

col_coal  = [0.75 0 0.75];          % magenta — "coalescence"
col_tdrop = S.blue;           % blue    — "Transmission drops"

% ---------------------------------------------------------------------
% ANIMATION LOOP
% ---------------------------------------------------------------------
for fseq = 1:nTotal
    fi = frame_seq(fseq);
    fr = frames(fi);

    % --- Act flags (match original exactly) ---
    is_coal  = (fi >= coal_frame);
    is_tdrop = (fi >= tdrop_frame);

    % --- E-line display uses per-frame findpeaks (not tracker) ---
    nres_d = numel(fr.E_display);
    E1 = []; E2 = [];
    if nres_d >= 1; E1 = fr.E_display(1); end
    if nres_d >= 2 && ~is_coal; E2 = fr.E_display(2); end

    nres = nres_d;   % for the progress fprintf

    clf(fig_a); set(fig_a,'Color','w');

    % --- Build V(x) step profile + barrier spans (x centered on Lb2 centre) ---
    Nv = fr.N;
    x_edges_nm = fr.x_seg*1e9 - fr.x_centre_nm;
    xV = zeros(1,2*Nv); VV = zeros(1,2*Nv);
    for n = 1:Nv
        xV(2*n-1) = x_edges_nm(n);  xV(2*n) = x_edges_nm(n+1);
        VV(2*n-1) = fr.V(n);         VV(2*n) = fr.V(n);
    end
    % Per-frame xlims — Lb2-centre anchor keeps the structure interior
    % stationary on screen; only the lead extents shrink/grow with Lb2.
    xlims = [fr.xnm(1), fr.xnm(end)];

    bspans = zeros(0,3); in_b=false; bl=0; bV=0;
    for n = 1:Nv
        if fr.V(n) > 0 && ~in_b
            bl = x_edges_nm(n); bV = fr.V(n); in_b = true;
        elseif fr.V(n) <= 0 && in_b
            bspans(end+1,:) = [bl, x_edges_nm(n), bV];
            in_b = false;
        end
    end
    if in_b; bspans(end+1,:) = [bl, x_edges_nm(end), bV]; end
    vb_tks = unique([0, bspans(:,3)']);

    x_ticks = unique([-4 -3 -2 -1 0 1 2 3 4]);
    x_ticks = x_ticks(x_ticks >= xlims(1) & x_ticks <= xlims(2));

    % =====================================================
    % PANEL DISPATCH BY panel_mode
    % =====================================================
    switch lower(panel_mode)

    % =====================================================
    % 2-panel modes: 'comps' or 'mag2' on panel (a), T on (b)
    % =====================================================
    case {'comps','mag2'}
    V_top = V_ylim_sh(2);

    if strcmp(panel_mode,'mag2')
        % Left axis: |psi|^2 (black)
        v2p2 = @(v) mag2_ylim(1) + (v/V_top)*(mag2_ylim(2)-mag2_ylim(1));
        axA = axes(fig_a,'Units','normalized','Position',pos_a);
        hold(axA,'on'); box(axA,'on');
        for ib = 1:size(bspans,1)
            patch(axA,[bspans(ib,1) bspans(ib,2) bspans(ib,2) bspans(ib,1)], ...
                [v2p2(0) v2p2(0) v2p2(bspans(ib,3)) v2p2(bspans(ib,3))], ...
                S.llgrey,'EdgeColor','none','FaceAlpha',0.35,'HandleVisibility','off');
        end
        plot(axA, xV, arrayfun(v2p2,VV), '-','Color',S.grey,'LineWidth',max(LW-0.3,0.5));
        if ~isempty(E1); plot(axA, xlims, [v2p2(E1) v2p2(E1)], ':','Color',S.grey,'LineWidth',LW); end
        if ~isempty(E2); plot(axA, xlims, [v2p2(E2) v2p2(E2)], ':','Color',S.grey,'LineWidth',LW); end
        hb1=[]; hb2=[];
        if ~isempty(fr.psi1)
            hb1 = plot(axA, fr.xnm, abs(fr.psi1).^2, '-','Color',S.purple,'LineWidth',LW);
        end
        if ~isempty(fr.psi2)
            hb2 = plot(axA, fr.xnm, abs(fr.psi2).^2, '--','Color',S.lpurple,'LineWidth',LW);
        end
        xlim(axA,xlims); ylim(axA,mag2_ylim);
        axA.YColor=[0 0 0]; axA.FontSize=FS_n; axA.FontName=FN;
        xlabel(axA,'Position, \itx\rm (nm)','FontSize',FS_n,'FontName',FN);
        ylabel(axA,'|\psi|^2 (norm.)','FontSize',FS_n,'FontName',FN,'Color',[0 0 0]);

        % Right axis: V(x) ticks/label (grey)
        axAR = axes(fig_a,'Units','normalized','Position',pos_a, ...
            'YAxisLocation','right','Color','none','XTick',[]);
        xlim(axAR,xlims); ylim(axAR,V_ylim_sh);
        axAR.YColor=S.grey; axAR.YTick=vb_tks;
        axAR.YTickLabel=arrayfun(@(v)sprintf('%.1f',v),vb_tks,'UniformOutput',false);
        axAR.FontSize=FS_n; axAR.FontName=FN; axAR.XAxis.Visible='off';
        ylabel(axAR,'\itV\rm(\itx\rm) (eV)','FontSize',FS_n,'FontName',FN);

        % Optional phi overlay axis on top of right axis
        hph1=[]; hph2=[];
        if show_phi
            axAPhi = axes(fig_a,'Units','normalized','Position',pos_a, ...
                'YAxisLocation','right','Color','none','XTick',[]);
            hold(axAPhi,'on');
            if ~isempty(fr.psi1)
                hph1=plot(axAPhi, fr.xnm, unwrap(angle(fr.psi1)), '-','Color',S.green,'LineWidth',LW);
            end
            if ~isempty(fr.psi2)
                hph2=plot(axAPhi, fr.xnm, unwrap(angle(fr.psi2)), '--','Color',S.lgreen,'LineWidth',LW);
            end
            xlim(axAPhi,xlims); ylim(axAPhi,phi_ylim);
            axAPhi.YColor=[0 0 0]; axAPhi.XAxis.Visible='off';
            axAPhi.YTick=[]; axAPhi.FontSize=FS_n; axAPhi.FontName=FN;
        end

        % Legend (right-aligned, NE)
        if show_phi
            if ~isempty(hb1) && ~isempty(hb2) && ~isempty(hph1) && ~isempty(hph2)
                legend(axA,[hb1,hb2,hph1,hph2],'|\psi_1|^2','|\psi_2|^2', ...
                    '\phi_1(\itx\rm)','\phi_2(\itx\rm)', ...
                    'Location','northeast','NumColumns',2,'FontSize',FS_lbl,'FontName',FN, ...
                    'Interpreter','tex','Box','off');
            elseif ~isempty(hb1) && ~isempty(hph1)
                lb_l='|\psi_1|^2'; ph_l='\phi_1(\itx\rm)';
                if is_coal; lb_l='|\psi_c|^2'; ph_l='\phi_c(\itx\rm)'; end
                legend(axA,[hb1,hph1],lb_l,ph_l, ...
                    'Location','northeast','NumColumns',2,'FontSize',FS_lbl,'FontName',FN, ...
                    'Interpreter','tex','Box','off');
            end
        else
            if ~isempty(hb1) && ~isempty(hb2)
                legend(axA,[hb1,hb2],'|\psi_1|^2','|\psi_2|^2', ...
                    'Location','northeast','NumColumns',2,'FontSize',FS_lbl,'FontName',FN, ...
                    'Interpreter','tex','Box','off');
            elseif ~isempty(hb1)
                lb_l='|\psi_1|^2'; if is_coal; lb_l='|\psi_c|^2'; end
                legend(axA,hb1,lb_l, ...
                    'Location','northeast','FontSize',FS_lbl,'FontName',FN, ...
                    'Interpreter','tex','Box','off');
            end
        end
    else
        % Re/Im psi left axis, phi right axis
        axA = axes(fig_a,'Units','normalized','Position',pos_a);
        hold(axA,'on'); box(axA,'on');
        v2p = @(v) psi_ylim(1) + (v/V_top)*(psi_ylim(2)-psi_ylim(1));
        for ib = 1:size(bspans,1)
            patch(axA,[bspans(ib,1) bspans(ib,2) bspans(ib,2) bspans(ib,1)], ...
                [v2p(0) v2p(0) v2p(bspans(ib,3)) v2p(bspans(ib,3))], ...
                S.llgrey,'EdgeColor','none','FaceAlpha',0.35,'HandleVisibility','off');
        end
        plot(axA, xV, arrayfun(v2p,VV), '-','Color',S.grey,'LineWidth',max(LW-0.3,0.5));
        if ~isempty(E1); plot(axA,xlims,[v2p(E1) v2p(E1)],':','Color',S.grey,'LineWidth',LW); end
        if ~isempty(E2); plot(axA,xlims,[v2p(E2) v2p(E2)],':','Color',S.grey,'LineWidth',LW); end
        hp1re=[]; hp1im=[]; hp2re=[]; hp2im=[];
        if ~isempty(fr.psi1)
            hp1re=plot(axA,fr.xnm,real(fr.psi1),'-','Color',S.blue,'LineWidth',LW);
            hp1im=plot(axA,fr.xnm,imag(fr.psi1),'-','Color',S.red, 'LineWidth',LW);
        end
        if ~isempty(fr.psi2)
            hp2re=plot(axA,fr.xnm,real(fr.psi2),'--','Color',S.blue,'LineWidth',LW);
            hp2im=plot(axA,fr.xnm,imag(fr.psi2),'--','Color',S.red, 'LineWidth',LW);
        end
        xlim(axA,xlims); ylim(axA,psi_ylim);
        axA.YTick = psi_ticks;
        axA.YTickLabel = arrayfun(@(v)sprintf('%d',round(v)),psi_ticks,'UniformOutput',false);
        axA.FontSize=FS_n; axA.FontName=FN;
        xlabel(axA,'Position, \itx\rm (nm)','FontSize',FS_n,'FontName',FN);
        ylabel(axA,'\Re\{\psi\}, \Im\{\psi\} (norm.)','FontSize',FS_n,'FontName',FN);
        % V right axis only — no phi overlay on comps panel
        axVR = axes(fig_a,'Units','normalized','Position',pos_a, ...
            'YAxisLocation','right','Color','none','XTick',[]);
        xlim(axVR,xlims); ylim(axVR,V_ylim_sh);
        axVR.YColor=S.grey; axVR.YTick=vb_tks;
        axVR.YTickLabel=arrayfun(@(v)sprintf('%.1f',v),vb_tks,'UniformOutput',false);
        axVR.FontSize=FS_n; axVR.FontName=FN; axVR.XAxis.Visible='off';
        ylabel(axVR,'\itV\rm(\itx\rm) (eV)','FontSize',FS_n,'FontName',FN);
        if ~isempty(hp1re) && ~isempty(hp2re)
            legend(axA,[hp1re,hp2re,hp1im,hp2im], ...
                '\Re\{\psi_1\}','\Re\{\psi_2\}','\Im\{\psi_1\}','\Im\{\psi_2\}', ...
                'Location','northeast','NumColumns',2,'FontSize',FS_lbl,'FontName',FN, ...
                'Interpreter','tex','Box','off');
        elseif ~isempty(hp1re)
            lp='\psi_1'; if is_coal; lp='\psi_c'; end
            legend(axA,[hp1re,hp1im],['\Re\{' lp '\}'],['\Im\{' lp '\}'], ...
                'Location','northeast','NumColumns',2,'FontSize',FS_lbl,'FontName',FN, ...
                'Interpreter','tex','Box','off');
        end
    end
    text(axA, 0.03, 0.97, '(a)', 'Units','normalized', ...
        'FontSize',FS_lbl,'FontName',FN,'FontWeight','normal', ...
        'HorizontalAlignment','left','VerticalAlignment','top');

    T_axis_pos     = pos_b;
    T_panel_letter = '(b)';

    % =====================================================
    % TRIPLE: 3-panel layout
    %   (a) Re{psi}, Im{psi} + V on right axis
    %   (b) |psi|^2 (left) + V or phi (right)
    %   (c) T(E)
    % =====================================================
    case 'all'

    % Panel (a): Re/Im psi
    v2p_a = @(v) psi_ylim(1) + (v/V_ylim_sh(2))*(psi_ylim(2)-psi_ylim(1));

    axA = axes(fig_a,'Units','normalized','Position',pos_a);
    hold(axA,'on'); box(axA,'on');
    for ib = 1:size(bspans,1)
        patch(axA,[bspans(ib,1) bspans(ib,2) bspans(ib,2) bspans(ib,1)], ...
            [v2p_a(0) v2p_a(0) v2p_a(bspans(ib,3)) v2p_a(bspans(ib,3))], ...
            S.llgrey,'EdgeColor','none','FaceAlpha',0.35,'HandleVisibility','off');
    end
    plot(axA, xV, arrayfun(v2p_a,VV), '-','Color',S.grey,'LineWidth',max(LW-0.3,0.5));
    if ~isempty(E1); plot(axA,xlims,[v2p_a(E1) v2p_a(E1)],':','Color',S.grey,'LineWidth',LW-0.1); end
    if ~isempty(E2); plot(axA,xlims,[v2p_a(E2) v2p_a(E2)],':','Color',S.grey,'LineWidth',LW-0.1); end

    hp1re=[]; hp1im=[]; hp2re=[]; hp2im=[];
    if ~isempty(fr.psi1)
        hp1re=plot(axA,fr.xnm,real(fr.psi1),'-','Color',S.blue,'LineWidth',LW);
        hp1im=plot(axA,fr.xnm,imag(fr.psi1),'-','Color',S.red, 'LineWidth',LW);
    end
    if ~isempty(fr.psi2)
        hp2re=plot(axA,fr.xnm,real(fr.psi2),'--','Color',S.blue,'LineWidth',LW);
        hp2im=plot(axA,fr.xnm,imag(fr.psi2),'--','Color',S.red, 'LineWidth',LW);
    end

    xlim(axA,xlims); ylim(axA,psi_ylim);
    axA.XTick = x_ticks;
    axA.YTick = psi_ticks;
    axA.YTickLabel = arrayfun(@(v)sprintf('%d',round(v)),psi_ticks,'UniformOutput',false);
    axA.FontSize=FS_n; axA.FontName=FN;
    xlabel(axA,'Position, \itx\rm (nm)','FontSize',FS_n,'FontName',FN);
    ylabel(axA,'\Re\{\psi\}, \Im\{\psi\} (norm.)','FontSize',FS_n,'FontName',FN);

    % Right V axis
    axAR = axes(fig_a,'Units','normalized','Position',pos_a, ...
        'YAxisLocation','right','Color','none','XTick',[]);
    xlim(axAR,xlims); ylim(axAR,V_ylim_sh);
    axAR.YColor=S.grey; axAR.YTick=[0, V0];
    axAR.YTickLabel={'0','1.0'};
    axAR.FontSize=FS_n; axAR.FontName=FN; axAR.XAxis.Visible='off';
    ylabel(axAR,'\itV\rm(\itx\rm) (eV)','FontSize',FS_n,'FontName',FN);

    if ~isempty(hp1re) && ~isempty(hp2re)
        legend(axA,[hp1re,hp2re,hp1im,hp2im], ...
            '\Re\{\psi_1\}','\Re\{\psi_2\}','\Im\{\psi_1\}','\Im\{\psi_2\}', ...
            'Location','northeast','NumColumns',2,'FontSize',FS_lbl,'FontName',FN, ...
            'Interpreter','tex','Box','off');
    elseif ~isempty(hp1re)
        lp='\psi_1'; if is_coal; lp='\psi_c'; end
        legend(axA,[hp1re,hp1im],['\Re\{' lp '\}'],['\Im\{' lp '\}'], ...
            'Location','northeast','NumColumns',2,'FontSize',FS_lbl,'FontName',FN, ...
            'Interpreter','tex','Box','off');
    end

    text(axA, 0.03, 0.97, '(a)', 'Units','normalized', ...
        'FontSize',FS_lbl,'FontName',FN,'FontWeight','normal', ...
        'HorizontalAlignment','left','VerticalAlignment','top');

    % Panel (b): |psi|^2 + phi
    v2p_b = @(v) mag2_ylim(1) + (v/V_ylim_sh(2))*(mag2_ylim(2)-mag2_ylim(1));

    axB = axes(fig_a,'Units','normalized','Position',pos_b);
    hold(axB,'on'); box(axB,'on');
    for ib = 1:size(bspans,1)
        patch(axB,[bspans(ib,1) bspans(ib,2) bspans(ib,2) bspans(ib,1)], ...
            [v2p_b(0) v2p_b(0) v2p_b(bspans(ib,3)) v2p_b(bspans(ib,3))], ...
            S.llgrey,'EdgeColor','none','FaceAlpha',0.35,'HandleVisibility','off');
    end
    plot(axB, xV, arrayfun(v2p_b,VV), '-','Color',S.grey,'LineWidth',max(LW-0.3,0.5));
    if ~isempty(E1); plot(axB,xlims,[v2p_b(E1) v2p_b(E1)],':','Color',S.grey,'LineWidth',LW-0.1); end
    if ~isempty(E2); plot(axB,xlims,[v2p_b(E2) v2p_b(E2)],':','Color',S.grey,'LineWidth',LW-0.1); end

    hb1=[]; hb2=[];
    if ~isempty(fr.psi1)
        hb1 = plot(axB, fr.xnm, abs(fr.psi1).^2, '-','Color',S.purple,'LineWidth',LW);
    end
    if ~isempty(fr.psi2)
        hb2 = plot(axB, fr.xnm, abs(fr.psi2).^2, '--','Color',S.lpurple,'LineWidth',LW);
    end

    xlim(axB,xlims); ylim(axB,mag2_ylim);
    axB.XTick = x_ticks;
    axB.YTick = psi2_ticks;
    axB.YTickLabel = arrayfun(@(v)sprintf('%d',round(v)),psi2_ticks,'UniformOutput',false);
    axB.FontSize=FS_n; axB.FontName=FN;
    xlabel(axB,'Position, \itx\rm (nm)','FontSize',FS_n,'FontName',FN);
    ylabel(axB,'|\psi|^2 (norm.)','FontSize',FS_n,'FontName',FN);

    % Right axis on panel (b): grey V(x) ticks/label when phi is off,
    % phi(x) when show_phi=1.
    hph1=[]; hph2=[];
    if show_phi
        axBR = axes(fig_a,'Units','normalized','Position',pos_b, ...
            'YAxisLocation','right','Color','none','XTick',[]);
        hold(axBR,'on');
        if ~isempty(fr.psi1)
            hph1=plot(axBR, fr.xnm, unwrap(angle(fr.psi1)), '-','Color',S.green,'LineWidth',LW);
        end
        if ~isempty(fr.psi2)
            hph2=plot(axBR, fr.xnm, unwrap(angle(fr.psi2)), '--','Color',S.lgreen,'LineWidth',LW);
        end
        xlim(axBR,xlims); ylim(axBR,phi_ylim);
        axBR.XAxis.Visible='off'; axBR.FontSize=FS_n; axBR.FontName=FN;
        ylabel(axBR,'\phi(\itx\rm) (rad)','FontSize',FS_n,'FontName',FN);
    else
        axBR = axes(fig_a,'Units','normalized','Position',pos_b, ...
            'YAxisLocation','right','Color','none','XTick',[]);
        xlim(axBR,xlims); ylim(axBR,V_ylim_sh);
        axBR.YColor=S.grey; axBR.YTick=[0, V0];
        axBR.YTickLabel={'0','1.0'};
        axBR.FontSize=FS_n; axBR.FontName=FN; axBR.XAxis.Visible='off';
        ylabel(axBR,'\itV\rm(\itx\rm) (eV)','FontSize',FS_n,'FontName',FN);
    end

    % Legend — when show_phi=0 the |psi|^2-only legend is right-aligned (NE)
    if show_phi
        if ~isempty(hb1) && ~isempty(hb2) && ~isempty(hph1) && ~isempty(hph2)
            legend(axB,[hb1,hb2,hph1,hph2],'|\psi_1|^2','|\psi_2|^2','\phi_1','\phi_2', ...
                'Location','northeast','NumColumns',2,'FontSize',FS_lbl,'FontName',FN, ...
                'Interpreter','tex','Box','off');
        elseif ~isempty(hb1) && ~isempty(hph1)
            lb_l='|\psi_1|^2'; ph_l='\phi_1';
            if is_coal; lb_l='|\psi_c|^2'; ph_l='\phi_c'; end
            legend(axB,[hb1,hph1],lb_l,ph_l, ...
                'Location','northeast','NumColumns',2,'FontSize',FS_lbl,'FontName',FN, ...
                'Interpreter','tex','Box','off');
        end
    else
        if ~isempty(hb1) && ~isempty(hb2)
            legend(axB,[hb1,hb2],'|\psi_1|^2','|\psi_2|^2', ...
                'Location','northeast','NumColumns',2,'FontSize',FS_lbl,'FontName',FN, ...
                'Interpreter','tex','Box','off');
        elseif ~isempty(hb1)
            lb_l='|\psi_1|^2'; if is_coal; lb_l='|\psi_c|^2'; end
            legend(axB,hb1,lb_l, ...
                'Location','northeast','FontSize',FS_lbl,'FontName',FN, ...
                'Interpreter','tex','Box','off');
        end
    end

    text(axB, 0.03, 0.97, '(b)', 'Units','normalized', ...
        'FontSize',FS_lbl,'FontName',FN,'FontWeight','normal', ...
        'HorizontalAlignment','left','VerticalAlignment','top');

    T_axis_pos     = pos_c;
    T_panel_letter = '(c)';

    end  % switch panel_mode

    % =====================================================
    % T(E) panel — identical layout across all modes,
    % always uses full E_ylim window
    % =====================================================
    axB_T = axes(fig_a,'Units','normalized','Position',T_axis_pos);
    hold(axB_T,'on'); box(axB_T,'on');
    plot(axB_T, fr.T_arr, E_vec, '-','Color','k','LineWidth',LW);
    if ~isempty(E1)
        plot(axB_T,[0 1],[E1 E1],':','Color',S.grey,'LineWidth',LW);
    end
    if ~isempty(E2)
        plot(axB_T,[0 1],[E2 E2],':','Color',S.grey,'LineWidth',LW);
    end
    % E/T annotations
    if ~isempty(E1)
        T1v = calc_T_3b(E1, fr.V, fr.dL, fr.N, m, echarge, hbar);
        if is_coal
            e1s = sprintf('\\itE\\rm_c = %.2f eV', E1);
            t1s = sprintf('\\itT\\rm(\\itE\\rm_c) = %.2f', T1v);
        else
            e1s = sprintf('\\itE\\rm_1 = %.2f eV', E1);
            t1s = sprintf('\\itT\\rm(\\itE\\rm_1) = %.2f', T1v);
        end
        text(axB_T, 0.05, 0.45, [e1s '   ' t1s], 'Units','normalized', ...
            'VerticalAlignment','bottom','HorizontalAlignment','left', ...
            'FontSize',FS_lbl,'FontName',FN,'Color','k');
    end
    if ~isempty(E2)
        T2v = calc_T_3b(E2, fr.V, fr.dL, fr.N, m, echarge, hbar);
        text(axB_T, 0.05, 0.55, [sprintf('\\itE\\rm_2 = %.2f eV',E2) ...
            '   ' sprintf('\\itT\\rm(\\itE\\rm_2) = %.2f',T2v)], ...
            'Units','normalized','VerticalAlignment','bottom','HorizontalAlignment','left', ...
            'FontSize',FS_lbl,'FontName',FN,'Color','k');
    end
    if is_tdrop
        text(axB_T, 0.50, 0.1, 'Transmission drops', 'Units','normalized', ...
            'FontSize',FS_text,'FontName',FN,'Color',col_tdrop, ...
            'HorizontalAlignment','center','VerticalAlignment','bottom','Interpreter','none');
    elseif is_coal
        text(axB_T, 0.50, 0.1, 'Coalescence', 'Units','normalized', ...
            'FontSize',FS_text,'FontName',FN,'Color',col_coal, ...
            'HorizontalAlignment','center','VerticalAlignment','bottom','Interpreter','none');
    end
    xlim(axB_T,[0 1]); ylim(axB_T, E_ylim);
    axB_T.XTick=[0 0.5 1];
    axB_T.YTick=linspace(E_ylim(1),E_ylim(2),4);
    axB_T.YTickLabel=arrayfun(@(v)sprintf('%.2f',v),axB_T.YTick,'UniformOutput',false);
    axB_T.FontSize=FS_n; axB_T.FontName=FN;
    xlabel(axB_T,'Transmission, \itT','FontSize',FS_n,'FontName',FN);
    ylabel(axB_T,'Energy, \itE\rm (eV)','FontSize',FS_n,'FontName',FN);
    text(axB_T, 0.03, 0.97, T_panel_letter, 'Units','normalized', ...
        'FontSize',FS_lbl,'FontName',FN,'FontWeight','normal', ...
        'HorizontalAlignment','left','VerticalAlignment','top');

    % =====================================================
    % HEADER  (title + param line)
    % =====================================================
    axHdr = axes(fig_a,'Units','normalized','Position',hdr_pos, ...
        'Visible','off','XTick',[],'YTick',[],'Color','none', ...
        'XLim',[0 1],'YLim',[-0.3 1]);

    % Title: "Increasing Lb2" — bold, only L italic (matches anim3 style)
    text(axHdr, 0.00, hdr_y_title, '\bfIncreasing \itL\rm_{\bfb2}', ...
        'Units','data','Interpreter','tex', ...
        'FontSize',FS_stmt,'FontName',FN, ...
        'HorizontalAlignment','left','VerticalAlignment','middle', ...
        'FontWeight','bold','Color',[0 0 0],'Clipping','off');

    % Param header — Lb2 (varying) magenta, big gap to fixed group;
    % order: Lb's | Lw's | Vb's. All length units nm; Vb in eV.
    mg = '{\color[rgb]{0.75,0,0.75}';
    rb = '}';
    if strcmpi(panel_mode,'all')
        fmt_L = '%.3f';  fmt_V = '%.3f';
    else
        fmt_L = '%.2f';  fmt_V = '%.2f';
    end
    big_gap   = '               ';   % between Lb2 and the rest
    small_gap = '     ';        % between the fixed groups

    Lb2_tok = [mg sprintf(['\\itL\\rm_{b2}=' fmt_L ' nm'], fr.Lb2*1e9) rb];
    Lb_fix  = sprintf(['\\itL\\rm_{b1}=\\itL\\rm_{b3}=' fmt_L ' nm'], Lb1_fix*1e9);
    Lw_grp  = sprintf(['\\itL\\rm_{w1}=\\itL\\rm_{w2}=' fmt_L ' nm'], Lw_fix*1e9);
    Vb_grp  = sprintf(['\\itV\\rm_b=\\itV\\rm_0=' fmt_V ' eV'], V0);

    hdr_str = [Lb2_tok big_gap Lb_fix small_gap Lw_grp small_gap Vb_grp];
    text(axHdr, 0.50, hdr_y_par, hdr_str, ...
        'Units','data','Interpreter','tex', ...
        'FontSize',FS_par,'FontName',FN,'FontWeight','normal', ...
        'HorizontalAlignment','center','VerticalAlignment','middle', ...
        'Clipping','off');

    % Capture — anim2 style: pixel-lock, even-pixel frame, crop to ref_sz
    fig_a.Units = 'pixels';
    fig_a.Position(3:4) = fig_px;
    fig_a.Units = 'inches';
    drawnow; drawnow;   % two drawnows flush pending resize events

    if save_video
        frame    = getframe(fig_a);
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
    fprintf('  Frame %d/%d  Lb2=%.3f nm  nres=%d\n', fseq, nTotal, fr.Lb2*1e9, nres);
end

if save_video && ~isempty(vobj)
    close(vobj);
    fprintf('AVI saved: %s\n', out_name);


% --- Caption -------------------------------------------------------------
cap = sprintf(['Animation sweeping $L_{\\rm b2}$ from %.3g to %.3g\\,nm ' ...
    'for a symmetric triple-barrier RTS ' ...
    '($L_{\\rm b1}=L_{\\rm b3}=%.3g$\\,nm, $L_{\\rm w}=%.3g$\\,nm, ' ...
    '$V_0=%.3g$\\,eV, $m^*=1.0\\,m_0$). ' ...
    'Coalescence occurs at $L_{\\rm b2}=%.4f$\\,nm. ' ...
    'Panel mode: %s. Run mode: %s. ' ...
    'Generated by \\texttt{anim1\\_sym\\_Lth.m}.'], ...
    sweepMin*1e9, sweepMax*1e9, Lb1_fix*1e9, Lw_fix*1e9, V0, ...
    Lth_known*1e9, panel_mode, run_mode);
fid = fopen(fullfile(out_anim, [strrep(mp4_name,out_anim,'') '_caption.txt']), 'w');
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

% --- LOCAL HELPERS ---------------------------
function [N, dL, V] = build_grid_3b(Lb1,Lb2,Lb3,Lw1,Lw2,V01,V02,V03,Vw0,Vw1,Vw2,lead_L,lead_R)
    seg     = 20;
    regions = {lead_L,Vw0; Lb1,V01; Lw1,Vw1; Lb2,V02; Lw2,Vw2; Lb3,V03; lead_R,Vw0};
    nReg    = size(regions,1);
    N       = nReg*seg;  dL = zeros(1,N);  V = zeros(1,N);
    for r = 1:nReg
        idx     = (r-1)*seg+(1:seg);
        dL(idx) = regions{r,1}/seg;
        V(idx)  = regions{r,2};
    end
end

function T = calc_T_3b(E_val, V, dL, N, m, echarge, hbar)
    k = zeros(1,N);
    for i = 1:N
        if E_val >= V(i); k(i) =  sqrt(2*echarge*m*(E_val-V(i)))/hbar;
        else;             k(i) = -1i*sqrt(2*echarge*m*(V(i)-E_val))/hbar;
        end
    end
    bigP = eye(2);
    for n = 1:(N-1); bigP = bigP * tmat_3b(k(n),k(n+1),dL(n)); end
    T = abs(1/bigP(1,1))^2;
end

function p = tmat_3b(kn,kn1,dl)
    r=kn1/kn; ec=exp(-1i*kn*dl); ed=exp(1i*kn*dl);
    p=0.5*[(1+r)*ec,(1-r)*ec;(1-r)*ed,(1+r)*ed];
end

function psi = compute_psi_3b(E_probe, V, dL, N, x_seg, nPts, m, echarge, hbar)
    k = zeros(1,N);
    for i = 1:N
        if E_probe >= V(i); k(i) =  sqrt(2*echarge*m*(E_probe-V(i)))/hbar;
        else;               k(i) = -1i*sqrt(2*echarge*m*(V(i)-E_probe))/hbar;
        end
    end
    bigP = eye(2);
    for n = 1:(N-1); bigP = bigP * tmat_3b(k(n),k(n+1),dL(n)); end
    B_r = bigP(2,1)/bigP(1,1);
    C = zeros(1,N); D = zeros(1,N); C(1)=1; D(1)=B_r;
    for n = 1:(N-1)
        CD = tmat_3b(k(n),k(n+1),dL(n))\[C(n);D(n)];
        C(n+1)=CD(1); D(n+1)=CD(2);
    end
    x_d = linspace(x_seg(1),x_seg(end),nPts); psi = zeros(1,nPts);
    for ip = 1:nPts
        x=x_d(ip); seg=N;
        for s=1:(N-1); if x<=x_seg(s+1); seg=s; break; end; end
        x0s=x_seg(seg);
        psi(ip)=C(seg)*exp(1i*k(seg)*(x-x0s))+D(seg)*exp(-1i*k(seg)*(x-x0s));
    end
end

function n_inc = psi_lead_norm_3b(psi_d, x_seg, lead_L)
    nPts=numel(psi_d); x_f=linspace(x_seg(1),x_seg(end),nPts);
    mask=x_f>=(x_seg(1)+0.25*lead_L)&x_f<=(x_seg(1)+0.75*lead_L);
    if sum(mask)<4; mask=x_f<(x_seg(1)+lead_L); end
    n_inc=sqrt(mean(abs(psi_d(mask)).^2));
    if n_inc<1e-30; n_inc=1; end
end

function n_inc = psi_inc_norm_3b(psi_d, x_seg, lead_L)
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
        n_inc = sqrt(mean(abs(psi_d).^2));
    else
        n_inc = sqrt(2) * sqrt(mean(abs(psi_d(mask)).^2));
    end
    if n_inc < 1e-30; n_inc = 1; end
end