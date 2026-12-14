%defaults, do not change (instead, change in the opt_cruise file under
%'setup','pfiles' case

if exist('stn_string','var')
    pfiles.ctd_raw = fullfile(MEXEC_G.data_root, 'ctd', sprintf('ctd_%s_%s_raw.nc', MEXEC_G.mcruise, stn_string));
    pfiles.ctd_cleancal = fullfile(MEXEC_G.data_root, 'ctd', sprintf('ctd_%s_%s_24hz.nc', MEXEC_G.mcruise, stn_string)); %stn_string
    pfiles.ctd_editsrecords = fullfile(MEXEC_G.data_root, 'ctd', 'editlogs', sprintf('ctd_%s_editpoints', stn_string)); %stn_string %files that go into producing pfiles.ctd_clean from pfiles.ctd_raw
    pfiles.ctd_1hz = fullfile(MEXEC_G.data_root, 'ctd', sprintf('ctd_%s_%s_1hz.nc', MEXEC_G.mcruise, stn_string));
    pfiles.ctd_10s = fullfile(MEXEC_G.data_root, 'ctd', sprintf('ctd_%s_%s_10s.nc', MEXEC_G.mcruise, stn_string));
    pfiles.ctd_2db_dn = fullfile(MEXEC_G.data_root, 'ctd', sprintf('ctd_%s_%s_2db.nc', MEXEC_G.mcruise, stn_string));
    pfiles.ctd_2db_up = fullfile(MEXEC_G.data_root, 'ctd', sprintf('ctd_%s_%s_2up.nc', MEXEC_G.mcruise, stn_string));
    pfiles.ctd_nisk = fullfile(MEXEC_G.data_root, 'ctd', sprintf('fir_%s_%s.nc', MEXEC_G.mcruise, stn_string));
    pfiles.ctd_castcut = fullfile(MEXEC_G.data_root, 'ctd', sprintf('dcs_%s_%s.nc', MEXEC_G.mcruise, stn_string));
    %pfiles.ctd_win = fullfile(MEXEC_G.data_root, 'ctd', 'WINCH', sprintf('win_%s_%s.nc', MEXEC_G.mcruise, stn_string));                    pfiles.ctd_1hz_asc = fullfile(MEXEC_G.data_root, 'ladcp', 'ctd', sprintf('ctd.%s.asc',stn_string));
    pfiles.ctd_1hz_asc = fullfile(MEXEC_G.data_root, 'ladcp', 'ctd', sprintf('ctd.%s.asc',stn_string));
    %adcp on station average
    if exist('infiles','var') && isfield(infiles,'SADCP_inst')
        pfiles.sadcp_stnav = fullfile(MEXEC_G.data_root, 'vmadcp', 'mproc', sprintf('%s_%s_%s_ave.nc', infiles.SADCP_inst, MEXEC_G.mcruise, stn_string));
    end
end

%other standard outputs
pfiles.svel = fullfile(MEXEC_G.data_root, 'bathy', 'svel_for_echosounders', sprintf('ctd_%s_10s_down_svel.csv',MEXEC_G.mcruise)); %don't store these, overwrite with latest
pfiles.cast_comp = fullfile(MEXEC_G.data_root, 'collected_files', [MEXEC_G.mcruise '_all_cast_data.mat']);
pfiles.ctd_nisk_sum = fullfile(MEXEC_G.data_root, 'collected_files', sprintf('station_summary_%s_all.csv', MEXEC_G.mcruise)); %table of cast stats
pfiles.sbe35 = fullfile(MEXEC_G.data_root, 'ctd', 'ASCII_FILES', 'SBE35', sprintf('sbe35_%s_all.nc', MEXEC_G.mcruise));
if exist('samtyp','var')
    pfiles.(samtyp) = fullfile(MEXEC_G.data_root, 'bottle_samples', sprintf('%s_%s_all.nc', samtyp, MEXEC_G.mcruise));
end

%combined files for all sample (and comparison sensor) data
pfiles.samp_ctd = fullfile(MEXEC_G.data_root, 'bottle_samples', sprintf('samp_nisk_%s_all.nc', MEXEC_G.mcruise));
pfiles.samp_uway = fullfile(MEXEC_G.data_root, 'bottle_samples', sprintf('samp_ucsw_%s_all.nc', MEXEC_G.mcruise));

%underway data files (all days appended)
if exist('mtable','var') && exist('m','var') && exist('abbrev','var')
    pfiles.uway_raw = fullfile(MEXEC_G.data_root,mtable.mstardir{m},sprintf('%s_%s_all_raw.nc', abbrev, MEXEC_G.mcruise));
    pfiles.uway_edt = fullfile(MEXEC_G.data_root,mtable.mstardir{m},sprintf('%s_%s_all_edt.nc', abbrev, MEXEC_G.mcruise));
end
pfiles.nav_final = fullfile(MEXEC_G.data_root, 'nav', sprintf('bestnav_%s_all.nc', MEXEC_G.mcruise));
pfiles.ocean_final = fullfile(MEXEC_G.data_root, 'surfmet', sprintf('surface_ocean_%s_all.nc', MEXEC_G.mcruise));
pfiles.atmos_final = fullfile(MEXEC_G.data_root, 'surfmet', sprintf('atmos_truwind_%s_all.nc', MEXEC_G.mcruise));
pfiles.bathy_final = fullfile(MEXEC_G.data_root, 'bathy', sprintf('bathy_%s_all.nc', MEXEC_G.mcruise));
