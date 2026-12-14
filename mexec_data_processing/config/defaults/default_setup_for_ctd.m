function varargout = default_setup_for_ctd(dtype)

m_common

if ismember(dtype,{'input','1hz'})
    if contains(lower(MEXEC_G.casts.ctd.source), 'sbe911')
        ctdin.raw_hz = 24;
        ctdin.extra = {};
    elseif contains(lower(MEXEC_G.casts.ctd.source), 'rbr')
        ctdin.raw_hz = 16;
        ctdin.extra = {};
    end
end

switch dtype

    case 'input'
        varargout{1} = ctdin;

    case '1hz'
        av1hz.maxfillr = ctdin.raw_hz/2; %fill up to 0.5 s in cleancal data before averaging to 1 hz
        av1hz.maxfill1 = 1; %fill up to 1 s after averaging to 1 hz
        av1hz.raw_hz = ctdin.raw_hz;
        varargout{1} = av1hz;
        
    case 'profiles'

        pp.raw_hz = ctdin.raw_hz;
        pp.mint = 5*60*pp.raw_hz; %at least 5 minutes to make a profile
        pp.minp = 10; %at least 10 dbar to make a profile
        pp.loopedit.do = false; %default is not to loop edit (should inspect first)
        pp.loopedit.ptol = 0.08; %if loopedit.do is true, default upward step threshold is 0.08 dbar
        pp.loopedit.spdtol = 0.24; %if loopedit.do is true, default value for minimum allowable speed (from SBE program) is 0.24 m/s
        pp.bin.method = 'lfitbin'; %
        pp.bin.size = 2; %2 dbar bins
        pp.bin.postfill = 0; %don't fill after gridding (keeping this 0 means there is no interpolation over more than 2 dbar; if postfill is set, a woce flag of 6 should be used where there is interpolation over > 2 dbar)
        pp.bin.ignore_nan = 1; %ignore nans ...
        pp.bin.partial = 0; %but only use bins with data in both halves
        pp.bin.keep_ends = [0 0]; %discard empty bins at either end
        varargout = {pp, ctdin};

    case 'nisk_fir_av'

        nfopts.bin.method = 'medint'; %median over an interval
        nfopts.bin.int = [-1 ctdin.raw_hz*5]; %average over 5 s after Niskin firing time
        nfopts.bin.prefill = ctdin.raw_hz*5; %fill gaps up to 5 s first
        nfopts.extras = true; %do also add background gradient and variance, and density-matched downcast data, to fir_ (and sam_) file
        varargout = {nfopts, ctdin};

end
