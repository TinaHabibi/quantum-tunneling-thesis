% =========================================================================
% anim3_asym_well_default.m
% Tina Habibi | University of Southern California | 2026
%
% Multi-act narrative animation: asymmetric triple-barrier RTS coalescence.
%   Act 0:  symmetric reference (static hold)
%   Act 1b: sweep Lb2 to Lth — coalescence in symmetric structure
%   Act 2:  break barrier symmetry (sweep Lb1, Lb2, Lb3, Vb1, Vb3)
%   Act 3:  break well symmetry (sweep Lw2) to restore coalescence
%
% Header text drawn via text() on a dedicated invisible axes (not
% annotation()) to prevent figure resize corruption in VideoWriter.
%
% Panels: (a) Re{psi}/Im{psi}, (b) |psi|^2 + phi, (c) T(E)
% Output: Animations/ (.avi and .mp4 via ffmpeg)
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

% --- CONSTANTS -------------------------------
hbar     = 1.0545715e-34;
echarge  = 1.6021764e-19;
m0       = 9.109382e-31;
m        = 1.0 * m0;
V0       = 1.00;
Vw0      = 0.00;  Vw1 = 0.00;  Vw2 = 0.00;
lead_L   = 1.20e-9;
lead_R   = 1.20e-9;
Emax     = 1.12;
V_ylim_shared = [0, 1.40];

% --- USER OPTIONS ----------------------------
run_mode    = 'final';    % 'test' or 'final'
save_video  = true;
fig_visible = 'on';
show_phi    = 0;         % 1 = plot phi(x) on right axis of |psi|^2 panel; 0 = omit phi entirely

% ---------------------------------------------------------------------
% MODE
% ---------------------------------------------------------------------
switch lower(run_mode)
    case 'test'
        np_pre   = 6;
        nF_lb2   = 12;
        np_mid1  = 8;
        nF_bar   = 12;
        np_mid2  = 12;
        nF_well  = 16;
        np_end   = 8;
        anim_fps = 24;
        nE       = 1500;
        nPsi     = 300;
        out_name = fullfile(out_anim,'anim3_asym_well_default_TEST.avi');
        mp4_name = fullfile(out_anim,'anim3_asym_well_default_TEST.mp4');
    case 'final'
        np_pre   = 36;
        nF_lb2   = 72;
        np_mid1  = 48;
        nF_bar   = 72;
        np_mid2  = 72;
        nF_well  = 96;
        np_end   = 60;
        anim_fps = 12;
        nE       = 6000;
        nPsi     = 800;
        out_name = fullfile(out_anim,'anim3_asym_well_default.avi');
        mp4_name = fullfile(out_anim,'anim3_asym_well_default.mp4');
    otherwise
        error('run_mode must be ''test'' or ''final''.');
end

% ---------------------------------------------------------------------
% FONT SIZES (unified hierarchy)
% ---------------------------------------------------------------------
FS_n    = 18;   % axes / ticks / axis labels
FS_par  = 16;   % header param text
FS_stmt = 20;   % header title
FS_lbl  = 15;   % E/T labels, panel letters, legends
FS_text = 18;   % statement text on T panel

% ---------------------------------------------------------------------
% PHYSICS / TRACKING PARAMETERS
% ---------------------------------------------------------------------
coal_dE_thresh = 0.008;        % eV — declare coalesced when E2-E1 < this
E_ylim         = [0.22, 0.46]; % T-panel energy window

% Parameter endpoints
na_Lb1_s = 0.4e-9;   na_Lb2_s = 0.4e-9;   na_Lb3_s = 0.4e-9;
na_Lw1_s = 0.6e-9;   na_Lw2_s = 0.6e-9;
na_Vb1_s = V0;        na_Vb2_s = V0;        na_Vb3_s = V0;
na_Lb2_lth = 0.8090e-9;
na_Lb1_b = 0.710e-9;  na_Lb2_b = 1.020e-9;  na_Lb3_b = 0.450e-9;
na_Lw1_b = 0.6000e-9; na_Lw2_b = 0.6000e-9;
na_Vb1_b = 0.640;     na_Vb2_b = V0;         na_Vb3_b = 1.220;
na_Lw2_c = 0.6833e-9;

% ---------------------------------------------------------------------
% BUILD FRAME PARAMETER TABLE
% ---------------------------------------------------------------------
push_frame = @(act,lbl,sub,Lb1,Lb2,Lb3,Lw1,Lw2,Vb1,Vb2,Vb3) ...
    struct('act',act,'label',lbl,'sublabel',sub, ...
           'Lb1',Lb1,'Lb2',Lb2,'Lb3',Lb3,'Lw1',Lw1,'Lw2',Lw2, ...
           'Vb1',Vb1,'Vb2',Vb2,'Vb3',Vb3);
smooth = @(t) t.^2.*(3-2.*t);

na_frames_p = {};

% Act 0: static
for kk=1:np_pre
    na_frames_p{end+1}=push_frame(0,'Default setup','', ...
        na_Lb1_s,na_Lb2_s,na_Lb3_s,na_Lw1_s,na_Lw2_s,na_Vb1_s,na_Vb2_s,na_Vb3_s);
end
% Act 1b: pre-pause
for kk=1:np_pre
    na_frames_p{end+1}=push_frame(1,'\bfIncreasing \itL\rm_{\bfb2}','', ...
        na_Lb1_s,na_Lb2_s,na_Lb3_s,na_Lw1_s,na_Lw2_s,na_Vb1_s,na_Vb2_s,na_Vb3_s);
end
% Act 1b: sweep
t_lin=linspace(0,1,nF_lb2);
for kk=1:nF_lb2
    t=smooth(t_lin(kk));
    na_frames_p{end+1}=push_frame(1,'\bfIncreasing \itL\rm_{\bfb2}','', ...
        na_Lb1_s, na_Lb2_s+t*(na_Lb2_lth-na_Lb2_s), na_Lb3_s, ...
        na_Lw1_s,na_Lw2_s,na_Vb1_s,na_Vb2_s,na_Vb3_s);
end
for kk=1:np_mid1; na_frames_p{end+1}=na_frames_p{end}; end

% Act 2: pre-pause
for kk=1:np_pre
    na_frames_p{end+1}=push_frame(2,'\bfBreaking barrier symmetry','coalescence is lost', ...
        na_Lb1_s,na_Lb2_lth,na_Lb3_s,na_Lw1_s,na_Lw2_s,na_Vb1_s,na_Vb2_s,na_Vb3_s);
end
% Act 2: sweep
t_lin=linspace(0,1,nF_bar);
for kk=1:nF_bar
    t=smooth(t_lin(kk));
    na_frames_p{end+1}=push_frame(2,'\bfBreaking barrier symmetry','coalescence is lost', ...
        na_Lb1_s+t*(na_Lb1_b-na_Lb1_s), na_Lb2_lth+t*(na_Lb2_b-na_Lb2_lth), na_Lb3_s+t*(na_Lb3_b-na_Lb3_s), ...
        na_Lw1_s,na_Lw2_s, ...
        na_Vb1_s+t*(na_Vb1_b-na_Vb1_s),na_Vb2_s,na_Vb3_s+t*(na_Vb3_b-na_Vb3_s));
end
for kk=1:np_mid2; na_frames_p{end+1}=na_frames_p{end}; end

% Act 3: pre-pause
for kk=1:np_pre
    na_frames_p{end+1}=push_frame(3,'\bfBreaking well symmetry','coalescence is restored', ...
        na_Lb1_b,na_Lb2_b,na_Lb3_b,na_Lw1_b,na_Lw2_b,na_Vb1_b,na_Vb2_b,na_Vb3_b);
end
% Act 3: sweep Lw2
t_lin=linspace(0,1,nF_well);
for kk=1:nF_well
    t=smooth(t_lin(kk));
    na_frames_p{end+1}=push_frame(3,'\bfBreaking well symmetry','coalescence is restored', ...
        na_Lb1_b,na_Lb2_b,na_Lb3_b, ...
        na_Lw1_b, na_Lw2_b+t*(na_Lw2_c-na_Lw2_b), ...
        na_Vb1_b,na_Vb2_b,na_Vb3_b);
end
for kk=1:np_end; na_frames_p{end+1}=na_frames_p{end}; end

na_nF_total = numel(na_frames_p);

% ---------------------------------------------------------------------
% PRE-COMPUTE PHYSICS
% ---------------------------------------------------------------------
fprintf('Pre-computing %d frames...\n', na_nF_total);
na_frames = struct();
for iF = 1:na_nF_total
    fp = na_frames_p{iF};
    [N_f,dL_f,V_f] = build_grid(3,fp.Lb1,fp.Lb2,fp.Lb3,fp.Lw1,fp.Lw2, ...
        fp.Vb1,fp.Vb2,fp.Vb3,Vw0,Vw1,Vw2,lead_L,lead_R);
    x_seg_f = [0,cumsum(dL_f)];
    E_arr_f = linspace(0.01,Emax,nE);
    T_arr_f = zeros(1,nE);
    for iE=1:nE
        T_arr_f(iE)=calc_T(E_arr_f(iE),V_f,dL_f,N_f,m,echarge,hbar);
    end
    in_win=E_arr_f>=E_ylim(1)&E_arr_f<=E_ylim(2);
    T_win=T_arr_f; T_win(~in_win)=0;
    [~,locs_f]=findpeaks(T_win,'MinPeakHeight',0.001,'MinPeakProminence',0.0005);
    E_res_f=sort(E_arr_f(locs_f));
    if numel(E_res_f)>2; E_res_f=E_res_f(1:2); end
    psi1_f=[]; psi2_f=[];
    if numel(E_res_f)>=1
        psi1_f=compute_psi(E_res_f(1),V_f,dL_f,N_f,x_seg_f,nPsi,m,echarge,hbar);
    end
    if numel(E_res_f)>=2
        psi2_f=compute_psi(E_res_f(2),V_f,dL_f,N_f,x_seg_f,nPsi,m,echarge,hbar);
    end
    xnm_f=linspace(0,x_seg_f(end)*1e9,nPsi);
    x_mid_f=(xnm_f(1)+xnm_f(end))/2;
    xnm_f=xnm_f-x_mid_f;
    x_edges_nm_f=x_seg_f*1e9-x_mid_f;
    na_frames(iF).act=fp.act; na_frames(iF).label=fp.label; na_frames(iF).sublabel=fp.sublabel;
    na_frames(iF).Lb1=fp.Lb1; na_frames(iF).Lb2=fp.Lb2; na_frames(iF).Lb3=fp.Lb3;
    na_frames(iF).Lw1=fp.Lw1; na_frames(iF).Lw2=fp.Lw2;
    na_frames(iF).Vb1=fp.Vb1; na_frames(iF).Vb2=fp.Vb2; na_frames(iF).Vb3=fp.Vb3;
    na_frames(iF).E_arr=E_arr_f; na_frames(iF).T_arr=T_arr_f;
    na_frames(iF).E_res=E_res_f; na_frames(iF).psi1=psi1_f; na_frames(iF).psi2=psi2_f;
    na_frames(iF).xnm=xnm_f; na_frames(iF).V=V_f; na_frames(iF).N=N_f;
    na_frames(iF).dL=dL_f; na_frames(iF).x_seg=x_seg_f; na_frames(iF).x_edges_nm=x_edges_nm_f;
end

% Normalise psi
for iF=1:na_nF_total
    if ~isempty(na_frames(iF).psi1)
        n1=psi_lead_norm(na_frames(iF).psi1,na_frames(iF).x_seg,lead_L);
        na_frames(iF).psi1=na_frames(iF).psi1/max(n1,1e-30);
    end
    if ~isempty(na_frames(iF).psi2)
        n2=psi_lead_norm(na_frames(iF).psi2,na_frames(iF).x_seg,lead_L);
        na_frames(iF).psi2=na_frames(iF).psi2/max(n2,1e-30);
    end
end

% --- FIXED AXIS LIMITS -----------------------
psi_pk_n=0; mag2_pk_n=0;
phi_lo_g=Inf; phi_hi_g=-Inf;
for iF=1:na_nF_total
    if ~isempty(na_frames(iF).psi1)
        psi_pk_n=max(psi_pk_n,max(abs(na_frames(iF).psi1)));
        mag2_pk_n=max(mag2_pk_n,max(abs(na_frames(iF).psi1).^2));
        ph=unwrap(angle(na_frames(iF).psi1));
        phi_lo_g=min(phi_lo_g,min(ph)); phi_hi_g=max(phi_hi_g,max(ph));
    end
    if ~isempty(na_frames(iF).psi2)
        psi_pk_n=max(psi_pk_n,max(abs(na_frames(iF).psi2)));
        mag2_pk_n=max(mag2_pk_n,max(abs(na_frames(iF).psi2).^2));
        ph=unwrap(angle(na_frames(iF).psi2));
        phi_lo_g=min(phi_lo_g,min(ph)); phi_hi_g=max(phi_hi_g,max(ph));
    end
end
psi_ylim_na  = [-10,10];
psi2_ylim_na = [0, mag2_pk_n*1.20];
phi_rng_g=max(phi_hi_g-phi_lo_g,1e-6);
phi_ylim_na=[phi_lo_g-0.12*phi_rng_g, phi_hi_g+0.12*phi_rng_g];
V_top_na=V_ylim_shared(2);

% ---------------------------------------------------------------------
% LAYOUT
% ---------------------------------------------------------------------
% Header band height: enough for two lines of param text + title.
% The two param rows use the same fractional gap as E1/E2 labels in panel (c).
% Panel (c) E labels: y=0.05 and y=0.18 (gap=0.13 normalized panel height).
% We replicate that: header axes has two text lines with 0.13 * hdr_in gap.
na_hdr_h_in  = 0.85;   % header band height in inches (holds title + 2 param lines)
na_gap_h_in  = 0.18;   % gap between header bottom and panel tops
na_sp_W=3.0; na_sp_H=2.90; na_sp_gap=1.80;
na_left=1.10; na_right=1.10; na_bot=0.90;
na_top = na_hdr_h_in + na_gap_h_in + 0.20;
na_fig_W = na_left + 3*na_sp_W + 2*na_sp_gap + na_right;
na_fig_H = na_bot + na_sp_H + na_top;

na_pw_n = na_sp_W   / na_fig_W;
na_ph_n = na_sp_H   / na_fig_H;
na_gp_n = na_sp_gap / na_fig_W;
na_x0_n = na_left   / na_fig_W;
na_y0_n = na_bot    / na_fig_H;
na_pos = cell(1,3);
for k=1:3
    na_pos{k}=[na_x0_n+(k-1)*(na_pw_n+na_gp_n), na_y0_n, na_pw_n, na_ph_n];
end

% Header axes position (sits above the three panels)
na_hdr_y_n   = (na_bot + na_sp_H + na_gap_h_in) / na_fig_H;
na_hdr_h_n   = na_hdr_h_in / na_fig_H;
% Header axis spans exactly the panel range (leftmost left to rightmost right),
% so right-aligned text lines up with the right edge of the last panel.
na_hdr_w_n   = 3*na_pw_n + 2*na_gp_n;
na_hdr_pos   = [na_x0_n, na_hdr_y_n, na_hdr_w_n, na_hdr_h_n];

% Header text positions (normalized within the header axes; YLim=[-0.3, 1]).
hdr_y_title = 0.80;   % title (top of header band)
hdr_y_par1  = 0.10;   % param line
hdr_title_x = 0.00;   % left-aligned title

% CREATE FIGURE + HEADER AXES
% (Figure created before VideoWriter — size never changes after this)
na_fig = figure('Color','w','Units','inches', ...
    'Position',[1 1 na_fig_W na_fig_H],'Visible',fig_visible);

% Header axes — invisible, used only for text objects.
% Created once here and cla'd each frame (no deletions → no resize).
axHdr = axes(na_fig,'Units','normalized','Position',na_hdr_pos, ...
    'Visible','off','XTick',[],'YTick',[],'Color','none', ...
    'XLim',[0 1],'YLim',[-0.3 1]);

drawnow;
% Lock to even pixel dimensions for H.264 encoder
na_fig.Units = 'pixels';
fig_px = round(na_fig.Position(3:4));
fig_px(1) = fig_px(1) - mod(fig_px(1),2);
fig_px(2) = fig_px(2) - mod(fig_px(2),2);
na_fig.Position = [na_fig.Position(1), na_fig.Position(2), fig_px(1), fig_px(2)];
na_fig.Units = 'inches';
drawnow;

% Deferred VideoWriter: open on first captured frame with known pixel size
vobj   = [];
ref_sz = [];
if save_video
    fprintf('Writing AVI: %s  (%d frames)\n', out_name, na_nF_total);
end

coal_on_shown  = false;
coal_off_shown = false;
coal_last_act  = -1;
col_coal_on    = [0.75 0 0.75];        % magenta
col_coal_off   = [0 0.45 0.70];   % blue

% --- RENDER LOOP -----------------------------
for iF = 1:na_nF_total
    fr = na_frames(iF);
    nres = numel(fr.E_res);
    dE_n = 0;
    if nres>=2; dE_n=fr.E_res(2)-fr.E_res(1); end
    na_coalesced = (nres<=1)||(dE_n<coal_dE_thresh);

    E1_na=[]; E2_na=[];
    if nres>=1 && fr.E_res(1)>=E_ylim(1) && fr.E_res(1)<=E_ylim(2)
        E1_na=fr.E_res(1);
    end
    if nres>=2 && fr.E_res(2)>=E_ylim(1) && fr.E_res(2)<=E_ylim(2)
        E2_na=fr.E_res(2);
    end

    % ----- CLEAR PANELS ONLY (never clf — that would delete axHdr) -----
    % Delete all axes except axHdr, then cla axHdr for text refresh.
    axAll = findobj(na_fig,'Type','axes');
    for ax_i = 1:numel(axAll)
        if axAll(ax_i) ~= axHdr
            delete(axAll(ax_i));
        end
    end
    cla(axHdr); set(axHdr,'Visible','off','XLim',[0 1],'YLim',[-0.3 1]);
    set(na_fig,'Color','w');

    % Build V(x) step profile and barrier spans
    Nv_na=fr.N; x_en=fr.x_edges_nm;
    xV_na=zeros(1,2*Nv_na); VV_na=zeros(1,2*Nv_na);
    for n=1:Nv_na
        xV_na(2*n-1)=x_en(n); xV_na(2*n)=x_en(n+1);
        VV_na(2*n-1)=fr.V(n);  VV_na(2*n)=fr.V(n);
    end
    xlims_na=[fr.xnm(1),fr.xnm(end)];
    bspans_na=zeros(0,3); in_b=false; bl_na=0; bV_na=0;
    for n=1:Nv_na
        if fr.V(n)>0&&~in_b; bl_na=x_en(n); bV_na=fr.V(n); in_b=true;
        elseif fr.V(n)<=0&&in_b; bspans_na(end+1,:)=[bl_na,x_en(n),bV_na]; in_b=false; end
    end
    if in_b; bspans_na(end+1,:)=[bl_na,x_en(end),bV_na]; end
    vb_tks_na=unique([0,bspans_na(:,3)']);
    x_ticks_na=unique([-2,-1,0,1,2]);
    x_ticks_na=x_ticks_na(x_ticks_na>=xlims_na(1)&x_ticks_na<=xlims_na(2));

    % ---- PANEL (a): Re/Im psi ----
    v2p_na=@(v) psi_ylim_na(1)+(v/V_top_na)*(psi_ylim_na(2)-psi_ylim_na(1));
    naaxA=axes(na_fig,'Units','normalized','Position',na_pos{1});
    hold(naaxA,'on'); box(naaxA,'on');
    draw_barrier_fills(naaxA,bspans_na(:,1:2),v2p_na(0),arrayfun(v2p_na,bspans_na(:,3)'),S.llgrey);
    plot(naaxA,xV_na,arrayfun(v2p_na,VV_na),'-','Color',S.grey,'LineWidth',max(LW-0.3,0.5));
    if ~isempty(E1_na); plot(naaxA,xlims_na,[v2p_na(E1_na) v2p_na(E1_na)],':','Color',S.grey,'LineWidth',LW); end
    if ~isempty(E2_na); plot(naaxA,xlims_na,[v2p_na(E2_na) v2p_na(E2_na)],':','Color',S.grey,'LineWidth',LW); end
    hp1re_na=[]; hp1im_na=[]; hp2re_na=[]; hp2im_na=[];
    if ~isempty(fr.psi1)
        hp1re_na=plot(naaxA,fr.xnm,real(fr.psi1),'-','Color',S.blue,'LineWidth',LW);
        hp1im_na=plot(naaxA,fr.xnm,imag(fr.psi1),'-','Color',S.red, 'LineWidth',LW);
    end
    if ~isempty(fr.psi2)
        hp2re_na=plot(naaxA,fr.xnm,real(fr.psi2),'--','Color',S.blue,'LineWidth',LW);
        hp2im_na=plot(naaxA,fr.xnm,imag(fr.psi2),'--','Color',S.red, 'LineWidth',LW);
    end
    xlim(naaxA,xlims_na); ylim(naaxA,psi_ylim_na);
    naaxA.XTick=x_ticks_na; naaxA.YTick=[psi_ylim_na(1),0,psi_ylim_na(2)];
    naaxA.FontSize=FS_n; naaxA.FontName=FN;
    xlabel(naaxA,'Position, \itx\rm (nm)','FontSize',FS_n,'FontName',FN);
    ylabel(naaxA,'\Re\{\psi\}, \Im\{\psi\} (norm.)','FontSize',FS_n,'FontName',FN);
    naaxAR=axes(na_fig,'Units','normalized','Position',na_pos{1}, ...
        'YAxisLocation','right','Color','none','XTick',[]);
    xlim(naaxAR,xlims_na); ylim(naaxAR,V_ylim_shared);
    naaxAR.YColor=S.grey; naaxAR.YTick=vb_tks_na;
    naaxAR.YTickLabel=arrayfun(@(v)sprintf('%.1f',v),vb_tks_na,'UniformOutput',false);
    naaxAR.FontSize=FS_n; naaxAR.FontName=FN; naaxAR.XAxis.Visible='off';
    ylabel(naaxAR,'\itV\rm(\itx\rm) (eV)','FontSize',FS_n,'FontName',FN);
    if ~isempty(hp1re_na)&&~isempty(hp2re_na)
        legend(naaxA,[hp1re_na,hp2re_na,hp1im_na,hp2im_na], ...
            '\Re\{\psi_1\}','\Re\{\psi_2\}','\Im\{\psi_1\}','\Im\{\psi_2\}', ...
            'Location','northeast','NumColumns',2,'FontSize',FS_lbl,'FontName',FN, ...
            'Interpreter','tex','Box','off');
    elseif ~isempty(hp1re_na)
        lp_l='\psi_1'; if na_coalesced; lp_l='\psi_c'; end
        legend(naaxA,[hp1re_na,hp1im_na],['\Re\{' lp_l '\}'],['\Im\{' lp_l '\}'], ...
            'Location','northeast','NumColumns',2,'FontSize',FS_lbl,'FontName',FN, ...
            'Interpreter','tex','Box','off');
    end
    text(naaxA,0.03,0.97,'(a)','Units','normalized','FontSize',FS_lbl,'FontName',FN, ...
        'FontWeight','normal','HorizontalAlignment','left','VerticalAlignment','top');

    % ---- PANEL (b): |psi|^2 + phi ----
    v2p2_na=@(v) psi2_ylim_na(1)+(v/V_top_na)*(psi2_ylim_na(2)-psi2_ylim_na(1));
    naaxB=axes(na_fig,'Units','normalized','Position',na_pos{2});
    hold(naaxB,'on'); box(naaxB,'on');
    draw_barrier_fills(naaxB,bspans_na(:,1:2),v2p2_na(0),arrayfun(v2p2_na,bspans_na(:,3)'),S.llgrey);
    plot(naaxB,xV_na,arrayfun(v2p2_na,VV_na),'-','Color',S.grey,'LineWidth',max(LW-0.3,0.5));
    if ~isempty(E1_na); plot(naaxB,xlims_na,[v2p2_na(E1_na) v2p2_na(E1_na)],':','Color',S.grey,'LineWidth',LW); end
    if ~isempty(E2_na); plot(naaxB,xlims_na,[v2p2_na(E2_na) v2p2_na(E2_na)],':','Color',S.grey,'LineWidth',LW); end
    hb1_na=[]; hb2_na=[];
    if ~isempty(fr.psi1); hb1_na=plot(naaxB,fr.xnm,abs(fr.psi1).^2,'-','Color',S.purple,'LineWidth',LW); end
    if ~isempty(fr.psi2); hb2_na=plot(naaxB,fr.xnm,abs(fr.psi2).^2,'--','Color',S.lpurple,'LineWidth',LW); end
    xlim(naaxB,xlims_na); ylim(naaxB,psi2_ylim_na);
    naaxB.XTick=x_ticks_na; naaxB.YColor=[0 0 0]; naaxB.FontSize=FS_n; naaxB.FontName=FN;
    xlabel(naaxB,'Position, \itx\rm (nm)','FontSize',FS_n,'FontName',FN);
    ylabel(naaxB,'|\psi|^2 (norm.)','FontSize',FS_n,'FontName',FN,'Color',[0 0 0]);
    % Right axis on panel (b): grey V(x) ticks/label when phi is off,
    % phi(x) when show_phi=1.
    naaxBR=axes(na_fig,'Units','normalized','Position',na_pos{2}, ...
        'YAxisLocation','right','Color','none','XTick',[]);
    hold(naaxBR,'on');
    hph1_na=[]; hph2_na=[];
    if show_phi
        if ~isempty(fr.psi1); hph1_na=plot(naaxBR,fr.xnm,unwrap(angle(fr.psi1)),'-','Color',S.green,'LineWidth',LW); end
        if ~isempty(fr.psi2); hph2_na=plot(naaxBR,fr.xnm,unwrap(angle(fr.psi2)),'--','Color',S.lgreen,'LineWidth',LW); end
        xlim(naaxBR,xlims_na); ylim(naaxBR,phi_ylim_na);
        naaxBR.XAxis.Visible='off'; naaxBR.YColor=[0 0 0]; naaxBR.FontSize=FS_n; naaxBR.FontName=FN;
        ylabel(naaxBR,'\phi(\itx\rm) (rad)','FontSize',FS_n,'FontName',FN,'Color',[0 0 0]);
    else
        xlim(naaxBR,xlims_na); ylim(naaxBR,V_ylim_shared);
        naaxBR.YColor=S.grey; naaxBR.YTick=vb_tks_na;
        naaxBR.YTickLabel=arrayfun(@(v)sprintf('%.1f',v),vb_tks_na,'UniformOutput',false);
        naaxBR.FontSize=FS_n; naaxBR.FontName=FN; naaxBR.XAxis.Visible='off';
        ylabel(naaxBR,'\itV\rm(\itx\rm) (eV)','FontSize',FS_n,'FontName',FN);
    end

    % Legend: include phi only if plotted; right-align (NE) when phi off,
    % keep North alignment when phi is shown so the multi-entry legend is centered.
    if show_phi
        if ~isempty(hb1_na)&&~isempty(hb2_na)&&~isempty(hph1_na)&&~isempty(hph2_na)
            legend(naaxB,[hb1_na,hb2_na,hph1_na,hph2_na], ...
                '|\psi_1|^2','|\psi_2|^2','\phi_1(\itx\rm)','\phi_2(\itx\rm)', ...
                'Location','northeast','NumColumns',2,'FontSize',FS_lbl,'FontName',FN, ...
                'Interpreter','tex','Box','off');
        elseif ~isempty(hb1_na)&&~isempty(hph1_na)
            lb_l='|\psi_1|^2'; ph_l='\phi_1(\itx\rm)';
            if na_coalesced; lb_l='|\psi_c|^2'; ph_l='\phi_c(\itx\rm)'; end
            legend(naaxB,[hb1_na,hph1_na],lb_l,ph_l,'Location','northeast','NumColumns',2, ...
                'FontSize',FS_lbl,'FontName',FN,'Interpreter','tex','Box','off');
        elseif ~isempty(hb1_na)
            lb_l='|\psi_1|^2'; if na_coalesced; lb_l='|\psi_c|^2'; end
            legend(naaxB,hb1_na,lb_l,'Location','northeast','FontSize',FS_lbl,'FontName',FN, ...
                'Interpreter','tex','Box','off');
        end
    else
        if ~isempty(hb1_na)&&~isempty(hb2_na)
            legend(naaxB,[hb1_na,hb2_na], ...
                '|\psi_1|^2','|\psi_2|^2', ...
                'Location','northeast','NumColumns',2,'FontSize',FS_lbl,'FontName',FN, ...
                'Interpreter','tex','Box','off');
        elseif ~isempty(hb1_na)
            lb_l='|\psi_1|^2'; if na_coalesced; lb_l='|\psi_c|^2'; end
            legend(naaxB,hb1_na,lb_l,'Location','northeast','FontSize',FS_lbl,'FontName',FN, ...
                'Interpreter','tex','Box','off');
        end
    end
    text(naaxB,0.03,0.97,'(b)','Units','normalized','FontSize',FS_lbl,'FontName',FN, ...
        'FontWeight','normal','HorizontalAlignment','left','VerticalAlignment','top');

    % ---- PANEL (c): T(E) ----
    naaxC=axes(na_fig,'Units','normalized','Position',na_pos{3});
    hold(naaxC,'on'); box(naaxC,'on');
    plot(naaxC,fr.T_arr,fr.E_arr,'-','Color','k','LineWidth',LW);
    if ~isempty(E1_na); plot(naaxC,[0 1],[E1_na E1_na],':','Color',S.grey,'LineWidth',LW); end
    if ~isempty(E2_na); plot(naaxC,[0 1],[E2_na E2_na],':','Color',S.grey,'LineWidth',LW); end
    if ~isempty(E1_na)
        T1_na=calc_T(E1_na,fr.V,fr.dL,fr.N,m,echarge,hbar);
        if na_coalesced
            e1s=sprintf('\\itE\\rm_c = %.2f eV',E1_na); t1s=sprintf('\\itT\\rm(\\itE\\rm_c) = %.2f',T1_na);
        else
            e1s=sprintf('\\itE\\rm_1 = %.2f eV',E1_na); t1s=sprintf('\\itT\\rm(\\itE\\rm_1) = %.2f',T1_na);
        end
        text(naaxC,0.05,0.05,[e1s '   ' t1s],'Units','normalized', ...
            'VerticalAlignment','bottom','HorizontalAlignment','left','FontSize',FS_lbl,'FontName',FN,'Color','k');
    end
    if ~isempty(E2_na)
        T2_na=calc_T(E2_na,fr.V,fr.dL,fr.N,m,echarge,hbar);
        text(naaxC,0.05,0.18,[sprintf('\\itE\\rm_2 = %.2f eV',E2_na) '   ' sprintf('\\itT\\rm(\\itE\\rm_2) = %.2f',T2_na)], ...
            'Units','normalized','VerticalAlignment','bottom','HorizontalAlignment','left','FontSize',FS_lbl,'FontName',FN,'Color','k');
    end
    % Coalescence state flags
    if fr.act~=coal_last_act
        coal_on_shown=false; coal_off_shown=false; coal_last_act=fr.act;
    end
    if fr.act<=1 && na_coalesced && ~isempty(E1_na)
        coal_on_shown=true;
        text(naaxC,0.50,0.75,'coalescence','Units','normalized', ...
            'HorizontalAlignment','center','VerticalAlignment','middle', ...
            'FontSize',FS_text,'FontName',FN,'Color',col_coal_on,'Interpreter','none');
    elseif fr.act==2
        T1_chk=0; T2_chk=0;
        if ~isempty(E1_na); T1_chk=calc_T(E1_na,fr.V,fr.dL,fr.N,m,echarge,hbar); end
        if ~isempty(E2_na); T2_chk=calc_T(E2_na,fr.V,fr.dL,fr.N,m,echarge,hbar); end
        if ~na_coalesced&&max(T1_chk,T2_chk)<0.50; coal_off_shown=true; end
        if coal_off_shown
            text(naaxC,0.50,0.75,'coalescence is lost','Units','normalized', ...
                'HorizontalAlignment','center','VerticalAlignment','middle', ...
                'FontSize',FS_text,'FontName',FN,'Color',col_coal_off,'Interpreter','none');
        end
    elseif fr.act==3
        if na_coalesced&&~isempty(E1_na)
            Tc_chk=calc_T(E1_na,fr.V,fr.dL,fr.N,m,echarge,hbar);
            if Tc_chk>=0.70; coal_on_shown=true; end
        end
        if coal_on_shown
            text(naaxC,0.50,0.75,'coalescence is restored','Units','normalized', ...
                'HorizontalAlignment','center','VerticalAlignment','middle', ...
                'FontSize',FS_text,'FontName',FN,'Color',col_coal_on,'Interpreter','none');
        end
    end
    xlim(naaxC,[0 1]); ylim(naaxC,E_ylim);
    naaxC.XTick=[0 0.5 1];
    naaxC.YTick=linspace(E_ylim(1),E_ylim(2),4);
    naaxC.YTickLabel=arrayfun(@(v)sprintf('%.2f',v),naaxC.YTick,'UniformOutput',false);
    naaxC.FontSize=FS_n; naaxC.FontName=FN;
    xlabel(naaxC,'Transmission, \itT','FontSize',FS_n,'FontName',FN);
    ylabel(naaxC,'Energy, \itE\rm (eV)','FontSize',FS_n,'FontName',FN);
    text(naaxC,0.03,0.97,'(c)','Units','normalized','FontSize',FS_lbl,'FontName',FN, ...
        'FontWeight','normal','HorizontalAlignment','left','VerticalAlignment','top');

    % ---- HEADER TEXT via axHdr (no annotation — prevents figure resize) ----
    % Title: left-aligned, bold
    text(axHdr, hdr_title_x, hdr_y_title, fr.label, ...
        'Units','data','FontSize',FS_stmt,'FontName',FN,'Interpreter','tex', ...
        'HorizontalAlignment','left','VerticalAlignment','middle', ...
        'FontWeight','bold','Color',[0 0 0],'Clipping','off');

    % Param line — varying parameters highlighted in magenta.
    % Grouped as [Lb's] [Vb's] [Lw's], right-aligned to the right edge of
    % the rightmost panel.
    %   Act 0 : nothing varies
    %   Act 1 : Lb2 varies
    %   Act 2 : Lb1, Lb3, Vb1, Vb3 vary
    %   Act 3 : Lw2 varies
    mg = '{\color[rgb]{0.75,0,0.75}';
    rb = '}';
    is_v_Lb1 = (fr.act==2);
    is_v_Lb2 = (fr.act==1);
    is_v_Lb3 = (fr.act==2);
    is_v_Lw1 = false;
    is_v_Lw2 = (fr.act==3);
    is_v_Vb1 = (fr.act==2);
    is_v_Vb3 = (fr.act==2);

    Lb1_tok = sprintf('\\itL\\rm_{b1}=%.3f', fr.Lb1*1e9);
    if is_v_Lb1; Lb1_tok = [mg Lb1_tok rb]; end
    Lb2_tok = sprintf('\\itL\\rm_{b2}=%.3f', fr.Lb2*1e9);
    if is_v_Lb2; Lb2_tok = [mg Lb2_tok rb]; end
    Lb3_tok = sprintf('\\itL\\rm_{b3}=%.3f', fr.Lb3*1e9);
    if is_v_Lb3; Lb3_tok = [mg Lb3_tok rb]; end
    Lw1_tok = sprintf('\\itL\\rm_{w1}=%.4f', fr.Lw1*1e9);
    if is_v_Lw1; Lw1_tok = [mg Lw1_tok rb]; end
    Lw2_tok = sprintf('\\itL\\rm_{w2}=%.4f', fr.Lw2*1e9);
    if is_v_Lw2; Lw2_tok = [mg Lw2_tok rb]; end
    Vb1_tok = sprintf('\\itV\\rm_{b1}=%.3f', fr.Vb1);
    if is_v_Vb1; Vb1_tok = [mg Vb1_tok rb]; end
    Vb2_tok = sprintf('\\itV\\rm_{b2}=%.3f', fr.Vb2);
    Vb3_tok = sprintf('\\itV\\rm_{b3}=%.3f', fr.Vb3);
    if is_v_Vb3; Vb3_tok = [mg Vb3_tok rb]; end

    Lb_grp = [Lb1_tok '  ' Lb2_tok '  ' Lb3_tok ' nm'];
    Vb_grp = [Vb1_tok '  ' Vb2_tok '  ' Vb3_tok ' eV'];
    Lw_grp = [Lw1_tok '  ' Lw2_tok ' nm'];
    par_str = [Lb_grp '     ' Lw_grp '     ' Vb_grp];
    text(axHdr, 0.50, hdr_y_par1, par_str, ...
        'Units','data','FontSize',FS_par,'FontName',FN,'Interpreter','tex', ...
        'HorizontalAlignment','center','VerticalAlignment','middle', ...
        'Color',[0 0 0],'Clipping','off');

    % Capture — anim2 style: pixel-lock, even-pixel frame, crop/pad to ref_sz
    na_fig.Units = 'pixels';
    na_fig.Position(3:4) = fig_px;
    na_fig.Units = 'inches';
    drawnow; drawnow;

    if save_video
        % getframe can occasionally trip a graphics timeout; one retry covers
        % transient renderer hiccups without aborting the whole render.
        try
            frame = getframe(na_fig);
        catch
            pause(0.05); drawnow;
            frame = getframe(na_fig);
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
        % Conform every subsequent frame to ref_sz: crop excess rows/cols,
        % pad short rows/cols with white. Either direction is possible if
        % MATLAB renders at a slightly different pixel size.
        if any([h w] ~= ref_sz)
            buf = uint8(255*ones(ref_sz(1), ref_sz(2), 3, 'uint8'));
            rr  = min(h, ref_sz(1));
            cc  = min(w, ref_sz(2));
            buf(1:rr, 1:cc, :) = im_frame(1:rr, 1:cc, :);
            im_frame = buf;
        end
        writeVideo(vobj, im_frame);
    end
    fprintf('  Frame %d/%d  act=%d  Lb2=%.4f nm  Lw2=%.4f nm  nres=%d\n', ...
        iF, na_nF_total, fr.act, fr.Lb2*1e9, fr.Lw2*1e9, nres);
end

if save_video && ~isempty(vobj)
    close(vobj);
    fprintf('AVI saved: %s\n', out_name);


% --- Caption -------------------------------------------------------------
cap = ['Multi-act animation sweeping barrier and well parameters for an asymmetric ' ...
    'triple-barrier RTS. Acts: (0) symmetric reference hold; ' ...
    '(1b) sweep Lb2 to Lth; (2) break barrier symmetry; ' ...
    '(3) break well symmetry to restore coalescence. ' ...
    'Generated by \texttt{anim3\_asym\_well\_default.m}.'];
fid = fopen(fullfile(out_anim, 'anim3_asym_well_default_caption.txt'), 'w');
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
close(na_fig);

% --- LOCAL HELPERS ---------------------------
function draw_barrier_fills(ax, spans, y_lo, y_hi_vec, fc)
    if isscalar(y_hi_vec); y_hi_vec=repmat(y_hi_vec,size(spans,1),1); end
    for ib=1:size(spans,1)
        xl=spans(ib,1); xr=spans(ib,2); yh=y_hi_vec(ib);
        patch(ax,[xl xr xr xl],[y_lo y_lo yh yh],fc, ...
            'EdgeColor','none','FaceAlpha',0.35,'HandleVisibility','off');
    end
end

function [N,dL,V]=build_grid(nBarriers,Lb1,Lb2,Lb3,Lw1,Lw2,Vb1,Vb2,Vb3,Vw0,Vw1,Vw2,lead_L,lead_R)
    seg=20;
    if nBarriers==3
        regions={lead_L,Vw0;Lb1,Vb1;Lw1,Vw1;Lb2,Vb2;Lw2,Vw2;Lb3,Vb3;lead_R,Vw0};
    else
        regions={lead_L,Vw0;Lb1,Vb1;lead_R,Vw0};
    end
    nReg=size(regions,1); N=nReg*seg; dL=zeros(1,N); V=zeros(1,N);
    for r=1:nReg; idx=(r-1)*seg+(1:seg); dL(idx)=regions{r,1}/seg; V(idx)=regions{r,2}; end
end

function T=calc_T(E_val,V,dL,N,m,echarge,hbar)
    k=zeros(1,N);
    for i=1:N
        if E_val>=V(i); k(i)=sqrt(2*echarge*m*(E_val-V(i)))/hbar;
        else; k(i)=-1i*sqrt(2*echarge*m*(V(i)-E_val))/hbar; end
    end
    bigP=eye(2); for n=1:(N-1); bigP=bigP*tmat(k(n),k(n+1),dL(n)); end
    T=abs(1/bigP(1,1))^2;
end

function p=tmat(kn,kn1,dl)
    r=kn1/kn; ec=exp(-1i*kn*dl); ed=exp(1i*kn*dl);
    p=0.5*[(1+r)*ec,(1-r)*ec;(1-r)*ed,(1+r)*ed];
end

function psi=compute_psi(E_probe,V,dL,N,x_seg,nPts,m,echarge,hbar)
    k=zeros(1,N);
    for i=1:N
        if E_probe>=V(i); k(i)=sqrt(2*echarge*m*(E_probe-V(i)))/hbar;
        else; k(i)=-1i*sqrt(2*echarge*m*(V(i)-E_probe))/hbar; end
    end
    bigP=eye(2); for n=1:(N-1); bigP=bigP*tmat(k(n),k(n+1),dL(n)); end
    B_r=bigP(2,1)/bigP(1,1);
    C=zeros(1,N); D=zeros(1,N); C(1)=1; D(1)=B_r;
    for n=1:(N-1); CD=tmat(k(n),k(n+1),dL(n))\[C(n);D(n)]; C(n+1)=CD(1); D(n+1)=CD(2); end
    x_d=linspace(x_seg(1),x_seg(end),nPts); psi=zeros(1,nPts);
    for ip=1:nPts
        x=x_d(ip); seg=N;
        for s=1:(N-1); if x<=x_seg(s+1); seg=s; break; end; end
        x0s=x_seg(seg);
        psi(ip)=C(seg)*exp(1i*k(seg)*(x-x0s))+D(seg)*exp(-1i*k(seg)*(x-x0s));
    end
end

function n_inc=psi_lead_norm(psi_d,x_seg,lead_L)
    nPts=numel(psi_d); x_f=linspace(x_seg(1),x_seg(end),nPts);
    mask=x_f>=(x_seg(1)+0.25*lead_L)&x_f<=(x_seg(1)+0.75*lead_L);
    if sum(mask)<4; mask=x_f<(x_seg(1)+lead_L); end
    n_inc=sqrt(mean(abs(psi_d(mask)).^2));
    if n_inc<1e-30; n_inc=1; end
end