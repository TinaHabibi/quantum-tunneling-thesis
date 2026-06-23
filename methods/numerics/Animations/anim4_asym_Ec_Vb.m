% anim4_asym_Ec_Vb.m
% Asymmetric coalescence narrative.
%   Act 1: symmetric reference (static hold)
%   Act 2: sweep all five lengths to break symmetry → "Coalescence is lost"
%   Act 3: sweep Lw2 to retune asymmetric well → "Coalescence is restored"
%
% Output: anim4_asym_Ec_Vb.mp4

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
show_phi    = 0;         % 1 = plot phi(x) on right axis of |psi|^2 panel; 0 = omit phi entirely

% E/T label positions (normalized axes coords, panel c)
lbl_y_E1 = 0.06;   lbl_y_T1 = 0.06;
lbl_y_E2 = 0.16;   lbl_y_T2 = 0.16;
lbl_x_E  = 0.05;   lbl_x_T  = 0.55;

% panel letter positions
panelA_xy = [0.03 0.97];
panelB_xy = [0.03 0.97];
panelC_xy = [0.03 0.97];

% header text y-positions (normalized within header axes, YLim=[-0.3 1])
hdr_title = [0.00, 0.80];
hdr_par   = [0.00, 0.10];
hdr_sub   = [0.00, 0.10];

% coalescence statement colors
col_coal_on  = [0.75 0 0.75];        % magenta — coalescence (re)stored
col_coal_off = [0    0.45 0.70];   % blue    — coalescence is lost

% ---------------------------------------------------------------------
% MODE
% ---------------------------------------------------------------------
switch lower(run_mode)
    case 'test'
        np_pre  = 6;
        nF_act2 = 12;
        np_mid2 = 8;
        nF_act3 = 12;
        np_end  = 6;
        anim_fps = 8;
        nE       = 1500;
        nPsi     = 300;
        out_name = fullfile(out_anim,'anim4_asym_Ec_Vb_TEST.avi');
        mp4_name = fullfile(out_anim,'anim4_asym_Ec_Vb_TEST.mp4');

    case 'final'
        np_pre  = 36;
        nF_act2 = 72;
        np_mid2 = 60;
        nF_act3 = 72;
        np_end  = 48;
        anim_fps = 12;
        nE       = 5000;
        nPsi     = 800;
        out_name = fullfile(out_anim,'anim4_asym_Ec_Vb.avi');
        mp4_name = fullfile(out_anim,'anim4_asym_Ec_Vb.mp4');

    otherwise
        error('run_mode must be ''test'' or ''final''.');
end

% ---------------------------------------------------------------------
% PHYSICS
% ---------------------------------------------------------------------
hbar    = 1.0545715e-34;
echarge = 1.6021764e-19;
m0      = 9.109382e-31;
m       = 1.0 * m0;

V0   = 1.00;
Vw0  = 0.0; Vw1 = 0.0; Vw2 = 0.0;
lead_L = 1.20e-9; lead_R = 1.20e-9;
E_min = 0.01; E_max = 1.10;
coal_dE = 0.008;

% ---------------------------------------------------------------------
% ACT ENDPOINTS
% ---------------------------------------------------------------------
% Act 1 (static) — Symmetric reference
a1_Lb1=0.75e-9;  a1_Lb2=2.95e-9;  a1_Lb3=0.75e-9;
a1_Lw1=0.065e-9; a1_Lw2=0.065e-9;

% Act 2 end — Breaking barrier symmetry
a2_Lb1=1.10e-9;  a2_Lb2=4.30e-9;  a2_Lb3=0.78e-9;
a2_Lw1=0.046e-9; a2_Lw2=0.046e-9;

% Act 3 end — Breaking well symmetry
a3_Lb1=1.10e-9;  a3_Lb2=4.30e-9;  a3_Lb3=0.78e-9;
a3_Lw1=0.046e-9; a3_Lw2=0.060e-9;

% ---------------------------------------------------------------------
% BUILD FRAME PARAMETER LIST
% ---------------------------------------------------------------------
smooth = @(t) t.^2.*(3-2.*t);
push_f = @(act,lbl,sub,Lb1,Lb2,Lb3,Lw1,Lw2) ...
    struct('act',act,'label',lbl,'sublabel',sub, ...
           'Lb1',Lb1,'Lb2',Lb2,'Lb3',Lb3,'Lw1',Lw1,'Lw2',Lw2);

fp = {};
% Act 1 static — Symmetric reference
for kk=1:np_pre
    fp{end+1}=push_f(1,'Symmetric reference','Coalescence', a1_Lb1,a1_Lb2,a1_Lb3,a1_Lw1,a1_Lw2);
end
% Act 2 pre-pause (still at act-1 endpoint)
for kk=1:np_pre
    fp{end+1}=push_f(2,'Breaking barrier symmetry','Coalescence is lost', a1_Lb1,a1_Lb2,a1_Lb3,a1_Lw1,a1_Lw2);
end
% Act 2 sweep — all five lengths interpolate from a1 to a2
t_lin=linspace(0,1,nF_act2);
for kk=1:nF_act2
    t=smooth(t_lin(kk));
    fp{end+1}=push_f(2,'Breaking barrier symmetry','Coalescence is lost', ...
        a1_Lb1+t*(a2_Lb1-a1_Lb1), ...
        a1_Lb2+t*(a2_Lb2-a1_Lb2), ...
        a1_Lb3+t*(a2_Lb3-a1_Lb3), ...
        a1_Lw1+t*(a2_Lw1-a1_Lw1), ...
        a1_Lw2+t*(a2_Lw2-a1_Lw2));
end
% Act 2 post-pause
for kk=1:np_mid2; fp{end+1}=fp{end}; end
% Act 3 pre-pause (at act-2 endpoint)
for kk=1:np_pre
    fp{end+1}=push_f(3,'Breaking well symmetry','Coalescence is restored', ...
        a2_Lb1,a2_Lb2,a2_Lb3,a2_Lw1,a2_Lw2);
end
% Act 3 sweep — only Lw2 changes (Lw1 stays at 0.046)
for kk=1:nF_act3
    t=smooth(t_lin(min(kk,nF_act2)));
    fp{end+1}=push_f(3,'Breaking well symmetry','Coalescence is restored', ...
        a2_Lb1, a2_Lb2, a2_Lb3, ...
        a2_Lw1+t*(a3_Lw1-a2_Lw1), a2_Lw2+t*(a3_Lw2-a2_Lw2));
end
% Final hold
for kk=1:np_end; fp{end+1}=fp{end}; end

nF_total = numel(fp);

% ---------------------------------------------------------------------
% PRE-COMPUTE PHYSICS
% ---------------------------------------------------------------------
fprintf('Pre-computing %d frames...\n', nF_total);
frames4 = struct();
for iF = 1:nF_total
    p = fp{iF};
    [N_f,dL_f,V_f]=build_grid_a4(p.Lb1,p.Lb2,p.Lb3,p.Lw1,p.Lw2, ...
        V0,V0,V0,Vw0,Vw1,Vw2,lead_L,lead_R);
    x_seg_f=[0,cumsum(dL_f)];
    E_arr_f=linspace(E_min,E_max,nE);
    T_f=zeros(1,nE);
    for iE=1:nE; T_f(iE)=calc_T_a4(E_arr_f(iE),V_f,dL_f,N_f,m,echarge,hbar); end

    % findpeaks with anim4's thresholds (preserved)
    [~,locs]=findpeaks(T_f,'MinPeakHeight',0.001,'MinPeakProminence',0.0005);

    % --- Sub-grid parabolic refinement of peak energies ---
    % Fit a parabola through log10(T) at peak_idx +/- 1 and take the vertex.
    % Removes ~1 meV grid-snap jitter that causes phase wobble in Re/Im psi.
    E_res_f = zeros(1,numel(locs));
    for ip = 1:numel(locs)
        k0 = locs(ip);
        if k0 > 1 && k0 < nE
            y0 = log10(max(T_f(k0-1),1e-300));
            y1 = log10(max(T_f(k0  ),1e-300));
            y2 = log10(max(T_f(k0+1),1e-300));
            denom = (y0 - 2*y1 + y2);
            if abs(denom) > 1e-30
                % Vertex offset (in units of grid spacing) from k0
                delta = 0.5 * (y0 - y2) / denom;
                % Guard: vertex must lie within the bracketing triplet
                if delta < -1; delta = -1; end
                if delta >  1; delta =  1; end
            else
                delta = 0;
            end
            dE_grid = E_arr_f(2) - E_arr_f(1);
            E_res_f(ip) = E_arr_f(k0) + delta * dE_grid;
        else
            E_res_f(ip) = E_arr_f(k0);
        end
    end

    E_res_f = sort(E_res_f);
    E_res_f = E_res_f(E_res_f<=1.02);
    if numel(E_res_f)>2; E_res_f=E_res_f(1:2); end

    psi1_f=[]; psi2_f=[];
    if numel(E_res_f)>=1
        % compute_psi sets C(1)=1 -> incident amplitude unity by construction;
        % no post-hoc lead-region rescaling.
        psi1_f=compute_psi_a4(E_res_f(1),V_f,dL_f,N_f,x_seg_f,nPsi,m,echarge,hbar);
    end
    if numel(E_res_f)>=2
        psi2_f=compute_psi_a4(E_res_f(2),V_f,dL_f,N_f,x_seg_f,nPsi,m,echarge,hbar);
    end

    xnm_f=linspace(0,x_seg_f(end)*1e9,nPsi);
    % Anchor x-axis on structure midpoint (static features stay stationary)
    x_mid_f=(xnm_f(1)+xnm_f(end))/2; xnm_f=xnm_f-x_mid_f;
    x_edges_nm_f=x_seg_f*1e9-x_mid_f;

    frames4(iF).act=p.act; frames4(iF).label=p.label; frames4(iF).sublabel=p.sublabel;
    frames4(iF).Lb1=p.Lb1; frames4(iF).Lb2=p.Lb2; frames4(iF).Lb3=p.Lb3;
    frames4(iF).Lw1=p.Lw1; frames4(iF).Lw2=p.Lw2;
    frames4(iF).T_arr=T_f; frames4(iF).E_arr=E_arr_f;
    frames4(iF).E_res=E_res_f; frames4(iF).psi1=psi1_f; frames4(iF).psi2=psi2_f;
    frames4(iF).xnm=xnm_f; frames4(iF).V=V_f; frames4(iF).N=N_f;
    frames4(iF).dL=dL_f; frames4(iF).x_seg=x_seg_f;
    frames4(iF).x_edges_nm=x_edges_nm_f;
end
fprintf('Done.\n');

% ---------------------------------------------------------------------
% GLOBAL AXIS LIMITS
% ---------------------------------------------------------------------
psi_pk = 0; mag2_pk = 0; phi_lo = Inf; phi_hi = -Inf;
for iF = 1:nF_total
    if ~isempty(frames4(iF).psi1)
        psi_pk  = max(psi_pk,  max(abs(frames4(iF).psi1)));
        mag2_pk = max(mag2_pk, max(abs(frames4(iF).psi1).^2));
        ph = unwrap(angle(frames4(iF).psi1));
        phi_lo = min(phi_lo,min(ph)); phi_hi = max(phi_hi,max(ph));
    end
    if ~isempty(frames4(iF).psi2)
        psi_pk  = max(psi_pk,  max(abs(frames4(iF).psi2)));
        mag2_pk = max(mag2_pk, max(abs(frames4(iF).psi2).^2));
        ph = unwrap(angle(frames4(iF).psi2));
        phi_lo = min(phi_lo,min(ph)); phi_hi = max(phi_hi,max(ph));
    end
end
if ~isfinite(psi_pk)  || psi_pk  <= 0, psi_pk  = 1; end
if ~isfinite(mag2_pk) || mag2_pk <= 0, mag2_pk = 1; end
if ~isfinite(phi_lo)  || ~isfinite(phi_hi) || phi_hi <= phi_lo
    phi_lo = -1; phi_hi = 1;
end

V_ylim_shared = [0 1.60];   % V mapping range

psi_ylim   = [-1.30*psi_pk,  1.30*psi_pk];
psi2_top   = mag2_pk * 1.15;
psi2_ylim  = [0, psi2_top];
phi_rng    = max(phi_hi - phi_lo,1e-6);
phi_ylim   = [phi_lo - 0.12*phi_rng, phi_hi + 0.12*phi_rng];

% Energy window for panel (c) — fixed
E_ylim = [0.85, 1.10];

% Precomputed fixed ticks  (anim2 verbatim: round to 1 decimal, label as integer)
psi_ticks  = unique(round(linspace(psi_ylim(1),  psi_ylim(2),  5), 1));
psi2_ticks = unique([1, round(mag2_pk, 1)]);
psi2_ticks = psi2_ticks(psi2_ticks > 0 & psi2_ticks <= psi2_top);
if isempty(psi2_ticks); psi2_ticks = round(psi2_top/2,1); end

% ---------------------------------------------------------------------
% LAYOUT (unified — matches anim3)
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
% Header axis spans exactly the panel range (leftmost left to rightmost right),
% so right-aligned text lines up with the right edge of the last panel.
hdr_w   = 3*pw + 2*gp;
hdr_pos = [x0, hdr_y, hdr_w, hdr_h];

% ---------------------------------------------------------------------
% FIGURE + VIDEO  (anim2 pipeline: even-pixel lock, deferred VideoWriter)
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
    fprintf('Writing AVI: %s\n', out_name);
end

% --- RENDER LOOP -----------------------------
% anim4 act-driven coalescence state machine
coal_on_shown=false; coal_off_shown=false; coal_last_act=-1;
% Count frames within the current act so the coal text gates can fire
% based on fraction of the act elapsed.
act_frame_count = 0;

% Total per-act frame counts (pre-pause + sweep + post-hold)
nF_act2_total = np_pre + nF_act2 + np_mid2;
nF_act3_total = np_pre + nF_act3 + np_end;
% Fraction of each act elapsed before its coal text appears.
lost_frac     = 0.30;   % "Coalescence is lost"      — well into act 2 sweep
restored_frac = 0.55;   % "Coalescence is restored"  — late in act 3, before final hold

for iF = 1:nF_total
    fr = frames4(iF);

    % Per-frame coalescence detection (anim4 logic)
    nres = numel(fr.E_res);
    dE_n = 0; if nres>=2; dE_n = fr.E_res(2)-fr.E_res(1); end
    is_coal = (nres<=1) || (dE_n < coal_dE);

    E1 = []; E2 = [];
    if nres>=1; E1 = fr.E_res(1); end
    if nres>=2 && ~is_coal; E2 = fr.E_res(2); end

    % Reset state machine on act change
    if fr.act ~= coal_last_act
        coal_on_shown = false;
        coal_off_shown = false;
        coal_last_act = fr.act;
        act_frame_count = 0;
    end
    act_frame_count = act_frame_count + 1;

    has_pair = ~is_coal && ~isempty(E2);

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

    % --- Build V(x) step + barrier spans ---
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

    % Per-frame xlims (no global xlim)
    xlims = [fr.xnm(1), fr.xnm(end)];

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
    if ~isempty(E2)
        plot(axA,xlims,[v2p(E2) v2p(E2)],':','Color',S.grey,'LineWidth',LW-0.1);
    end

    h1re = []; h1im = []; h2re = []; h2im = [];
    if ~isempty(fr.psi1)
        h1re = plot(axA,fr.xnm,real(fr.psi1),'-','Color',S.blue,'LineWidth',LW);
        h1im = plot(axA,fr.xnm,imag(fr.psi1),'-','Color',S.red,'LineWidth',LW);
    end
    if has_pair && ~isempty(fr.psi2)
        h2re = plot(axA,fr.xnm,real(fr.psi2),'--','Color',S.blue,'LineWidth',LW);
        h2im = plot(axA,fr.xnm,imag(fr.psi2),'--','Color',S.red,'LineWidth',LW);
    end

    if ~isempty(h1re) && ~isempty(h2re)
        legend(axA,[h1re,h2re,h1im,h2im], ...
            '\Re\{\psi_1\}','\Re\{\psi_2\}','\Im\{\psi_1\}','\Im\{\psi_2\}', ...
            'Location','northeast','NumColumns',2, ...
            'FontSize',FS_lbl,'FontName',FN,'Box','off');
    elseif ~isempty(h1re)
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
    % (b) |psi|^2  +  phi  +  V on right axis (overlaid)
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

    hb1 = []; hb2 = [];
    if ~isempty(fr.psi1)
        hb1 = plot(axB,fr.xnm,abs(fr.psi1).^2,'-','Color',S.purple,'LineWidth',LW);
    end
    if has_pair && ~isempty(fr.psi2)
        hb2 = plot(axB,fr.xnm,abs(fr.psi2).^2,'--','Color',S.lpurple,'LineWidth',LW);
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
        if ~isempty(fr.psi1)
            hphi1 = plot(axBR,fr.xnm,unwrap(angle(fr.psi1)),'-','Color',S.green,'LineWidth',LW);
        end
        if has_pair && ~isempty(fr.psi2)
            hphi2 = plot(axBR,fr.xnm,unwrap(angle(fr.psi2)),'--','Color',S.lgreen,'LineWidth',LW);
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
    % keep North alignment when phi is shown.
    if show_phi
        if ~isempty(hb1) && ~isempty(hb2) && ~isempty(hphi1) && ~isempty(hphi2)
            legend(axB,[hb1,hb2,hphi1,hphi2],'|\psi_1|^2','|\psi_2|^2','\phi_1','\phi_2', ...
                'Location','northeast','NumColumns',2, ...
                'FontSize',FS_lbl,'FontName',FN,'Box','off');
        elseif ~isempty(hb1) && ~isempty(hphi1)
            if is_coal
                legend(axB,[hb1,hphi1],'|\psi_c|^2','\phi_c', ...
                    'Location','northeast','NumColumns',2, ...
                    'FontSize',FS_lbl,'FontName',FN,'Box','off');
            else
                legend(axB,[hb1,hphi1],'|\psi_1|^2','\phi_1', ...
                    'Location','northeast','NumColumns',2, ...
                    'FontSize',FS_lbl,'FontName',FN,'Box','off');
            end
        end
    else
        if ~isempty(hb1) && ~isempty(hb2)
            legend(axB,[hb1,hb2],'|\psi_1|^2','|\psi_2|^2', ...
                'Location','northeast','NumColumns',2, ...
                'FontSize',FS_lbl,'FontName',FN,'Box','off');
        elseif ~isempty(hb1)
            lb_l='|\psi_1|^2'; if is_coal; lb_l='|\psi_c|^2'; end
            legend(axB,hb1,lb_l, ...
                'Location','northeast', ...
                'FontSize',FS_lbl,'FontName',FN,'Box','off');
        end
    end

    text(axB,panelB_xy(1),panelB_xy(2),'(b)', ...
        'Units','normalized','HorizontalAlignment','left','VerticalAlignment','top', ...
        'FontSize',FS_lbl,'FontName',FN);

    % ============================================================
    % (c) T(E) — horizontal
    % ============================================================
    axC = axes(fig,'Units','normalized','Position',pos{3});
    hold(axC,'on'); box(axC,'on');

    plot(axC,fr.T_arr,fr.E_arr,'-','Color','k','LineWidth',LW);

    T1 = []; T2 = [];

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
        T1 = calc_T_a4(E1,fr.V,fr.dL,fr.N,m,echarge,hbar);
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
        T2 = calc_T_a4(E2,fr.V,fr.dL,fr.N,m,echarge,hbar);
        t2_str = sprintf('\\itT\\rm(\\itE\\rm_2) = %.2f',T2);
        text(axC,lbl_x_T,lbl_y_T2,t2_str,'Units','normalized', ...
            'HorizontalAlignment','left','VerticalAlignment','bottom', ...
            'FontSize',FS_lbl,'FontName',FN);
    end

    % ---- Coalescence state machine ----
    % Act 1: unconditional "Coalescence" (declared symmetric reference)
    if fr.act==1
        coal_on_shown = true;
    end
    % Act 2: "Coalescence is lost" — fires after lost_frac of act 2 elapsed
    % (so the text appears once the sweep has visibly broken symmetry).
    if fr.act==2 && act_frame_count >= ceil(lost_frac * nF_act2_total)
        coal_off_shown = true;
    end
    % Act 3: "Coalescence is restored" — fires only late in act 3
    % (after restored_frac of act-3 frames elapsed), so it appears
    % shortly before the wells reach their final asymmetric values.
    if fr.act==3 && act_frame_count >= ceil(restored_frac * nF_act3_total)
        coal_on_shown = true;
    end

    if fr.act==1
        text(axC,0.50,0.45,'Coalescence', ...
            'Units','normalized','HorizontalAlignment','center', ...
            'VerticalAlignment','middle','FontSize',FS_text,'FontName',FN, ...
            'Color',col_coal_on,'Interpreter','none');
    elseif fr.act==2 && coal_off_shown
        text(axC,0.50,0.45,'Coalescence is lost', ...
            'Units','normalized','HorizontalAlignment','center', ...
            'VerticalAlignment','middle','FontSize',FS_text,'FontName',FN, ...
            'Color',col_coal_off,'Interpreter','none');
    elseif fr.act==3 && coal_on_shown
        text(axC,0.50,0.45,'Coalescence is restored', ...
            'Units','normalized','HorizontalAlignment','center', ...
            'VerticalAlignment','middle','FontSize',FS_text,'FontName',FN, ...
            'Color',col_coal_on,'Interpreter','none');
    end

    xlim(axC,[0 1]);
    ylim(axC,E_ylim);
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
    % Line 1: title (per-frame, anim4 acts)
    text(axHdr,hdr_title(1),hdr_title(2),fr.label, ...
        'Units','data', ...
        'FontSize',FS_stmt, ...
        'FontName',FN, ...
        'FontWeight','bold', ...
        'Interpreter','tex', ...
        'HorizontalAlignment','left', ...
        'VerticalAlignment','middle', ...
        'Clipping','off');

    % Param line — varying parameters highlighted in magenta.
    % Grouped as [Lb's] [Vb's] [Lw's], right-aligned to the right edge of
    % the rightmost panel.
    %   Act 1: nothing varies (symmetric reference)
    %   Act 2: all five lengths Lb1, Lb2, Lb3, Lw1, Lw2 sweep
    %   Act 3: Lw2 sweeps (Lw1 stays at the act-2 endpoint)
    mg = '{\color[rgb]{0.75,0,0.75}';
    rb = '}';
    is_v_Lb1 = (fr.act==2);
    is_v_Lb2 = (fr.act==2);
    is_v_Lb3 = (fr.act==2);
    is_v_Lw1 = (fr.act==2);
    is_v_Lw2 = (fr.act==2 || fr.act==3);

    Lb1_tok = sprintf('\\itL\\rm_{b1}=%.3f', fr.Lb1*1e9);
    if is_v_Lb1; Lb1_tok = [mg Lb1_tok rb]; end
    Lb2_tok = sprintf('\\itL\\rm_{b2}=%.3f', fr.Lb2*1e9);
    if is_v_Lb2; Lb2_tok = [mg Lb2_tok rb]; end
    Lb3_tok = sprintf('\\itL\\rm_{b3}=%.3f', fr.Lb3*1e9);
    if is_v_Lb3; Lb3_tok = [mg Lb3_tok rb]; end
    Lw1_tok = sprintf('\\itL\\rm_{w1}=%.3f', fr.Lw1*1e9);
    if is_v_Lw1; Lw1_tok = [mg Lw1_tok rb]; end
    Lw2_tok = sprintf('\\itL\\rm_{w2}=%.3f', fr.Lw2*1e9);
    if is_v_Lw2; Lw2_tok = [mg Lw2_tok rb]; end

    Lb_grp = [Lb1_tok '  ' Lb2_tok '  ' Lb3_tok ' nm'];
    Vb_grp = sprintf('\\itV\\rm_b=\\itV\\rm_0=%.1f eV', V0);
    Lw_grp = [Lw1_tok '  ' Lw2_tok ' nm'];
    par_str = [Lb_grp '     ' Lw_grp '     ' Vb_grp];
    text(axHdr, 0.50, hdr_par(2), par_str, ...
        'Units','data', ...
        'FontSize',FS_par, ...
        'FontName',FN, ...
        'Interpreter','tex', ...
        'HorizontalAlignment','center', ...
        'VerticalAlignment','middle', ...
        'Clipping','off');

    % Line 3: sublabel (per-frame, anim4) — colored by act
    % (Sublabel "coalescence is lost / restored" rendered on T panel only.)

    % ============================================================
    % CAPTURE
    % ============================================================
    fig.Units = 'pixels';
    fig.Position(3:4) = fig_px;
    fig.Units = 'inches';
    drawnow; drawnow;

    if save_video
        drawnow;
        frame    = getframe(fig);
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
        if any([h w] ~= ref_sz)
            im_frame = im_frame(1:ref_sz(1), 1:ref_sz(2), :);
        end
        writeVideo(vobj, im_frame);
    end

    fprintf('Rendered frame %d/%d   act=%d  Lb1=%.3f  Lw2=%.4f nm\n', ...
        iF, nF_total, fr.act, fr.Lb1*1e9, fr.Lw2*1e9);
end

if save_video && ~isempty(vobj)
    close(vobj);
    fprintf('AVI saved: %s\n', out_name);


% --- Caption -------------------------------------------------------------
cap = sprintf(['Multi-act animation: asymmetric coalescence narrative. ' ...
    'Act 1: symmetric reference hold. ' ...
    'Act 2: break symmetry — coalescence lost. ' ...
    'Act 3: retune Lw2 to restore coalescence. ' ...
    'Generated by \\texttt{anim4\\_asym\\_Ec\\_Vb.m}. Run mode: %s.'], run_mode);
fid = fopen(fullfile(out_anim, 'anim4_asym_Ec_Vb_caption.txt'), 'w');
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

function [N,dL,V]=build_grid_a4(Lb1,Lb2,Lb3,Lw1,Lw2,V01,V02,V03,Vw0,Vw1,Vw2,lead_L,lead_R)
    seg=20; regions={lead_L,Vw0;Lb1,V01;Lw1,Vw1;Lb2,V02;Lw2,Vw2;Lb3,V03;lead_R,Vw0};
    nReg=size(regions,1); N=nReg*seg; dL=zeros(1,N); V=zeros(1,N);
    for r=1:nReg; idx=(r-1)*seg+(1:seg); dL(idx)=regions{r,1}/seg; V(idx)=regions{r,2}; end
end

function T=calc_T_a4(E_val,V,dL,N,m,echarge,hbar)
    k=zeros(1,N);
    for i=1:N
        if E_val>=V(i); k(i)=sqrt(2*echarge*m*(E_val-V(i)))/hbar;
        else; k(i)=-1i*sqrt(2*echarge*m*(V(i)-E_val))/hbar; end
    end
    bigP=eye(2); for n=1:(N-1); bigP=bigP*tmat_a4(k(n),k(n+1),dL(n)); end
    T=abs(1/bigP(1,1))^2;
end

function p=tmat_a4(kn,kn1,dl)
    r=kn1/kn; ec=exp(-1i*kn*dl); ed=exp(1i*kn*dl);
    p=0.5*[(1+r)*ec,(1-r)*ec;(1-r)*ed,(1+r)*ed];
end

function psi=compute_psi_a4(E_p,V,dL,N,x_seg,nPts,m,echarge,hbar)
    k=zeros(1,N);
    for i=1:N
        if E_p>=V(i); k(i)=sqrt(2*echarge*m*(E_p-V(i)))/hbar;
        else; k(i)=-1i*sqrt(2*echarge*m*(V(i)-E_p))/hbar; end
    end
    bigP=eye(2); for n=1:(N-1); bigP=bigP*tmat_a4(k(n),k(n+1),dL(n)); end
    B_r=bigP(2,1)/bigP(1,1);
    C=zeros(1,N); D=zeros(1,N); C(1)=1; D(1)=B_r;
    for n=1:(N-1); CD=tmat_a4(k(n),k(n+1),dL(n))\[C(n);D(n)]; C(n+1)=CD(1); D(n+1)=CD(2); end
    x_d=linspace(x_seg(1),x_seg(end),nPts); psi=zeros(1,nPts);
    for ip=1:nPts
        x=x_d(ip); seg=N;
        for s=1:(N-1); if x<=x_seg(s+1); seg=s; break; end; end
        x0s=x_seg(seg);
        psi(ip)=C(seg)*exp(1i*k(seg)*(x-x0s))+D(seg)*exp(-1i*k(seg)*(x-x0s));
    end
end