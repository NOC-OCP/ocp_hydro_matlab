function compile_casts(stns)
% put all cast (CTD, Niksin, and LADCP) data from a cruise into one file
% containing tables cdata, sdata, vdata
% 
% by default, load 2 dbar downcast profiles (pfiles.ctd_2db_dn) for all
% stations defined in stnlists.all, and all available Niskin sample data
% from pfiles.samp_ctd

m_common

opt1 = 'setup'; opt2 = 'station_lists'; run(MEXEC_G.opt_cruise)
if isnumeric(stns)
    kstns = intersect(stns, stnlists.all);
else
    kstns = stnlists.all;
end

opt1 = 'setup'; opt2 = 'pfiles'; run(MEXEC_G.opt_cruise)
if exist(pfiles.cast_comp,'file')
    load(pfiles.cast_comp)
end

    ctd_regridlist = {'temp' 'psal' 'oxy'};
    if strcmp(section,'quick')
        ctd_regridlist = {'temp','psal','oxy','fluor','turbidity','transmissivity','par'};
    end

    clear cdata
    cdata.statnum = kstns;
    pmin = 1;
    pmax = floor((mgrid.zpressgrid(end,1)*1.5-mgrid.zpressgrid(end-1)*.5)/2)*2-1;
    cdata.press = [pmin:2:pmax]';
    ctd_regridlist = setdiff(ctd_regridlist,'press');
    for vno = 1:length(ctd_regridlist)
        cdata.(ctd_regridlist{vno}) = NaN+zeros(length(cdata.press),length(kstns));
    end
    cdata.lat = nan(1,length(kstns)); cdata.lon = cdata.lat;
    for kstn = 1:length(kstns)
        stn = kstns(kstn); opt1 = 'setup'; opt2 = 'm_stn_string'; run(MEXEC_G.opt_cruise)
        if strcmp(section,'quick')
            cfile = pfiles.ctd_10s;
        else
            cfile = pfiles.ctd_2db_dn;
        end
        if ~exist(m_add_nc(cfile),'file')
            if strcmp(section,'quick')
                ms(kstn) = false;
                continue
            else
                %if we get to a station we don't have, assume we haven't
                %done the rest of the list yet either
                cdata.statnum(kstn:end) = [];
                for vno = 1:length(ctd_regridlist)
                    cdata.(ctd_regridlist{vno})(:,kstn:end) = [];
                end
                break
            end
        end
        [d,h] = mloadq(cfile,'/');
        [~,~,ia] = intersect(ctd_regridlist,h.fldnam,'stable');
        cdata.vars = ctd_regridlist;
        cdata.unts = h.fldunt(ia);
        if isfield(d,'latitude') && ~isnan(m_nanmean(d.latitude))
            cdata.lat(1,kstn) = m_nanmean(d.latitude);
            cdata.lon(1,kstn) = m_nanmean(d.longitude);
        else
            cdata.lat(1,kstn) = h.latitude;
            cdata.lon(1,kstn) = h.longitude;
        end
        if strcmp(section,'quick')
            %using 10 s average time series, just cut and interpolate to
            %consistent 2 dbar grid
            [~,ii] = unique(d.press);
            for vno = 1:length(ctd_regridlist)
                cdata.(ctd_regridlist{vno})(:,kstn) = interp1(d.press(ii),d.(ctd_regridlist{vno})(ii),cdata.press(:,1));
            end
        else
            %already on same 2 dbar grid as output
            [~,ii,iic] = intersect(d.press,cdata.press(:,1),'stable');
            for vno = 1:length(ctd_regridlist)
                cdata.(ctd_regridlist{vno})(iic,kstn) = d.(ctd_regridlist{vno})(ii);
            end
        end
    end
    m = sum(isnan(cdata.temp),2)==size(cdata.temp,2);
    cdata.press(m) = [];
    for vno = 1:length(ctd_regridlist)
        cdata.(ctd_regridlist{vno})(m,:) = [];
    end
end


%load the bottle sample data
clear sdata
if exist(pfiles.samp_ctd,'file')
    [d,h] = mload(pfiles.samp_ctd,'/');
    mstn = ismember(d.statnum,kstns);
    sdata.statnum = d.statnum(mstn);
    sdata.position = d.position(mstn);
    sdata.press = d.upress(mstn);
    sdata.ctdtmp = d.utemp(mstn);
    sdata.ctdsal = d.upsal(mstn);
    sdata.ctdoxy = d.uoxy(mstn);
    sdata.ctdfluo = d.ufluor(mstn);
    mv = false(1,length(sam_gridlist));
    for vno = 1:length(sam_gridlist)
        if isfield(d,sam_gridlist{vno})
            sdata.(sam_gridlist{vno}) = d.(sam_gridlist{vno})(mstn);
            fl = d.([sam_gridlist{vno} '_flag'])(mstn);
            if isfield(mgrid,'sdata_flag_accept')
                mbf = ~ismember(fl,mgrid.sdata_flag_accept);
                sdata.(sam_gridlist{vno})(mbf) = NaN;
            end
            mv(vno) = true;
        else
            warning('sample variable %s not found; skipping',sam_gridlist{vno})
        end
    end
    sdata.vars = sam_gridlist(mv);
    [~,~,ia] = intersect(sam_gridlist(mv),h.fldnam,'stable');
    sdata.unts = h.fldunt(ia);
end

if ismember(section,{'ungridded','quick'}) %this is just a way to compile some or all of the stations into a .mat file
    fn = fieldnames(cdata);
    for no = 1:length(fn)
        if size(cdata.(fn{no}),2) == length(ms)
            cdata.(fn{no}) = cdata.(fn{no})(:,ms);
        end
    end
    if exist('sdata','var')
        save(otfile,'cdata','sdata'); mfixperms(otfile);
    else
        save(otfile,'cdata'); mfixperms(otfile);
    end
end
