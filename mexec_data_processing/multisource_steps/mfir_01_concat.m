function mfir_01_concat(stn)
% mfir_01: read in .bl file and create or add to niskin_samples file
%
% Use: mfir_01        and then respond with station number, or for station 16
%      stn = 16; mfir_01;

m_common

% input file names
opt1 = 'ctd_proc'; opt2 = 'ctd_infiles'; run(MEXEC_G.opt_cruise)
opt1 = 'samp_proc'; opt2 = 'samp_infiles'; run(MEXEC_G.opt_cruise)
if ~isfield(infiles,'ctd_nisk') || strcmp(infiles.ctd_nisk, 'no file')
    fprintf(1,'no niskin bottle (.bl or .btl) file expected for %s',stn_string)
    return
elseif ~exist(infiles.ctd_nisk,'file')
    fprintf(2,'Niskin bottle file for cast %s not found; try sync again and enter to continue\n',stn_string); 
    pause
    if ~exist(infiles.ctd_nisk,'file')
        warning('no file %s; skipping',infiles.ctd_nisk)
        return
    end
end
if MEXEC_G.quiet<=1; fprintf(1,'reading in .bl file for %s, adding to %s\n',stn_string,infiles.nisk_samp_flags); end

%read firing position and scan number when fired
[data.niskin_position, data.scan] = msbe_niskins_load(infiles.ctd_nisk);
comment = ['input data from ' infiles.ctd_nisk];
%in case cast was stitched together from multiple files by offsetting scan
if isfield(infiles,'ctd_append')
    stn_string0 = stn_string;
    for no = 1:length(infiles.ctd_append.stn_strings)
        stn_string = infiles.ctd_append.stn_strings{no};
        if ~isfield(infiles.ctd_append,'scan_offsets') || isnan(infiles.ctd_append.scan_offsets(no))
            warning('not applying NaN offset to .bl scan number for %s',stn_string)
        else
            infile = replace(infiles.ctd_nisk, stn_string0, stn_string);
            if exist(infile,'file')
                %load and append
                [p, s] = msbe_niskins_load(infile);
                comment = [comment ' and ' infile];
                data.niskin_position = [data.niskin_position; p];
                data.scan = [data.scan; s+infiles.ctd_append.scan_offsets(no)];
            end
        end
    end
end
m = isfinite(data.scan);
data.scan = data.scan(m);
data.niskin_position = data.niskin_position(m);
data.statnum = repmat(stn,sum(m),1);
data = orderfields(data,{'statnum','niskin_position','scan'});
%add (from defaults) corresponding information like bottle S/N
opt1 = 'ctd_proc'; opt2 = 'nisk_numbers'; run(MEXEC_G.opt_cruise)

if exist(infiles.nisk_samp_flags,'file')
    %load concatenated file if it exists, and merge
    opt = detectImportOptions(infiles.nisk_samp_flags);
    opt.VariableTypes{strcmp('niskin_comment',opt.VariableNames)} = 'char';
    t = readtable(infiles.nisk_samp_flags,opt);
    sampnum0 = t.statnum*100+t.niskin_position;
    sampnum = data.statnum*100+data.niskin_position;
    [~,ii,ii0] = intersect(sampnum,sampnum0);
    if ~isempty(ii)
        t.scan(ii0) = data.scan(ii); %in case we added these rows without having read in scan from .bl
        if isfield(data,'niskin_number')
            t.niskin_number(ii0) = data.niskin_number(ii);
        end
    end
    %add new rows
    [~,ii] = setdiff(sampnum,sampnum0);
    if ~isempty(ii)
        n0 = height(t);
        t = resize(t,n0+length(ii));
        fn = fieldnames(data);
        for no = 1:length(fn)
            t.(fn{no})(n0+1:end) = data.(fn{no})(ii);
        end
    end
    %order
    sampnum0 = t.statnum*100+t.niskin_position;
    [~,ii] = sort(sampnum0);
    t = t(ii,:);
    %sample variable columns
    mp = ~ismember(t.Properties.VariableNames,[fieldnames(data);'niskin_flag';'niskin_comment']);
    dat = t{:,mp}; dat(isnan(dat)) = 0; t{:,mp} = dat;
    m = isnan(t.niskin_flag) & ~isnan(t.scan);
    t.niskin_flag(m) = 2; %default: no problems noted, unless ... 
    m = m & ~sum(t{:,mp}>0,2);
    t.niskin_flag(m) = 9; % ... sample not drawn
    %save
    writetable(t,infiles.nisk_samp_flags);
else
    %start the file
    data.niskin_flag = repmat(2,sum(m),1);
    data.niskin_comment = repmat(' ',sum(m),1);
    data = struct2table(data);
    writetable(data, infiles.nisk_samp_flags);
end

%units: on.rosette; woce_4.9
