function varargout = load_uway_ascii(varargin)
%
% load underway data from ascii files
%   they may contain nmea messages,
%   parsed nmea messages (e.g. with timestamps added, or SCS .ACO files), 
%   or bathymetry .xyz files 

m_common
mutv = mudefine;
opt1 = 'uway_proc'; opt2 = 'scs_skip'; MEXEC_G.mcruise 
mutv(ismember(mutv.nmeas_msg,skip),:) = [];

if nargin>0
    mutv = mutv(strcmp(mutv.mstarpre,varargin{1}),:);
    if nargin>1
        ddays = varargin{2};
    else
        ddays = [];
    end
end

%get the defined sentences
nmeas = nmea_sentences; 
%get special patterns (no $MSG in the file) as well as info on e.g. datimestamp columns
opt1 = 'uway_proc'; opt2 = 'scs_nmea_form'; MEXEC_G.mcruise 

for tno = 8:9%1:length(mutv.scsfilepat)

    %will we subsample times before saving? e.g. gyro to 1 hz
    opt1 = 'uway_proc'; opt2 = 'tstep_save'; MEXEC_G.mcruise
    numhead = 0;

    files = dir(fullfile(MEXEC_G.MDIRLIST.M_UWAY_RAW,mutv.scsfilepat{tno}));
    files = {files(cellfun(@(x) x>153,{files.bytes})).name};
    otfile = fullfile(MEXEC_G.mexec_data_root,mutv.mstardir{tno},[mutv.mstarpre{tno} '_' mcruise '_all_raw.nc']);

    for fno = 1:length(files)
        if sum(cellfun(@(x) contains(files{fno},x),skip))
            warning('skipping %s',files{fno})
            continue
        end
        [~,f,ext] = fileparts(files{fno});
        fin = fullfile(MEXEC_G.MDIRLIST.M_UWAY_RAW,files{fno});

        %find out about the file
        if strcmp(ext,'.XYZ')
            %bathy xyz files
            delim = ' ';
            vn = {'nslatitude','ns','ewlongitude','ew','depth',    'date',     'time', 'j1'};
            vu = {   'degrees','ns',    'degrees','ew',    'm','yyyymmdd','HHMMSS.SS',  ' '};
            inform = 'ddMMyyyy HHmmss ';

        elseif strcmp(ext,'.csv') && strcmp(mutv.paramtype(tno),'mbm')
            vn = {'lat', 'lon', 'depth', 'flag'};
            vu = {'degrees N', 'degrees E', 'm', ' '};
            delim = ',';
            numhead = 1;
            inform = 'none';

        elseif strcmp(ext,'.ACO')
            h = readtable(fullfile(p,[f '.TPL']),',');
            vn = {'year', 'dday', 'j1', 'j2', h(:,2)'}; %***is it dday or yday?
            vu = {'year', 'since year', ' ', ' ', h(:,3)'};
            delim = ',';
    
        elseif ~strcmp(ext,'.TPL') %already read the .TPL file when handling the .ACO
            if ~isempty(mutv.nmeas_msg{tno})
                vn = [colsi nmeas.(mutv.nmeas_msg{tno})(1,:) colsf];
                vu = [untsi nmeas.(mutv.nmeas_msg{tno})(2,:) untsf];
                delim = ',';
            else
                %custom message string; set delimiter and names in cruise options
                opt1 = 'uway_proc'; opt2 = 'scs_nmea_custom'; MEXEC_G.mcruise
            end
        end

        %load the file, and add names/units to columns
        if isempty(delim)
            t = readtable(fin,'FileType','fixedwidth');
        elseif numhead>0
            fid = fopen(fin,'r'); h = fgetl(fid); fclose(fid);
            if contains(h,'start_time')
                h = strsplit(h,','); h = [replace(h{4},'start_date=','') replace(h{5},'start_time=','')];
            else
                [~,h,~] = fileparts(fin); h = h([6:13 15:20]);
            end
            if ~exist('default_navstream','var')
                opt1 = 'uway_proc'; opt2 = 'datasys_best'; MEXEC_G.mcruise
                ii = find(strcmp(mutv.mstarpre,default_navstream)); ii = ii(1);
                [dn,~] = mload(fullfile(MEXEC_G.mexec_data_root,mutv.mstardir{ii},[mutv.mstarpre{ii} '_' mcruise '_all_raw.nc']),'/');
                t0 = (datenum(h,'yyyymmddHHMMSS')-datenum(MEXEC_G.MDEFAULT_DATA_TIME_ORIGIN(1),1,1))*3600*24; %***don't use datenum on strings!
            end
            t = readtable(fin,'FileType','delimitedtext','Delimiter',delim,'NumHeaderLines',numhead);
            t.time = map_ll_to_time(t.lon, t.lat, dn.lon, dn.lat, dn.time, t0);
        else
            t = readtable(fin,'FileType','delimitedtext','Delimiter',delim);
        end
        t.Properties.VariableNames(1:length(vn)) = vn;
        t.Properties.VariableUnits(1:length(vn)) = vu;

        %set up nuo to convert variables
        opt1 = 'uway_proc'; opt2 = 'uway_ascii_parse'; MEXEC_G.mcruise

        if exist('ddays','var') && ~isempty(ddays)
            %only concerned with some ddays
            t = t(t.dday>=ddays(1) & t.dday<ddays(end)+1, :);
        end

        %keep only variables listed in mutv
        m = ismember(t.Properties.VariableNames,mutv.mstarvars{tno}) | ismember(t.Properties.VariableNames,{'dday','time'});
        t = t(:,m);
        %discard bad times
        m = t.dday>-1e4; t = t(m,:);

        %if set in opt_cruise, subsample/remove duplicate times
        t = times_subsample(t, 'time', stepfreq_force, tstep_resol);        

        %save, possibly appending (merging on time)
        clear d h
        h.fldnam = t.Properties.VariableNames;
        h.fldunt = t.Properties.VariableUnits;
        h.comment = sprintf('loaded from file %s\n',files{fno});
        d = table2struct(t,'ToScalar',true);
        mfsave(otfile, d, h, '-merge', 'time')

        if nargout>0
            ds(fno) = d; hs(fno) = h;
        end

    end

end

opt1 = 'uway_proc'; opt2 = 'uway_load_extra'; MEXEC_G.mcruise
if nargout>0
    varargout{1} = ds;
    if nargout>1
        varargout{2} = hs;
        if nargout>3
            if exist('uway_extra','var')
                varargout{3} = uway_extra;
            else
                varargout{3} = '';
            end
        end
    end
end
