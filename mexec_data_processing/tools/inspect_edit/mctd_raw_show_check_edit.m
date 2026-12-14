function ed = mctd_raw_show_check_edit(stn, varargin)
% mctd_raw_show_check_edit: display raw or cleaned 24 hz ctd data along
% with 1 hz data to check for spikes, check and modify the cast start,
% bottom, and end, and select/apply edits by calling mctd_rawedit
%
% mctd_rawshow(stn) displays data from the cleaned, corrected
%   (*_cleaned.nc) file, if it exists, the raw (*_cnv.nc) file if not
% mctd_rawshow(stn, 'raw') always displays data from the raw file
% mctd_rawshow(stn, 'cleaned') displays data from the cleaned file if it
%   exists and exits if not
%
% asks if edits were made and outputs this as ed

m_common
if MEXEC_G.quiet<=1; fprintf(1,'plotting original and 1 hz CTD data for station %s to check for spikes\n',stn_string); end
opt1 = 'setup'; opt2 = 'pfiles'; run(MEXEC_G.opt_cruise)

if nargin>1
    rt = varargin{1};
    if strcmp(rt,'raw') && exist(pfiles.ctd_raw,'file')
        infiler = pfiles.ctd_raw;
    elseif strcmp(rt,'cleaned')
        if exist(pfiles.ctd_cleancal,'file')
            infiler = pfiles.ctd_cleancal;
        else
            warning('%s not found, skipping',cfile)
            return
        end
    else
        error('2nd input %s not recognised or file does not exist',rt)
    end
else
    if exist(pfiles.ctd_cleancal,'file')
        infiler = pfiles.ctd_cleancal;
        rt = 'cleaned';
    elseif exist(pfiles.ctd_raw,'file')
        infiler = pfiles.ctd_raw;
        rt = 'raw';
    else
        error('neither %s nor %s found',pfiles.ctd_raw,pfiles.ctd_cleancal)
    end
end

[d,h] = mload(infiler,'/');
[d1,~] = mload(pfiles.ctd_1hz,'/');
[ddcs, ~]  = mloadq(pfiles.ctd_castcut,'/');
opt1 = 'ctd_proc'; opt2 = '1hz'; run(MEXEC_G.opt_cruise)
if strcmp(rt,'cleaned')
    %want to know about co.oxy_align
    opt1 = 'ctd_proc'; opt2 = 'raw_edits_corrs'; run(MEXEC_G.opt_cruise)
end

% which variables to plot
opt1 = 'ctd_proc'; opt2 = 'rawshow'; run(MEXEC_G.opt_cruise)
ng = length(pp.ccpars);
if ~isfield(pp.yl,'temp1')
    pp.yl.temp1 = pp.yl.temp; pp.yl.temp2 = pp.yl.temp;
end
if ~isfield(pp.yl,'cond1')
    pp.yl.cond1 = pp.yl.cond; pp.yl.cond2 = pp.yl.cond;
end
if ~isfield(pp.yl,'oxy1')
    pp.yl.oxy1 = pp.yl.oxy; pp.yl.oxy2 = pp.yl.oxy;
end
warn = 0;

for gno = 1:ng

    % for each parameter in group, plot both sensors, 1 hz dashed on top of 24 hz
    figure(gno); clf; pause(0.5)
    nr = length(pp.ccpars{gno});
    t(gno) = tiledlayout(nr,1,'TileSpacing','compact');
    ax = zeros(nr,1);
    dat = []; dat1 = []; vnames = {};
    for vno = 1:nr
        ax(vno) = nexttile(vno);
        p = pp.ccpars{gno}{vno};
        l = pp.yl.(p);
        v = h.fldnam(strncmp(h.fldnam,p,length(p)) & ~ismember(h.fldnam,edit_vars_exclude));
        if ~isempty(v)
            plot(d.scan,d.pumps*(l(2)-l(1))+l(1),'.r','markersize',8); hold on
            if strcmp(p,'oxy')
                scan_end = [ddcs.scan_end ddcs.scan_end-co.oxy_align*av1hz.raw_hz];
            else
                scan_end = ddcs.scan_end;
            end
            plot(repmat([ddcs.scan_start ddcs.scan_bot scan_end],2,1),l,'--','color',[.5 .5 .5]); hold on
            for sno = 1:length(v)
                if ~endsWith(v{sno},'_flag') && sum(~isnan(d.(v{sno})))
                    plot(d.scan, d.(v{sno}), d1.scan, d1.(v{sno}), ':');
                    m = d.scan>=ddcs.scan_start & d.scan<=ddcs.scan_end;
                    if max(d.(v{sno})(m))>l(2) || min(d.(v{sno})(m))<l(1)
                        warn = 1;
                    end
                    ylabel([p ' (' h.fldunt{strcmp(h.fldnam,v{sno})} ')']);
                end
            end
            xlim(d.scan([1 end])); ylim(l); pause(0.5)
        end
    end
    if gno==1; ax_save = ax; end
    xlabel(t(gno),sprintf('scan (cast %s)',stn_string));
    title(t(gno),[rt ' ' num2str(av1hz.raw_hz) ' hz (dotted 1 hz), gray dashed verticals start, bottom, end scans'])
    linkaxes(ax,'x')

end

pause(0.5)
figure(1)
a = 'p';
while ~isempty(a)
    mess = strjoin({'use zoom/pan from figure toolbar, then choose : \n';
    'ss  : select start scan\n';
     'sb  : select bottom scan\n';
     'se  : select end scan\n';
     'pp  : plot present selection\n';
     'w   : save values and proceed\n';
     'enter to proceed without saving new values\n';
     '    :  '});
    a = input(mess,'s');

    switch a

        case 'pp'
            if exist('hss','var'); delete(hss); clear hss; end
            if exist('hsb','var'); delete(hsb); clear hsb; end
            if exist('hse','var'); delete(hse); clear hse; end
            for vno = 1:length(ax_save)
                p = rppars{1}{vno};
                l = pp.yl.(p);
                axes(ax_save(vno))
                if exist('kstart','var') && isfinite(kstart)
                    hss(vno) = plot(d.scan([kstart; kstart]),l,'--','color',[.5 0 .5]);
                end
                if exist('kbot','var') && isfinite(kbot)
                    hsb(vno) = plot(d.scan([kbot; kbot]),l,'--','color',[.5 0 .5]);
                end
                if exist('kend','var') && isfinite(kend)
                    hse(vno) = plot(d.scan([kend; kend]),l,'--','color',[.5 0 .5]);
                end
            end

        case 'ss'
            % select downcast start scan
            disp('select start scan on any panel');
            [x, ~] = ginput(1);
            [~,kstart] = min(abs(d.scan-x));

        case 'sb'
            disp('select bottom scan on any panel');
            % select bottom scan
            [x, ~] = ginput(1);
            [~,kbot] = min(abs(d.scan-x));

        case 'se'
            % select upcast end scan
            disp('select end scan on any panel');
            [x, ~] = ginput(1);
            [~,kend] = min(abs(d.scan-x));

        case 'w'
            break

    end
end

if strcmp(a,'w')
    %save
    if exist('kstart','var') && isfinite(kstart) && kstart~=ddcs.dc_start
        ds.kstart = kstart;
        ds.scan_start = d.scan(ds.kstart);
        ds.press_start = d.press(ds.kstart);
        ds.time_start = d.time(ds.kstart);
    end

    if exist('kend','var') && isfinite(kend) && (~isfield(ddcs, 'dc_end') || kend~=ddcs.dc_end)
        ds.kend = kend;
        ds.scan_end = d.scan(ds.kend);
        ds.press_end = d.press(ds.kend);
        ds.time_end = d.time(ds.kend);
    end

    if exist('kbot','var') && isfinite(kbot) && kbot~=ddcs.dc_bot
        ds.kbot = kbot;
        ds.scan_bot = floor(d.scan(ds.kbot));
        ds.press_bot = d.press(ds.kbot);
        ds.time_bot = d.time(ds.kbot);
    end

    if exist('ds','var')
        hnew.fldnam = fieldnames(ds)';
        hnew.fldunt = repmat({' '},size(hnew.fldnam));
        hnew.fldunt(strncmp('dc',hnew.fldnam,2)) = {'number'};
        hnew.fldunt(strncmp('scan',hnew.fldnam,2)) = {'number'};
        hnew.fldunt(strncmp('press',hnew.fldnam,5)) = {'dbar'};
        hnew.fldunt(strncmp('time',hnew.fldnam,4)) = h.fldunt(strcmp('time',h.fldnam));
        hnew.comment = 'automatically detected ';
        if isfield(ds,'dc_start'); hnew.comment = [hnew.comment 'start ']; end
        if isfield(ds,'dc_bot'); hnew.comment = [hnew.comment 'bottom ']; end
        if isfield(ds,'dc_end'); hnew.comment = [hnew.comment 'end ']; end
        hnew.comment = [hnew.comment 'of cast overwritten with manual selections\n'];
        mfsave(pfiles.ctd_castcut, ds, hnew, '-addvars');
        [ddcs, ~]  = mloadq(pfiles.ctd_castcut,'/');
    else
        h = m_read_header(pfiles.ctd_castcut); h.comment = [h.comment ' cast start/bottom/end inspected but not changed\n'];
        m_write_header(pfiles.ctd_castcut,h);
    end
end

if warn
    m = {'If you need to remove a range of scans or many out-of-range values or large spikes from'
        'several parameters, use cruise options file ctd_proc, rawedit_auto case first'
        'before manual despiking/outlier removal. If there are large spikes in temperature'
        'you should remove them before applying cell thermal mass correction, and if '
        'there are large spikes in oxygen. Enter to continue.'};
    fprintf(1,'%s\n',m{:});
end
if warn || doed
    ed = input('run gui_editpoints now?   ','s');
    if strcmp(ed,'y')
        %apply any edits we already saved
        [d, ~] = apply_guiedits(d, 'scan', pfiles.ctd_editsrecords, 0.1);%, [2 7]);
        scans_use = {find(d.scan>=ddcs.scan_start & d.scan<=ddcs.scan_end)};
        gui_editpoints(struct2table(d), 'scan', scans_use, pp.edpars,...
            'yl', struct2table(pp.yl), 'ti', stn_string, ...
            'markers', repmat({'o','<'},1,4), 'markersize', 3, 'lines', repmat({'-',':'},1,4), ...
            'edfilepre', pfiles.ctd_editsrecords);
        msg = sprintf('did you make any manual edits or change any automatic editing/correction settings in opt_%s?   ',MEXEC_G.mcruise);
        ed = input(msg,'s');
    end
else
    ed = 'n';
end
