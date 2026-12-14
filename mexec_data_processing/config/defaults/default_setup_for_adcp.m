function varargout = default_setup_for_adcp(dtype, varargin)

m_common

switch dtype
    case 'sadcp_on_station'
        %input average SADCP on station
        sadcp_in.SADCP_inst = varargin{1};
        sadcp_in.file_all = fullfile(MEXEC_G.data_root, 'vmadcp', 'postprocessing', upper(MEXEC_G.mcruise), 'proc_editing', infiles.SADCP_inst, 'contour', [infiles.SADCP_inst '_' MEXEC_G.mcruise '.nc']);
        %throws a warning if number of vmADCP profiles within a cast is less
        %than this
        avp.min_nvmadcpprf = 3;
        %masks depths with number of valid bins less than this
        avp.min_nvmadcpbin = 3;
        %throws a warning if number of good profiles at any depth in the watertrack
        %reference layer is less than this
        avp.min_nvmadcpbin_refl = 3;

        varargout = {sadcp_in, avp};

    case 'ladcp_cast_params'
        %directory for raw (.000) ladcp data
        rawdir = fullfile(MEXEC_G.data_root, 'ladcp','rawdata');
        uppat = varargin{1};
        dnpat = varargin{2};
        pdir = fullfile(MEXEC_G.data_root,'ladcp','ix');
        f.checkpoints = fullfile(pdir, 'checkpoints', stn_string);
        %parameters that can be set automatically (based on
        %constraints being used, for example) are set in
        %set_cast_params. here are others you may want to
        %change from default:
        %p.magdec_source = 1;
        %p.drot = system()
        %p.edit_mask_dn_bins = 1;
        %p.edit_mask_up_bins = 1;
        p.orig = 0; % save original data or not
        p.ambiguity = 4.0; %this one is not used?
        %p.vlim = 4.0; %this one is***require setting in opt_cruise
        %set magnetic declination here, rather than using either of the two
        %options built in to LDEO_IX/loadnav
        %[p, f, ext] = fileparts(f.ctd); y0 = MEXEC_G.MDEFAULT_DATA_TIME_ORIGIN(1);
        varargout = {f, p};

end

