function mfir_00_init
%create niskin sample file with the required datatypes

m_common

opt1 = 'setup'; opt2 = 'infiles'; run(MEXEC_G.opt_cruise)

if exist(infiles.nisk_samp_flags,'file')
    warning('%s exists; (re)move if you want to initialise',infiles.nisk_samp_flags)
    return
end

run(['metadata_' MEXEC_G.mcruise])
data.statnum = 0;
data.niskin_position = 0;
data.scan = NaN;
opt1 = 'ctd_proc'; opt2 = 'nisk_numbers'; run(MEXEC_G.opt_cruise)
data.niskin_flag = NaN;
data.niskin_comment = ' ';

data = struct2table(data);
writetable(data, infiles.nisk_samp_flags);
