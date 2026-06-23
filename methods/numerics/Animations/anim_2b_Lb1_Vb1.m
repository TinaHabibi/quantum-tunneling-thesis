% anim_2b_Lb1_Vb1.m
% Asymmetric double-barrier RTS — Lb1 / Vb1 narrative.
%
%   Stage 1 : sweep Lb1  0.40 → 0.20 nm  (Vb1 fixed at 1.00 eV)
%             title "Increasing asymmetry"
%             T(E1) drops as the structure becomes asymmetric.
%             Statement on T panel: "Transmission drops"  (blue).
%   Pause   : hold at the end of stage 1 to let the drop register.
%   Stage 2 : sweep Vb1  1.00 → 2.21 eV  (Lb1 fixed at 0.20 nm)
%             title "Compensating with Vb1"
%             Vb1 is raised to compensate for the thinner barrier;
%             unity transmission returns when T(E1) reaches the
%             restoration threshold.
%             Statement on T panel: switches to "Unity transmission"
%             (magenta) once T(E1) >= T_restore_thresh.
%
% Fixed parameters: Lb2 = 0.40 nm, Vb2 = 1.00 eV, Lw = 0.60 nm, m* = 1.0 m0.
%
% Panels:
%   (a) Re{psi} / Im{psi}            (V on right axis, grey)
%   (b) |psi|^2                      (V on right axis, grey; phi if show_phi)
%   (c) T(E)                         (with E1 / T(E1) labels and statement)
%
% Output: anim_2b_Lb1_Vb1.mp4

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

% --- Output directories --------------------------------------------------
out_anim = fullfile(pwd, 'Animations');
if ~exist(out_anim, 'dir'); mkdir(out_anim); end

LW = S.lineWidth;
FN = S.fontName;

% Font sizes (unified hierarchy)
FS_n    = 18;   % axes / ticks / axis labels
FS_par  = 16;   % header param text
FS_stmt = 20;   % header title
FS_lbl  = 15;   % E/T labels, panel letters, legends
FS_text = 18;   % statement text on T panel

% --- USER OPTIONS ----------------------------
run_mode    = 'final';    % 'test' or 'final'
save_video  = true;
fig_visible = 'on';
show_phi    = 0;         % 1 = plot phi(x) on right axis of |psi|^2 panel; 0 = grey V(x)

% Statement-text threshold: switch to "Unity transmission" (magenta)
% once T at the tracked resonance reaches this level during stage 2.
T_restore_thresh = 0.95;

% E/T label y positions (normalized axes coords, panel c)
lbl_y_E1 = 0.02;   lbl_y_T1 = 0.02;
lbl_x_E  = 0.05;   lbl_x_T  = 0.55;

% Panel letter positions
panelA_xy = [0.03 0.97];
panelB_xy = [0.03 0.97];
panelC_xy = [0.03 0.97];

% Header positions (normalized in header axis with YLim=[-0.3, 1])
hdr_title = [0.00, 0.80];
hdr_par   = [0.00, 0.10];

% ---------------------------------------------------------------------
% MODE
% ---------------------------------------------------------------------
switch lower(run_mode)
    case 'test'
        nF_lb1     = 10;
        np_pause_m = 12;     % mid-pause after stage 1 (hold the drop on screen)
        nF_vb1     = 10;
        np_pre     = 3;
        np_end     = 3;
        anim_fps   = 8;
        nE         = 2000;
        nPsi       = 400;
        out_name   = fullfile(out_anim,'anim_2b_Lb1_Vb1_TEST.avi');
        mp4_name   = fullfile(out_anim,'anim_2b_Lb1_Vb1_TEST.mp4');

    case 'final'
        nF_lb1     = 60;
        np_pause_m = 60;
        nF_vb1     = 72;
        np_pre     = 20;
        np_end     = 40;
        anim_fps   = 12;
        nE         = 6000;
        nPsi       = 1200;
        out_name   = fullfile(out_anim,'anim_2b_Lb1_Vb1.avi');
        mp4_name   = fullfile(out_anim,'anim_2b_Lb1_Vb1.mp4');

    otherwise
        error('run_mode must be ''test'' or ''final''.');
end

% --- PHYSICAL CONSTANTS ----------------------
hbar    = 1.0545715e-34;
echarge = 1.6021764e-19;
m0      = 9.109382e-31;
m       = 1.0*m0;

% --- STRUCTURE PARAMETERS --------------------
Lw       = 0.60e-9;
Lb2_fix  = 0.40e-9;
Vb2_fix  = 1.00;        % eV
lead_L   = 1.00e-9;
lead_R   = 1.00e-9;

Lb1_start = 0.40e-9;
Lb1_end   = 0.20e-9;
Vb1_start = 1.00;
Vb1_end   = 2.21;

Vb_max_global = max(Vb1_end, Vb2_fix);
Emax          = Vb_max_global * 1.40;
E_plot_win    = [0, Vb_max_global];          % T(E) panel y-axis
V_ylim_shared = [0, Vb_max_global*1.10];

% FRAME SCHEDULE
%   1. pre-pause at start (Lb1=0.40, Vb1=1.00)
%   2. stage 1: Lb1  Lb1_start → Lb1_end   (Vb1 fixed)
%   3. mid-pause (T has dropped — let "Transmission drops" register)
%   4. stage 2: Vb1  Vb1_start → Vb1_end   (Lb1 fixed at Lb1_end)
%   5. final hold at restored unity transmission
push_frame = @(stage,Lb1,Vb1) struct( ...
    'stage',stage,'Lb1',Lb1,'Lb2',Lb2_fix, ...
    'Vb1',Vb1,'Vb2',Vb2_fix,'Lw',Lw);

smooth = @(t) t.^2 .* (3 - 2.*t);

frames_p = {};

% 1. pre-pause
for kk = 1:np_pre
    frames_p{end+1} = push_frame(1, Lb1_start, Vb1_start);
end

% 2. stage 1: Lb1 sweep
t_lin1 = linspace(0,1,nF_lb1);
for kk = 1:nF_lb1
    t = smooth(t_lin1(kk));
    frames_p{end+1} = push_frame(1, ...
        Lb1_start + t*(Lb1_end - Lb1_start), Vb1_start);
end

% 3. mid-pause at end of stage 1
for kk = 1:np_pause_m
    frames_p{end+1} = push_frame(1, Lb1_end, Vb1_start);
end

% 4. stage 2: Vb1 sweep
t_lin2 = linspace(0,1,nF_vb1);
for kk = 1:nF_vb1
    t = smooth(t_lin2(kk));
    frames_p{end+1} = push_frame(2, Lb1_end, ...
        Vb1_start + t*(Vb1_end - Vb1_start));
end

% 5. final hold
for kk = 1:np_end
    frames_p{end+1} = frames_p{end};
end

nFrames = numel(frames_p);

% ---------------------------------------------------------------------
% PRECOMPUTE PHYSICS
% ---------------------------------------------------------------------
fprintf('Pre-computing %d frames...\n', nFrames);

frames = struct([]);
E1_prev = [];
% Energy step for tracking — modest window allows the resonance to
% drift smoothly without locking onto unrelated peaks.
track_window = 0.030;   % eV

for iF = 1:nFrames
    fp = frames_p{iF};

    [N,dL,V] = build_grid_2b(fp.Lb1,fp.Lb2,fp.Lw, ...
        fp.Vb1,fp.Vb2, lead_L,lead_R);

    x_seg = [0 cumsum(dL)];
    E_arr = linspace(1e-4, Emax, nE);
    T_arr = zeros(1,nE);
    for iE = 1:nE
        T_arr(iE) = calc_T(E_arr(iE),V,dL,N,m,echarge,hbar);
    end

    % Find the lowest local maximum of T(E)
    locs_all = find(T_arr(2:end-1) > T_arr(1:end-2) & ...
                    T_arr(2:end-1) > T_arr(3:end)) + 1;
    E_all = E_arr(locs_all);

    if isempty(E1_prev)
        % Seed from the lowest peak
        if ~isempty(E_all)
            E1_new = E_all(1);
        else
            [~,im] = max(T_arr); E1_new = E_arr(im);
        end
    else
        % Track nearest peak to previous E1, fall back to peak of T_arr
        E1_new = E1_prev;
        if ~isempty(E_all)
            [d1,i1] = min(abs(E_all - E1_prev));
            if d1 <= track_window
                E1_new = E_all(i1);
            end
        end
    end

    E1_prev = E1_new;

    psi1 = compute_psi(E1_new,V,dL,N,x_seg,nPsi,m,echarge,hbar);

    x_nm = linspace(0,x_seg(end)*1e9,nPsi);
    x_mid = 0.5*(x_nm(1)+x_nm(end));
    x_nm = x_nm - x_mid;
    x_edges_nm = x_seg*1e9 - x_mid;

    fprintf('frame %d: E1 = %.3f eV  T(E1) = %.3f\n', ...
        iF, E1_new, calc_T(E1_new,V,dL,N,m,echarge,hbar));

    frames(iF).stage = fp.stage;
    frames(iF).Lb1   = fp.Lb1;   frames(iF).Lb2 = fp.Lb2;
    frames(iF).Vb1   = fp.Vb1;   frames(iF).Vb2 = fp.Vb2;
    frames(iF).Lw    = fp.Lw;
    frames(iF).N   = N;     frames(iF).dL  = dL;   frames(iF).V = V;
    frames(iF).x_seg = x_seg;
    frames(iF).x_nm = x_nm;
    frames(iF).x_edges_nm = x_edges_nm;
    frames(iF).E_arr = E_arr;
    frames(iF).T_arr = T_arr;
    frames(iF).E1    = E1_new;
    frames(iF).psi1  = psi1;
end

% ---------------------------------------------------------------------
% NORMALIZE — incident amplitude = 1
% ---------------------------------------------------------------------
for iF = 1:nFrames
    if ~isempty(frames(iF).psi1)
        n1 = psi_inc_norm(frames(iF).psi1, frames(iF).x_seg, lead_L);
        frames(iF).psi1 = frames(iF).psi1 / max(n1, 1e-30);
    end
end

% ---------------------------------------------------------------------
% GLOBAL AXIS LIMITS
% ---------------------------------------------------------------------
psi_pk  = 0;
mag2_pk = 0;
phi_lo  =  Inf;
phi_hi  = -Inf;
for iF = 1:nFrames
    psi_pk  = max(psi_pk,  max(abs(frames(iF).psi1)));
    mag2_pk = max(mag2_pk, max(abs(frames(iF).psi1).^2));
    phi1    = unwrap(angle(frames(iF).psi1));
    phi_lo  = min(phi_lo, min(phi1));
    phi_hi  = max(phi_hi, max(phi1));
end
if ~isfinite(psi_pk)  || psi_pk  <= 0, psi_pk  = 1; end
if ~isfinite(mag2_pk) || mag2_pk <= 0, mag2_pk = 1; end
if ~isfinite(phi_lo)  || ~isfinite(phi_hi) || phi_hi <= phi_lo
    phi_lo = -1; phi_hi = 1;
end

psi_ylim   = [-1.30*psi_pk, 1.30*psi_pk];
psi2_ylim  = [0, mag2_pk*1.15];
phi_rng    = max(phi_hi - phi_lo, 1e-6);
phi_ylim   = [phi_lo - 0.12*phi_rng, phi_hi + 0.12*phi_rng];

psi_ticks  = unique(round(linspace(psi_ylim(1), psi_ylim(2), 5), 1));
psi2_ticks = unique([0, round(mag2_pk,1)]);
psi2_ticks = psi2_ticks(psi2_ticks >= 0 & psi2_ticks <= psi2_ylim(2));

% ---------------------------------------------------------------------
% LAYOUT  (matches anim2 / anim4)
% ---------------------------------------------------------------------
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

pw = sp_W   / fig_W;
ph = sp_H   / fig_H;
gp = sp_gap / fig_W;
x0 = left_in / fig_W;
y0 = bot_in  / fig_H;

pos = cell(1,3);
for k = 1:3
    pos{k} = [x0 + (k-1)*(pw+gp), y0, pw, ph];
end

hdr_y   = (bot_in + sp_H + gap_h_in) / fig_H;
hdr_h   = hdr_h_in / fig_H;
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
    'XTick',[],'YTick',[],'Color','none', ...
    'XLim',[0 1],'YLim',[-0.3 1]);
drawnow;

vobj   = [];
ref_sz = [];
if save_video
    fprintf('Writing AVI: %s\n', out_name);
end

% --- RENDER LOOP -----------------------------
for iF = 1:nFrames
    fr = frames(iF);

    clf(fig);
    fig.Color = 'w';
    fig.Units = 'pixels';
    fig.Position(3:4) = fig_px;
    fig.Units = 'inches';
    axHdr = axes(fig, ...
        'Units','normalized','Position',hdr_pos, ...
        'Visible','off','XTick',[],'YTick',[],'Color','none', ...
        'XLim',[0 1],'YLim',[-0.3 1]);

    E1 = fr.E1;
    T1 = calc_T(E1,fr.V,fr.dL,fr.N,m,echarge,hbar);

    % --------------------------------------------------------
    % V(x) staircase + barrier spans
    % --------------------------------------------------------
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
    in_b = false; bl = 0;
    for n = 1:Nv
        if fr.V(n) > 0 && ~in_b
            bl = x_en(n); in_b = true;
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
    % (a) Re/Im psi  +  V on right axis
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

    h1re = plot(axA,fr.x_nm,real(fr.psi1),'-','Color',S.blue,'LineWidth',LW);
    h1im = plot(axA,fr.x_nm,imag(fr.psi1),'-','Color',S.red,'LineWidth',LW);
    legend(axA,[h1re,h1im],'\Re\{\psi_1\}','\Im\{\psi_1\}', ...
        'Location','northeast','NumColumns',2, ...
        'FontSize',FS_lbl,'FontName',FN,'Box','off');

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
        'Units','normalized','Position',pos{1}, ...
        'YAxisLocation','right','Color','none','XTick',[]);
    xlim(axAR,xlims); ylim(axAR,V_ylim_shared);
    axAR.YColor    = S.grey;
    axAR.YTick     = vb_tks;
    axAR.YTickLabel= arrayfun(@(v)sprintf('%.1f',v),vb_tks,'UniformOutput',false);
    axAR.FontSize  = FS_n;
    axAR.FontName  = FN;
    axAR.XAxis.Visible = 'off';
    ylabel(axAR,'\itV\rm(\itx\rm) (eV)','FontSize',FS_n,'FontName',FN);

    text(axA,panelA_xy(1),panelA_xy(2),'(a)', ...
        'Units','normalized','HorizontalAlignment','left','VerticalAlignment','top', ...
        'FontSize',FS_lbl,'FontName',FN);

    % ============================================================
    % (b) |psi|^2  +  V (right axis grey, or phi if show_phi)
    % ============================================================
    axB = axes(fig,'Units','normalized','Position',pos{2});
    hold(axB,'on'); box(axB,'on');

    v2p2 = @(v) psi2_ylim(1) + (v/V_ylim_shared(2))*(psi2_ylim(2)-psi2_ylim(1));
    if ~isempty(bspans)
        draw_barrier_fills(axB,bspans(:,1:2),v2p2(0),arrayfun(v2p2,bspans(:,3)'),S.llgrey);
    end
    plot(axB,xV,arrayfun(v2p2,VV),'-','Color',S.grey,'LineWidth',max(LW-0.3,0.5));

    if ~isempty(E1)
        plot(axB,xlims,[v2p2(E1) v2p2(E1)],':','Color',S.grey,'LineWidth',LW-0.1);
    end

    hb1 = plot(axB,fr.x_nm,abs(fr.psi1).^2,'-','Color',S.purple,'LineWidth',LW);

    xlim(axB,xlims);
    ylim(axB,psi2_ylim);
    axB.XTick = x_ticks;
    axB.YTick = psi2_ticks;
    axB.YTickLabel = arrayfun(@(v)sprintf('%g',v),psi2_ticks,'UniformOutput',false);
    axB.FontSize = FS_n;
    axB.FontName = FN;
    xlabel(axB,'Position, \itx\rm (nm)','FontSize',FS_n,'FontName',FN);
    ylabel(axB,'|\psi|^2 (norm.)','FontSize',FS_n,'FontName',FN);

    % Right axis: V(x) grey when phi off; phi(x) when show_phi=1
    axBR = axes(fig, ...
        'Units','normalized','Position',pos{2}, ...
        'YAxisLocation','right','Color','none','XTick',[]);
    hold(axBR,'on');
    hphi1 = [];
    if show_phi
        hphi1 = plot(axBR,fr.x_nm,unwrap(angle(fr.psi1)), ...
            '-','Color',S.green,'LineWidth',LW);
        xlim(axBR,xlims); ylim(axBR,phi_ylim);
        axBR.YColor = [0 0 0];
        axBR.FontSize = FS_n; axBR.FontName = FN;
        axBR.XAxis.Visible = 'off';
        ylabel(axBR,'\phi(\itx\rm) (rad)','FontSize',FS_n,'FontName',FN);
    else
        xlim(axBR,xlims); ylim(axBR,V_ylim_shared);
        axBR.YColor    = S.grey;
        axBR.YTick     = vb_tks;
        axBR.YTickLabel= arrayfun(@(v)sprintf('%.1f',v),vb_tks,'UniformOutput',false);
        axBR.FontSize  = FS_n; axBR.FontName = FN;
        axBR.XAxis.Visible = 'off';
        ylabel(axBR,'\itV\rm(\itx\rm) (eV)','FontSize',FS_n,'FontName',FN);
    end

    if show_phi
        legend(axB,[hb1,hphi1],'|\psi_1|^2','\phi_1', ...
            'Location','northeast','NumColumns',2, ...
            'FontSize',FS_lbl,'FontName',FN,'Box','off');
    else
        legend(axB,hb1,'|\psi_1|^2', ...
            'Location','northeast', ...
            'FontSize',FS_lbl,'FontName',FN,'Box','off');
    end

    text(axB,panelB_xy(1),panelB_xy(2),'(b)', ...
        'Units','normalized','HorizontalAlignment','left','VerticalAlignment','top', ...
        'FontSize',FS_lbl,'FontName',FN);

    % ============================================================
    % (c) T(E)  + statement text
    % ============================================================
    axC = axes(fig,'Units','normalized','Position',pos{3});
    hold(axC,'on'); box(axC,'on');

    plot(axC,fr.T_arr,fr.E_arr,'-','Color','k','LineWidth',LW);

    if ~isempty(E1)
        plot(axC,[0 1],[E1 E1],':','Color',S.grey,'LineWidth',LW-0.1, ...
            'HandleVisibility','off');
        text(axC,lbl_x_E,lbl_y_E1,sprintf('\\itE\\rm_1 = %.2f eV',E1), ...
            'Units','normalized', ...
            'HorizontalAlignment','left','VerticalAlignment','bottom', ...
            'FontSize',FS_lbl,'FontName',FN);
        text(axC,lbl_x_T,lbl_y_T1,sprintf('\\itT\\rm(\\itE\\rm_1) = %.2f',T1), ...
            'Units','normalized', ...
            'HorizontalAlignment','left','VerticalAlignment','bottom', ...
            'FontSize',FS_lbl,'FontName',FN);
    end

    % --------------------------------------------------------
    % Statement text logic
    %   Stage 1 (Lb1 sweep): "Transmission drops" once T(E1) clearly
    %     below unity — appears as soon as the structure is asymmetric.
    %   Mid-pause (still stage==1, after sweep): same message persists.
    %   Stage 2 (Vb1 sweep): "Unity transmission" (magenta) appears
    %     once T(E1) >= T_restore_thresh (the impedance-match point);
    %     before that, "Transmission drops" still shows in blue.
    % --------------------------------------------------------
    if fr.stage == 1
        if T1 < 0.95
            stmt_str = 'Transmission drops';
            stmt_col = S.blue;
        else
            stmt_str = '';
        end
    else
        if T1 >= T_restore_thresh
            stmt_str = 'Transmission restored';
            stmt_col = S.magenta;
        else
            stmt_str = 'Transmission drops';
            stmt_col = S.blue;
        end
    end
    if ~isempty(stmt_str)
        text(axC,0.60,0.32,stmt_str, ...
            'Units','normalized', ...
            'HorizontalAlignment','center','VerticalAlignment','middle', ...
            'FontSize',FS_text,'FontName',FN,'Color',stmt_col, ...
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
    % HEADER  (title varies by stage; param line varies per frame)
    % ============================================================
    if fr.stage == 1
        title_str = '\bfBreaking Symmetry with \itL\rm_{\bfb1}';
    else
        title_str = '\bfCompensating with \itV\rm_{\bfb1}';
    end

    text(axHdr,hdr_title(1),hdr_title(2),title_str, ...
        'Units','data', ...
        'FontSize',FS_stmt,'FontName',FN, ...
        'Interpreter','tex', ...
        'HorizontalAlignment','left','VerticalAlignment','middle', ...
        'Clipping','off');

    % Param line: varying parameter(s) in magenta with a wide leading gap;
    % fixed groups follow in Lb | Lw | Vb order.
    mg = '{\color[rgb]{0.75,0,0.75}';
    rb = '}';

    if fr.stage == 1
        % Lb1 varies; Vb1 fixed at start value
        var_tok  = [mg sprintf('\\itL\\rm_{b1}=%.3f nm', fr.Lb1*1e9) rb];
        Lb_fix   = sprintf('\\itL\\rm_{b2}=%.3f nm',     fr.Lb2*1e9);
        Lw_grp   = sprintf('\\itL\\rm_w=%.3f nm',        fr.Lw*1e9);
        Vb_grp   = sprintf('\\itV\\rm_{b1}=\\itV\\rm_{b2}=%.3f eV', fr.Vb1);
    else
        % Vb1 varies; Lb1 fixed at end-of-stage-1 value
        var_tok  = [mg sprintf('\\itV\\rm_{b1}=%.3f eV', fr.Vb1) rb];
        Lb_fix   = sprintf('\\itL\\rm_{b1}=%.3f nm,  \\itL\\rm_{b2}=%.3f nm', ...
            fr.Lb1*1e9, fr.Lb2*1e9);
        Lw_grp   = sprintf('\\itL\\rm_w=%.3f nm', fr.Lw*1e9);
        Vb_grp   = sprintf('\\itV\\rm_{b2}=%.3f eV', fr.Vb2);
    end

    big_gap   = '          ';
    small_gap = '     ';
    par_str = [var_tok big_gap Lb_fix small_gap Lw_grp small_gap Vb_grp];

    text(axHdr, 0.50, hdr_par(2), par_str, ...
        'Units','data', ...
        'FontSize',FS_par,'FontName',FN, ...
        'Interpreter','tex', ...
        'HorizontalAlignment','center','VerticalAlignment','middle', ...
        'Clipping','off');

    % ============================================================
    % CAPTURE
    % ============================================================
    fig.Units = 'pixels';
    fig.Position(3:4) = fig_px;
    fig.Units = 'inches';
    drawnow; drawnow;

    if save_video
        try
            frame = getframe(fig);
        catch
            pause(0.05); drawnow;
            frame = getframe(fig);
        end
        im_frame = frame2im(frame);
        h = size(im_frame,1);  w = size(im_frame,2);
        h = h - mod(h,2);      w = w - mod(w,2);
        im_frame = im_frame(1:h, 1:w, :);
        if isempty(vobj)
            vobj = VideoWriter(out_name,'Uncompressed AVI');
            vobj.FrameRate = anim_fps;
            open(vobj);
            ref_sz = [h, w];
        end
        % Crop excess or pad short, both directions handled
        if any([h w] ~= ref_sz)
            buf = uint8(255*ones(ref_sz(1), ref_sz(2), 3, 'uint8'));
            rr  = min(h, ref_sz(1));
            cc  = min(w, ref_sz(2));
            buf(1:rr, 1:cc, :) = im_frame(1:rr, 1:cc, :);
            im_frame = buf;
        end
        writeVideo(vobj, im_frame);
    end

    fprintf('Rendered frame %d/%d   stage=%d   Lb1=%.3f nm   Vb1=%.3f eV   T1=%.3f\n', ...
        iF, nFrames, fr.stage, fr.Lb1*1e9, fr.Vb1, T1);
end

if save_video && ~isempty(vobj)
    close(vobj);
    fprintf('AVI saved: %s\n', out_name);


% --- Caption -------------------------------------------------------------
cap = sprintf(['Animation: asymmetric double-barrier RTS. ' ...
    'Stage 1: sweep $L_{\\rm b1}$ from %.2f to %.2f\\,nm (transmission drops). ' ...
    'Stage 2: raise $V_{\\rm b1}$ from %.2f to %.2f\\,eV (unity restored). ' ...
    '$L_{\\rm b2}=%.2f$\\,nm, $V_{\\rm b2}=%.2f$\\,eV, $L_{\\rm w}=%.2f$\\,nm. ' ...
    'Generated by \\texttt{anim\\_2b\\_Lb1\\_Vb1.m}. Run mode: %s.'], ...
    Lb1_start*1e9, Lb1_end*1e9, Vb1_start, Vb1_end, Lb2_fix*1e9, Vb2_fix, Lw_fix*1e9, run_mode);
fid = fopen(fullfile(out_anim, 'anim_2b_Lb1_Vb1_caption.txt'), 'w');
fprintf(fid, '%s\n', cap); fclose(fid);
    % Convert to mp4 via ffmpeg
    ffmpeg_candidates = {'/opt/homebrew/bin/ffmpeg','/usr/local/bin/ffmpeg','/usr/bin/ffmpeg'};
    ffmpeg_bin = '';
    for ic = 1:numel(ffmpeg_candidates)
        if exist(ffmpeg_candidates{ic},'file')
            ffmpeg_bin = ffmpeg_candidates{ic}; break;
        end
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
        fprintf('  ffmpeg -y -i "%s" -c:v libx264 -pix_fmt yuv420p -crf 18 "%s"\n', ...
            out_name, mp4_name);
    end
end

% ---------------------------------------------------------------------
% LOCAL FUNCTIONS
% ---------------------------------------------------------------------
function draw_barrier_fills(ax, spans, y_lo, y_hi_vec, fc)
    if isempty(spans), return; end
    if isscalar(y_hi_vec)
        y_hi_vec = repmat(y_hi_vec,size(spans,1),1);
    end
    for ib = 1:size(spans,1)
        xl = spans(ib,1);  xr = spans(ib,2);  yh = y_hi_vec(ib);
        patch(ax,[xl xr xr xl],[y_lo y_lo yh yh],fc, ...
            'EdgeColor','none','FaceAlpha',0.35,'HandleVisibility','off');
    end
end

function [N,dL,V] = build_grid_2b(Lb1,Lb2,Lw,Vb1,Vb2,lead_L,lead_R)
    seg = 20;
    regions = { ...
        lead_L,0; ...
        Lb1,Vb1; ...
        Lw,0; ...
        Lb2,Vb2; ...
        lead_R,0};
    nReg = size(regions,1);
    N    = nReg*seg;
    dL   = zeros(1,N);
    V    = zeros(1,N);
    for r = 1:nReg
        idx = (r-1)*seg + (1:seg);
        dL(idx) = regions{r,1}/seg;
        V(idx)  = regions{r,2};
    end
end

function T = calc_T(E_val,V,dL,N,m,echarge,hbar)
    k = compute_k(E_val,V,N,m,echarge,hbar);
    bigP = eye(2);
    for n = 1:(N-1)
        bigP = bigP * tmat(k(n),k(n+1),dL(n));
    end
    T = abs(1/bigP(1,1))^2;
end

function k = compute_k(E_val,V,N,m,echarge,hbar)
    k = zeros(1,N);
    for i = 1:N
        if E_val >= V(i)
            k(i) =  sqrt(2*echarge*m*(E_val - V(i))) / hbar;
        else
            k(i) = -1i*sqrt(2*echarge*m*(V(i) - E_val)) / hbar;
        end
    end
end

function p = tmat(kn,kn1,dl)
    r  = kn1/kn;
    ec = exp(-1i*kn*dl);
    ed = exp( 1i*kn*dl);
    p  = 0.5 * [(1+r)*ec, (1-r)*ec; ...
                (1-r)*ed, (1+r)*ed];
end

function psi = compute_psi(E_probe,V,dL,N,x_seg,nPts,m,echarge,hbar)
    k = compute_k(E_probe,V,N,m,echarge,hbar);
    bigP = eye(2);
    for n = 1:(N-1)
        bigP = bigP * tmat(k(n),k(n+1),dL(n));
    end
    B_r = bigP(2,1)/bigP(1,1);
    C = zeros(1,N);  D = zeros(1,N);
    C(1) = 1;        D(1) = B_r;
    for n = 1:(N-1)
        CD = tmat(k(n),k(n+1),dL(n)) \ [C(n); D(n)];
        C(n+1) = CD(1);  D(n+1) = CD(2);
    end
    x_d = linspace(x_seg(1),x_seg(end),nPts);
    psi = zeros(1,nPts);
    for ip = 1:nPts
        x = x_d(ip);
        sgi = N;
        for s = 1:(N-1)
            if x <= x_seg(s+1); sgi = s; break; end
        end
        x0s = x_seg(sgi);
        psi(ip) = C(sgi)*exp( 1i*k(sgi)*(x-x0s)) + ...
                  D(sgi)*exp(-1i*k(sgi)*(x-x0s));
    end
end

function n_inc = psi_inc_norm(psi_d,x_seg,lead_L)
% Normalize by incident amplitude only (far-left 10% of left lead).
% In that region psi ~ exp(ikx) with negligible reflection,
% so RMS ~ 1/sqrt(2) and sqrt(2)*RMS ~ 1.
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