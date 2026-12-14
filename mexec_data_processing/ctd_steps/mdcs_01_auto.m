function mdcs_01_auto(stn)
% mdcs_01: use the 1 hz averaged file to find start (near surface after 10
%   m soak, just before heading down), 
% bottom (first deepest pressure), 
% and end (pumps off or p<0) of case
%
% also suggest a deck pressure offset?
%
% dy146 ylf added start of cast estimate; sd025 ylf added end of cast
% estimate

m_common; 
if MEXEC_G.quiet<=1; fprintf(1,'finding scan numbers corresponding to cast segments for dcs_%s_%s.nc\n',mcruise,stn_string); end

opt1 = 'setup'; opt2 = 'pfiles'; run(MEXEC_G.opt_cruise)
h1 = m_read_header(pfiles.ctd_1hz);
if ~isempty(intersect(h1.fldnam,'pumps'))
    [d1, ~] = mloadq(pfiles.ctd_1hz,'time','scan','press','pumps',' ');
else
    [d1, ~] = mloadq(pfiles.ctd_1hz,'time','scan','press',' ');
end

opt1 = 'ctd_proc'; opt2 = 'cast_divide'; run(MEXEC_G.opt_cruise)
timunt = ['seconds since ' MEXEC_G.data_time_origin_string];
d1.time = m_commontime(d1, 'time', h1, timunt);

scan_start = []; scan_bot = []; scan_end = []; 
if exist(m_add_nc(pfiles.ctd_castcut),'file')
    [ds, hnew] = mloadq(pfiles.ctd_castcut,'/');
else
    %first time this is run
    clear ds hnew
    ds.statnum = stn;
    hnew.comment = '';
end

if ~isfield(ds,'scan_bot') || force_auto.bot
    if isempty(scan_bot)
        % guess bottom index: first time pressure is within 0.5 dbar of max
        mp = max(d1.press);
        ds.kbot = find(d1.press>=mp-0.5,1,'first');
        hnew.comment = [hnew.comment ' auto detected bottom scan'];
        ds.scan_bot = d1.scan(ds.kbot);
    else
        hnew.comment = [hnew.comment ' bottom scan set in opt_cruise'];
        ds.scan_bot = scan_bot;
        ds.kbot = find(d1.scan==ds.scan_bot);
    end
else
    ds.kbot = find(d1.scan==ds.scan_bot);
end
ds.press_bot = d1.press(ds.kbot);
ds.time_bot = d1.time(ds.kbot);
fprintf(MEXEC_A.Mfidterm,'Bottom of cast is at scan %d, pressure %6.1f\n',ds.scan_bot,ds.press_bot);

if ~isfield(ds,'scan_start') || force_auto.start
    if isempty(scan_start)
        % guess start index: point within the top 100 m / first 40 min which is farthest above (lower pressure than)
        % previous max pressure
        tm = min(ds.kbot,2400);
        pressd = d1.press(1:tm); %for deep casts, square matrix for whole downcast would be too big, so limit search
        pressd = pressd(:);
        pressd(pressd>100) = NaN;
        p_minus_maxprev = pressd' - max(triu(repmat(pressd,1,tm)));
        [~, ds.kstart] = min(p_minus_maxprev);
        hnew.comment = [hnew.comment ' auto detected start scan'];
        ds.scan_start = d1.scan(ds.kstart);
    else
        hnew.comment = [hnew.comment ' start scan set in opt_cruise'];
        ds.scan_start = scan_start;
        ds.kstart = find(d1.scan==ds.scan_start);
    end
end
ds.press_start = d1.press(ds.kstart);
ds.time_start = d1.time(ds.kstart);
fprintf(MEXEC_A.Mfidterm,'Start of cast is at scan %d, pressure %6.1f\n',ds.scan_start,ds.press_start);

if ~isfield(ds,'scan_end') || force_auto.end
    if isempty(scan_end)
        % guess end index: when pumps go off finally with p<2, or just before p<0, whichever is first
        if isfield(d1,'pumps')
            ds.kend = find(d1.pumps(ds.kbot+1:end)<1 & d1.pumps(ds.kbot:end-1)==1 & d1.press(ds.kbot+1:end)<2, 1, 'last') + ds.kbot - 2;
        else
            ds.kend = [];
        end
        if isempty(ds.kend); ds.kend = length(d1.scan); end
        ksurf2 = find(d1.press(ds.kbot:end)<0, 1, 'first') + ds.kbot - 2;
        if ~isempty(ksurf2)
            ds.kend = min(ds.kend, ksurf2);
        end
        %or when min p is reached for yo-yo cast with separate files
        kmin = find(d1.press(ds.kbot:end)==min(d1.press(ds.kbot:end))) + ds.kbot -1;
        kmin = kmin(1);
        ds.kend = min(ds.kend, kmin);
        hnew.comment = [hnew.comment ' auto detected end scan'];
        if ds.kend==0; ds.kend = length(d1.scan); end
        ds.scan_end = d1.scan(ds.kend);
    else
        hnew.comment = [hnew.comment ' end scan set in opt_cruise'];
        if ~isfinite(scan_end)
            ds.scan_end = d1.scan(end);
        else
            ds.scan_end = scan_end;
        end
        ds.kend = find(d1.scan==ds.scan_end);
    end
    if ds.kend==0; ds.kend = length(d1.scan); end
end
ds.press_end = d1.press(ds.kend);
ds.time_end = d1.time(ds.kend);
fprintf(MEXEC_A.Mfidterm,'End of cast is at scan %d, pressure %6.1f\n',ds.scan_end,ds.press_end);

% write
varnames = fieldnames(ds)';
varunits = repmat({'number'},size(varnames));
mt = strncmp('time', varnames, 4);
varunits(mt) = {timunt};
ispress = strncmp('press', varnames, 5);
varunits(ispress) = {'dbar'};

MEXEC_A.Mprog = mfilename;
hnew.fldnam = varnames; hnew.fldunt = varunits;
mfsave(pfiles.ctd_castcut, ds, hnew);
