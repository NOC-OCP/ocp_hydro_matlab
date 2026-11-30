function sam_init(restartnsam, restartusam)

m_common
opt1 = 'setup'; opt2 = 'pfiles'; run(MEXEC_G.opt_cruise)

if restartnsam 
    %delete sam_*_all file
    if exist(pfiles.samp_ctd,'file')
        warning('deleting sam file: %s in 1 s',pfiles.samp_ctd)
        pause(1)
        delete(pfiles.samp_ctd)
    end
    opt1 = 'setup'; opt2 = 'stnlists'; run(MEXEC_G.opt_cruise)
    for stn = stnlists.all
        mfir_to_sam(stn)
    end
end

if restartusam
    %delete sam_ucsw file
    if exist(pfiles.samp_uway,'file')
        warning('deleting underway sam file: %s in 1 s',pfiles.samp_uway)
        pause(1)
        delete(pfiles.samp_uway)
    end
    opts = detectImportOptions(infiles.uway_samp_flags);
    if isfield(infiles,'uway_samp_flags_cols')
        opts.VariableNames = infiles.uway_samp_flags_cols;
    end
    d = readtable(infiles.uway_samp_flags,opts); %the equivalent of a .bl file
    if isfield(infiles,'uway_samp_flags_parse')
        for no = 1:length(infiles.uway_samp_flags_parse)
            eval(infiles.uway_samp_flags_parse{no})
        end
    end
    %rename, merge on data from surface_ocean***
end
