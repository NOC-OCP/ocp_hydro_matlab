function mctd_04_profile_fir(stn)
% mctd_04:
%
% extract downcast and upcast data from 24hz file with derived vars
%          (psal etc.) using index information in dcs file;
%          optionally loopedit;
%          sort, average to 2 dbar;
%          interpolate gaps;
%          calculate depth and (re)calculate potemp.
% extract downcast data at Niskin closures from 1 hz file using scans
%          stored in sam file, and neutral density-matched downcast data
%          from the 2 dbar profile calculated above
%
% outputs: 
%   _2db, _2up: 2-dbar-averaged down- and upcast respectively; 
%   _fir: data corresponding to niskin closures
%
% Use: mctd_04_profile_fir(stn)
%
% calls:
%     mloadq
%     grid_profile
%     mfsave

m_common; 
if MEXEC_G.quiet<=1; fprintf(1,'averaging from original resolution to 2 dbar in ctd_%s_%s_2db.nc (downcast) and ctd_%s_%s_2up.nc (upcast)\n',mcruise,stn_string,mcruise,stn_string); end

opt1 = 'setup'; opt2 = 'pfiles'; run(MEXEC_G.opt_cruise)

%%%%% determine where to break cast into down and up segments %%%%%

[dd, hd] = mload(pfiles.ctd_castcut,'statnum','dcr_start','dcr_bot','dcr_end','scan_end',' ');
if isempty(strfind(hd.comment,'manual')) && isempty(strfind(hd.comment,'inspected'))
    warning('using automatically detected cast start/bottom/end')
end
%***code to calculate dcr from dc and scan if there is no dcr?***
% allow for the possibility that the dcs file contains many stations
kf = find(dd.statnum == stn);
[d, h] = mload(pfiles.ctd_cleancal, '/');
[~,dcstart] = min(abs(d.scan-dd.scan_start(kf))); dcstart = dcstart(1);
[~,dcbot] = min(abs(d.scan-dd.scan_bot(kf))); dcbot = dcbot(1);
[~,dcend] = min(abs(d.scan-dd.scan_end(kf))); dcend = dcend(1);

opt1 = 'ctd_proc'; opt2 = 'ctd_infiles'; run(MEXEC_G.opt_cruise)
minlent = 2*60; minlenp = 10; %require at least 2 minutes and 10 dbar to make a profile
if dcbot-dcstart>=minlent*infiles.ctd_raw_hz; isdown = true; else; isdown = false; end
if dcend-dcbot>=minlent*infiles.ctd_raw_hz; isup = true; else; isup = false; end
if ~isdown && ~isup
    warning('neither down nor up cast is longer than %d minutes; skipping', round(minlen/24/60))
    return
end

opt1 = 'ctd_proc'; opt2 = 'profiles'; run(MEXEC_G.opt_cruise)
pg = (g2opts.pbin/2:g2opts.pbin:max(d.press)+g2opts.pbin/2)';

opt1 = 'ctd_proc'; opt2 = 'raw_edits_corrs'; run(MEXEC_G.opt_cruise)
%use oxy_align to NaN that many seconds before dcs scan_start
if co.oxy_align>0
    opt1 = 'ctd_proc'; opt2 = 'ctd_infiles'; run(MEXEC_G.opt_cruise)
    oe = d.scan>=dd.scan_end-infiles.ctd_raw_hz*co.oxy_align;
    oxyvars = h.fldnam(strncmp(h.fldnam,'oxy',3));
    for no = 1:size(oxyvars,1)
        d.(oxyvars{no})(oe) = NaN;
    end
    d.oxygen(oe) = NaN;
    commentstr = ['edited out last ' num2str(co.oxy_align*infiles.ctd_raw_hz) ' scans from oxygen'];
    if ~contains(h.comment, commentstr); h.comment = [h.comment '\n ' commentstr]; end
end
% d.oxy1_2 = interp1(d.time,d.oxy1,d.time+2);
% d.oxy1_3 = interp1(d.time,d.oxy1,d.time+3);
% d.oxy2_2 = interp1(d.time,d.oxy2,d.time+2);
% d.oxy2_3 = interp1(d.time,d.oxy2,d.time+3);
% var_copycell = [var_copycell 'oxy1_2' 'oxy1_3' 'oxy2_2' 'oxy2_3'];
% h.fldnam = [h.fldnam 'oxy1_2' 'oxy1_3' 'oxy2_2' 'oxy2_3'];
% h.fldunt = [h.fldunt 'umol/kg' 'umol/kg' 'umol/kg' 'umol/kg'];
% iiv = [iiv' 55:58]';

%%%%% determine what variables will go in 2 dbar averaged files %%%%%
[var_copycell,~,iiv] = intersect(mcvars_to_average(1),h.fldnam);

%%%%% separate downcast and upcast ranges %%%%%
clear dn up
hn = h;
hn.fldnam = {}; hn.fldunt = {};
for vno = 1:length(var_copycell)
    if isdown
        dn.(var_copycell{vno}) = d.(var_copycell{vno})(dd.dcr_start:dd.dcr_bot);
    end
    if isup
        up.(var_copycell{vno}) = d.(var_copycell{vno})(dd.dcr_bot:dd.dcr_end);
    end
    hn.fldnam = [hn.fldnam var_copycell{vno}];
    hn.fldunt = [hn.fldunt h.fldunt{iiv(vno)}];
end
if isdown & max(dn.press)-min(dn.press)<minlenp
        isdown = false;
end
if isup & max(up.press)-min(up.press)<minlenp
    isup = false;
end
   
%%%%% optionally loopedit downcast %%%%%
if isdown
    if doloopedit
        vars_other = setdiff(var_copycell, {'press'});
        disp(['applying loopediting for ' otfile1d])
        dn.press = m_loopedit(dn.press, 'ptol', ptol, 'spdtol', spdtol);
        for vno = 1:length(vars_other)
            dn.(vars_other{vno})(isnan(dn.press)) = NaN;
            commentd = sprintf('loopediting applied to downcast using ptol %f, spdtol %f\n',ptol,spdtol);
        end
    else
        commentd = '';
    end
end

%%%%% grid to 2 (or other) dbar %%%%%
if isdown
    dn2 = grid_1D(dn, 'press', pg, 'lfitbin', g2opts);
    if sum(~isnan(dn2.press))<minlenp/g2opts.pbin
        isdown = 0;
    end
    [dn2, hn] = copy_sensor(dn2, hn, stn);
end
if isup
    up2 = grid_1D(up, 'press', pg, 'lfitbin', g2opts);
    if sum(~isnan(up2.press))<minlenp/g2opts.pbin
        isup = 0;
    end
    [up2, ~] = copy_sensor(up2, hn, stn);
end
if ~isdown && ~isup
    warning('neither down nor up cast has enough good data; skipping')
    return
end
commentstr = 'gridded to 2 dbar using grid_profile method lfitbin';
if ~contains(hn.comment, commentstr); hn.comment = [hn.comment '\n ' commentstr]; end
if g2opts.postfill>0
    if isfinite(g2opts.postfill)
        commentstr = ['gaps up to ' num2str(g2opts.postfill) ' in 2 dbar filled using linear interpolation'];
    else
        commentstr = 'gaps in 2 dbar filled using linear interpolation';
    end
end
if ~contains(hn.comment, commentstr); hn.comment = [hn.comment '\n ' commentstr]; end

%%%%% add or recalculate depth and potemp %%%%%

if isdown
    iigd = find(dn2.press>-1.495);
    dn2.depth = NaN+dn2.press; dn2.depth(iigd) = -gsw_z_from_p(dn2.press(iigd),h.latitude);
end
if isup
    iigu = find(up2.press>-1.495);
    up2.depth = NaN+up2.press; up2.depth(iigu) = -gsw_z_from_p(up2.press(iigu),h.latitude);
end
hn.fldnam = [hn.fldnam 'depth']; hn.fldunt = [hn.fldunt 'metres'];

if isdown
    dn2.potemp1 = NaN+dn2.press; dn2.potemp1(iigd) = gsw_pt0_from_t(dn2.asal1(iigd), dn2.temp1(iigd), dn2.press(iigd));
    dn2.potemp2 = NaN+dn2.press; dn2.potemp2(iigd) = gsw_pt0_from_t(dn2.asal2(iigd), dn2.temp2(iigd), dn2.press(iigd));
end
if isup
    up2.potemp2 = NaN+up2.press; up2.potemp2(iigu) = gsw_pt0_from_t(up2.asal2(iigu), up2.temp2(iigu), up2.press(iigu));
    up2.potemp1 = NaN+up2.press; up2.potemp1(iigu) = gsw_pt0_from_t(up2.asal1(iigu), up2.temp1(iigu), up2.press(iigu));
end
if ~sum(strcmp('potemp',hn.fldnam))
    hn.fldnam = [hn.fldnam 'potemp']; hn.fldunt = [hn.fldunt 'degc90'];
    hn.fldnam = [hn.fldnam 'potemp1']; hn.fldunt = [hn.fldunt 'degc90'];
    hn.fldnam = [hn.fldnam 'potemp2']; hn.fldunt = [hn.fldunt 'degc90'];
end
hn = keep_hvatts(hn, h);

commentstr = 'depth and potemp calculated using gsw';
if ~contains(hn.comment, commentstr); hn.comment = [hn.comment commentstr]; end

%%%%% save %%%%%

if isdown
    hnd = hn;
    if ~contains(hnd.comment,commentd); hnd.comment = [commentd; '\n'; hnd.comment]; end
    mfsave(pfiles.ctd_2db_dn, dn2, hnd);
end

if isup
    hnu = hn;
    mfsave(pfiles.ctd_2db_up, up2, hnu);
end

%%%%% niskin data %%%%%

var_copycell = mcvars_to_average(2); %which variables to copy from CTD file
% remove any vars from copy list that aren't available in the input file
[var_copycell, var_copystr] = mvars_in_file(var_copycell, pfiles.ctd_1hz);
if ~sum(strcmp('scan',var_copycell)); var_copystr = ['scan ' var_copystr]; end

%load and average data
opt1 = 'ctd_proc'; opt2 = 'fir_fill'; run(MEXEC_G.opt_cruise)
[dc, hc] = mload(pfiles.ctd_1hz,'/');
m = ismember(hc.fldnam,[var_copycell 'scan']);
dc = struct2table(dc);
dc.Properties.VariableNames = hc.fldnam;
dc = table2struct(dc(:,m),'ToScalar',true);
hc.fldnam = hc.fldnam(m);
hc.fldunt = hc.fldunt(m);
if isfield(hc,'fldserial')
    hc.fldserial = hc.fldserial(m);
end

opt1 = 'setup'; opt2 = 'infiles'; run(MEXEC_G.opt_cruise)
opts = detectImportOptions(infiles.nisk_samp_flags);
opts.VariableTypes{strcmp('niskin_comment',opts.VariableNames)} = 'char';
t = readtable(infiles.nisk_samp_flags,opts);
t.sampnum = 100*t.statnum + t.niskin_position;
m = t.statnum==stn;
if ~sum(m) || ~sum(t.scan(m)>0)
    warning('no niskin firing scans for station %f in %s, skipping creating fir file',stn,infiles.nisk_samp_flags);
    return
end

dc = grid_1D(dc, 'scan', t.scan(m), firmethod, firopts);

%this will go into sam_all file, so use cruise time origin, not cast time origin
timunt = ['seconds since ' MEXEC_G.data_time_origin_string];
dc.time = m_commontime(dc,'time',hc,timunt);
hc.fldunt{strncmp(hc.fldnam,'time',4)} = timunt;

%copy and rename (for upcast) selected variables
clear dnew hnew
hnew.latitude = hc.latitude; 
hnew.longitude = hc.longitude; 
hnew.water_depth_metres = hc.water_depth_metres;
[~,~,ii] = intersect(var_copycell,hc.fldnam,'stable');
hnew.fldnam = cellfun(@(x) ['u' x], hc.fldnam(ii),'UniformOutput',false);
hnew.fldunt = hc.fldunt(ii);
hnew.fldserial = hc.fldserial(ii);
dnew = struct2table(dc);
dnew = dnew(:,ii);
dnew.Properties.VariableNames = hnew.fldnam;
dnew = table2struct(dnew,'ToScalar',true);
hnew.comment = [hc.comment MEXEC_G.COMMENT_DELIMITER_STRING ' averaged to Niskin closure times'];

mfsave(pfiles.ctd_nisk, dnew, hnew);

opt1 = 'ctd_proc'; opt2 = 'fir_extra'; run(MEXEC_G.opt_cruise)
if fir_extra
    if MEXEC_G.quiet<=1; fprintf(1,'adds bottle stop background gradient, standard deviation, and gamma_n-matched downcast data to fir_%s_%s.nc\n', mcruise, stn_string); end

    fpress = dnew.upress; ftime = dnew.utime; ftu = hnew.fldunt(strcmp(hnew.fldnam,'utime'));
    clear dnew hnew
    hnew.fldnam = {}; hnew.fldunt = {};
    hnew.comment = [];

    %stdev from 1hz psal file, and gradient from 2up file
    clear std1 grads
    for sno = 1:length(fpress)
        gp1 = min(up.press(up.press>=fpress(sno)+2.5));
        gp2 = max(up.press(up.press<=fpress(sno)-2.5));
        if isempty(gp1) || isempty(gp2)
            grads.temp(sno,1) = NaN;
            grads.cond(sno,1) = NaN;
            grads.oxy(sno,1) = NaN;
        else
            gii1 = find(up.press==gp1); gii2 = find(up.press==gp2);
            grads.temp(sno,1) = (up.temp(gii2)-up.temp(gii1))/(gp2-gp1);
            grads.cond(sno,1) = (up.cond(gii2)-up.cond(gii1))/(gp2-gp1);
            grads.oxy(sno,1) = (up.oxy(gii2)-up.oxy(gii1))/(gp2-gp1);
        end
        %***replace with code to actually identify bottle stops (check existing
        %code for winch analysis or m_moorproc_toolbox)
        ii = find(abs(dc.press-fpress(sno))<1 & abs(dc.scan-dfir.scan(sno))<24*60*20);
        std1.temp(sno,1) = m_nanstd(dc.temp(ii));
        std1.cond(sno,1) = m_nanstd(dc.cond(ii));
        std1.oxy(sno,1) = m_nanstd(dc.oxy(ii));
    end
    dnew.grad_temp = grads.temp; dnew.grad_cond = grads.cond; dnew.grad_oxy = grads.oxy;
    hnew.fldnam = [hnew.fldnam 'grad_temp' 'grad_cond' 'grad_oxy'];
    hnew.fldunt = [hnew.fldunt 'degC/dbar' 'psu/dbar' 'umol/kg/dbar'];
    hnew.comment = [hnew.comment '\n gradients over surrounding 5m from 2up file'];
    dnew.std1_temp = std1.temp; dnew.std1_cond = std1.cond; dnew.std1_oxy = std1.oxy;
    hnew.fldnam = [hnew.fldnam 'std1_temp' 'std1_cond' 'std1_oxy'];
    hnew.fldunt = [hnew.fldunt 'degC' 'psu' 'umol/kg'];
    hnew.comment = [hnew.comment '\n stdev at bottle stops from psal (1hz) file'];

    if exist(pfiles.ctd_2db_dn,'file')
        var_copycell = mcvars_to_average(2);
        [var_copycell, ~] = mvars_in_file(var_copycell, pfiles.ctd_2db_dn);

        %get down and up T and S on common pressure grid (from 2 dbar data)
        iigd = find(~isnan(dn.temp+dn.psal));
        iigu = find(~isnan(up.temp+up.psal));
        [pg,id,iu] = intersect(dn.press(iigd),up.press(iigu));
        if length(pg)<10
            return
        end
        dn_psal = dn.psal(iigd(id));
        dn_temp = dn.temp(iigd(id));
        up_psal = up.psal(iigu(iu));
        up_temp = up.temp(iigu(iu));

        %call heaveND to find pressure offsets to make filtered up gamma match dn gamma
        dpn = heaveND(dn_psal,dn_temp,up_psal,up_temp,pg,hd.longitude,hd.latitude);
        if ~sum(~isnan(dpn))
            return
        end

        %interpolate downcast data from pg-dpn back to upress
        for vno = 1:length(var_copycell)
            vmsk = strcmp(var_copycell{vno},hd.fldnam);
            y = dn.(var_copycell{vno})(iigd(id));
            x = pg-dpn;
            m = ~isnan(x); %***do more than warn if interpolating over nans?
            dnew.(['d' var_copycell{vno}]) = interp1(x(m), y(m), fpress);
            hnew.fldnam = [hnew.fldnam ['d' var_copycell{vno}]];
            hnew.fldunt = [hnew.fldunt hd.fldunt(vmsk)];
        end
        dnew.dtime = ftime; %keep as bottle firing time
        hnew.fldunt(strcmp('dtime',hnew.fldnam)) = ftu;
        hnew.comment = [hnew.comment '\n downcast data matched on neutral density (smoothed using heaveND.m)'];
    end

    %save
    mfsave(pfiles.ctd_nisk, dnew, hnew, '-addvars');
end

