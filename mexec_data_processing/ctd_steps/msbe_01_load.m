function msbe_01_load(stn)
% msbe_01_load(stn)
%
% read in ctd data from SBE .cnv file (specified in opt_cruise),
% rename variables based on cruise options, and add units if not present,
% add NaN fields for variables that are not present on this cast (as set in
% opt_cruise)
% add position at bottom of cast to header
%
% output: _cnv.nc and (optionally) stns, list of stns from one yo-yo cast
% (if split_castnos_scans set in opt_cruise, ctd_proc, ctd_raw_extra)
%
% calls:
%     msbe_to_mstar
%     mheadr
%     mcalib
%

%%%%% setup %%%%%

m_common; 
opt1 = 'ctd_proc'; opt2 = 'ctd_infiles'; run(MEXEC_G.opt_cruise);
if ~isfield(infiles,'ctd_raw') || strcmp(infiles.ctd_raw,'no file')
    %use this for casts after the first in a yo-yo file
    return
end
opt1 = 'setup'; opt2 = 'pfiles'; run(MEXEC_G.opt_cruise);
dataname = sprintf('ctd_%s_%s',MEXEC_G.mcruise,stn_string);
if MEXEC_G.quiet<=1; fprintf(1,'converting %s to %s\n',infile,rawfile); end

% input and output files
if ~exist(infiles.ctd_raw,'file') && isfield(MEXEC_G,'mexec_shell_scripts')
    css = fullfile(MEXEC_G.mexec_shell_scripts,'data_to_ws','ctd_syncscript.sh');
    if exist(css,'file')
        system(['bash ' css]);
    end
end
if ~exist(infiles.ctd_raw,'file')
    warning(['file ' infile ' not found; make sure it''s there (and not gzipped) and return to try again, or ctrl-c to quit'])
    pause
end


%%%%% convert to mstar %%%%%

%load data
[d,h] = msbe_to_mstar(infiles.ctd_raw,'y','y');
if ~ismember(h.fldnam,'scan')
    error('scan is required for processing %s',cnvfilename)
end
if ~ismember(h.fldnam,'time')
    warning('you are missing time variable from %s, \ndid you forget to run DatCNV with time elapsed?',cnvfile)
end
if ~isempty(setdiff({'pumps','latitude','longitude'},h.fldnam))
    warning('you are missing pump status, latitude, and/or longitude from %s, \ndid you forget to export them in DatCnv?',cnvfile)
end

% extra steps for special cases are contained in Nx3 cell array ctd_extra:
% - different variables for this cast are in different files, but all files
%   contain the same scans; use ctd_extra column 1 to list files and column
%   2 to list the variables to add from this file (column 3 can be '')
% - one variable such as time elapsed needs to be calculated from another
%   such as scan; use ctd_extra column 1 to give the expression to be
%   evaluated and columns 2 and 3 to specify the new names and units
% - a field in the header needs to be changed (e.g. for typos in S/Ns); use
%   ctd_extra column 1 to give the expression to be evaluated and leave
%   columns 2 and 3 as ''

if exist('ctd_extras','var')
    %evaluate extrasource to calculate or change variables
    [d, h] = mctd_extra(d, h, ctd_extras);
end

% if set (with infiles), append multiple .cnv files into one (acquisition
% stopped and restarted during a cast), and/or split one into multiple
% casts (for yo-yo casts) 
if isfield(infiles,'ctd_append')
    %load additional files, and append
    stn_string0 = stn_string;
    for fno = 1:length(infiles.ctd_append.stn_strings)
        stn_string = infiles.ctd_append.stn_strings{fno};
        appfile = replace(infiles.ctd_raw, stn_string0, stn_string);
        [dn, hn] = msbe_to_mstar(appfile,'y','y');
        if length(infiles.ctd_append.scan_offsets)<fno || isnan(infiles.ctd_append.scan_offsets(fno))
            %calculate from times
            infiles.ctd_append.scan_offsets(fno) = round((dn.time(1)-d.time(1))*24)+(d.scan(1)-dn.scan(1));
            warning('update infiles.ctd_append.scan_offsets in opt_%s ctd_proc, ctd_infiles case to %d (it is also used by mfir_01_load)',mcruise,infiles.ctd_append.scan_offsets(fno));
        end
        dn.scan = dn.scan + infiles.ctd_append.scan_offsets(fno);
        h.comment = [h.comment sprintf('\noffsetting ctd file %s by %d scans and appending to ctd file %s',infiles.ctd_append.stn_strings{fno},infiles.ctd_append.scan_offsets(fno),stn_string0)];
        [d, h] = merge_mvars(d, h, dn, hn, 'scan', 1); %***no sort?
    end
end

if ~isfield(infiles,'ctd_split')
    %normal, one cast per file
    mfsave(pfiles.ctd_raw, d, h)
    %add position at bottom of cast (from .cnv file if available, otherwise from underway)
    getpos_for_ctd(pfiles.ctd_raw,'write');

else

    d0 = d; h0 = h;
    if ~isfield(infiles.ctd_split,'end_scans')
        %if only the stn_strings are listed, plot to find scan boundaries
        ii = find(d0.press<10); ii = [ii(diff(ii)>24*60*5)];
        ha(1) = subplot(211); plot(d0.scan, d0.press); grid; hold on
        ha(2) = subplot(212);
        fprintf(1,'add end scans for each cast to opt_cruise file before re-running')
        for no = 1:length(ii)-1
            iic = ii(no):ii(no+1);
            axes(ha(1)); hl = plot(d0.scan(iic),d0.press(iic),'.r');
            axes(ha(2)); plot(d0.scan(iic),d0.press(iic)); ylim([-2 15]); grid
            [x(no),y(no)] = ginput(1);
            axes(ha(1)); plot(d0.scan(d0.scan>x(no)),d0.press(d0.scan>x(no)));
            delete(hl)
        end
        delete(ha(2))
        set(ha(1),'position',[.1 .1 .85 .85])
        ylim([-2 15])
        keyboard
    end
    cb = [1; cell2mat(infiles.ctd_split.end_scans)];
    stn_string0 = stn_string;
    for fno = 1:length(cb)-1
        stn_string = infiles.ctd_split.stn_strings{fno};
        m = d0.scan>=cb(fno) & d0.scan<cb(fno+1);
        d = structfun(@(x) x(m), d0, 'UniformOutput', false);
        h = h0; h.comment = [h.comment sprintf('\n split from original, multi-cast %s using scan range %d to %d',infiles.ctd_raw,cb(fno),cb(fno+1))];
        %write file
        spltfile = replace(pfiles.ctd_raw, stn_string0, stn_string);
        mfsave(spltfile, d, h)
        %add position at bottom of cast (from file itself if available, otherwise from underway)
        getpos_for_ctd(spltfile, 'write');
    end
end



function [d, h] = mctd_extra(d, h, ctd_extra)

m_common

for fno = 1:size(ctd_extra,1)
    c1 = ctd_extra{fno,1}; c2 = ctd_extra{fno,2}; c3 = ctd_extra{fno,3};
    if isempty(c2) && strncmp('h.',c1,2)
        eval(c1);
    elseif isempty(c3) && exist(c1,'file')
        [dn, hn] = msbe_to_mstar(c1,'y','y');
        %don't use merge_mvars because it might keep some old data;
        %instead, merge here
        [~,i0,in] = intersect(d.scan, dn.scan, 'stable');
        for vno = 1:length(c2)
            if isfield(d,c2{vno})
                warning('overwriting %s', c2{vno})
            end
            d.(c2{vno}) = NaN+d.scan;
            d.(c2{vno})(i0) = dn.(c2{vno})(in);
            h.fldnam = [h.fldnam c2{vno}];
        end
        [h.fldnam,~,ib] = intersect(c2,hn.fldnam,'stable');
        h.fldunt = hn.fldunt(ib);
        if isfield(h,'fldserial')
            h.fldserial = hn.fldserial(ib);
        end
        h.comment = [h0.comment sprintf('\nwith parameters added from sbe file %s',c1)];
    else
        warning('evaluating statements from opt_cruise file in msbe_01_load to add variable to ctd_raw file. this should rarely be used (normally calculations/derivations are done later)')
        eval(c1);
        [~,ia,ib] = intersect(c2,h.fldnam);
        if ~isempty(ia)
            h.fldunt(ib) = c3(ia);
            h.comment = [h0.comment sprintf('\nrecalculated parameter %s',c2{ia})];
        end
        [~,ii] = setdiff(c2,h.fldnam);
        if ~isempty(ii)
            h.fldnam = [h.fldnam c2(ii)]; %or c2{:}'?
            h.fldunt = [h.fldunt c3(ii)];
            h.comment = [h0.comment sprintf('\nadded parameter %s',c2{ii})];
        end
    end
end


