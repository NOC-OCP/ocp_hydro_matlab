function msec_grid(section)
% compile CTD and Niskin sample data and make gridded section(s) by calling
%   maphsec; save to .mat file
%
% ylf jc238, based on msec_run_mgridp (calling mgridp)
%
% section is a string corresponding to one of the fields of kstns set in
%   opt_cruise (outputs, station_lists), or is 'quick' to compile the 10s
%   averaged CTD files only, or 'ungridded' to compile the 2 dbar
%   downcast CTD files only, for the stations in kstns.all
%
% this can be used instead of hydro_tools/gridhsec specifically for cruises
%   processed with mexec (when you are loading mstar-format files and have
%   the section-station list mapping coded into the opt_cruise file)
%
% mapping grid defaults for commonly-used sections are given below, but
%   can be overwritten in opt_cruise (outputs, grid)
%

m_common

clear mgrid
mgrid.method = 'msec_maptracer';
mgrid.sam_fill = '';
mgrid.ctd_fill = '';

%get section parameters
opt1 = 'setup'; opt2 = 'station_lists'; run(MEXEC_G.opt_cruise)
if strcmp(section,'profiles_only')
    mgrid.xlim = 0.01; %each station effectively independent
    mgrid.zpressgrid = section_grid_params(' ');
    kstns = stnlists.all;
elseif ismember(section,{'ungridded','quick'}) %compile all the 10 s files
    kstns = stnlists.all;
    ms = true(size(kstns));
else
    kstns = stnlists.(section);
    opt1 = 'outputs'; opt2 = 'grid'; run(MEXEC_G.opt_cruise)
end
sam_gridlist = {'botoxy'};

if ~isfield(mgrid,'zpressgrid') || isempty(mgrid.zpressgrid) %find defaults by section
    mgrid.zpressgrid = section_grid_params(section);
else
    if size(mgrid.zpressgrid,2)>size(mgrid.zpressgrid,1)
        mgrid.zpressgrid = mgrid.zpressgrid';
    end
end

opt1 = 'setup'; opt2 = 'pfiles'; run(MEXEC_G.opt_cruise)
if exist(pfiles.cast_comp,'file')
    load(pfiles.cast_comp,'cdata','sdata')
else
    compile_cast(kstns)
    load(pfiles.cast_comp,'cdata','sdata')
end
if ~isfield(mgrid,'xstatnumgrid') || isempty(mgrid.xstatnumgrid)
    mgrid.xstatnumgrid = cdata.statnum;
end

if exist('sdata','var')
    %run the gridding
    mgrid = maphsec(cdata, sdata, mgrid);

    %save
    readme = 'gridded using maphsec calling map_as_mstar';
    save(otfile, 'cdata', 'sdata', 'mgrid', 'readme'); mfixperms(otfile);
else
    error('no sample data (%s) found, skipping gridding (try running with section ''ungridded'')',pfiles.samp_ctd)
end
