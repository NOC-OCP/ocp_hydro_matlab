function opts = default_conversions_and_edits(dtype, varnames)
% default coefficients and editing for data type dtype
% 'ctd_sbe', 'uway_raw'
%
% second input lists the available variables, e.g.
% co = conversions_and_edits('ctd_sbe', h.fldnam)

switch dtype

    case 'ctd_sbe'

        %SBE default oxygen hysteresis coefficients
        opts.hyst_oxy0.H1 = -0.033; %suggested range: [-0.02 -0.05], amplitude
        opts.hyst_oxy0.H2 = 5000;
        opts.hyst_oxy0.H3 = 1450; %suggested range: [1200 2000], time constant (s)

        %if pumps go off, default delays to recover, based on plumbing and sensor response
        opts.pumpsNaN.temp1 = 12; %based on jc159, T takes 1/2 s to recover
        opts.pumpsNaN.temp2 = 12;
        opts.pumpsNaN.cond1 = 12;
        opts.pumpsNaN.cond2 = 12;
        opts.pumpsNaN.oxy1 = 8*24; %based on jc159, O takes 8 s to recover
        opts.pumpsNaN.oxy2 = 8*24;

        %try to calculate deck pressure from first 60 s of record, when it is assumed to be stable on deck
        opts.dpoff_calc = 60;

        %most parameters should be flagged whenever pressure is NaN
        fn = setdiff(varnames,{'press','scan','time','pumps','altimeter','dday'});
        opts.badpress = cell2struct(repmat({[NaN NaN]},length(fn),1),fn);

        %no default range limits***

    case 'uway_raw'

        %conservative range limits for all variables
        r = {'head', [-0.1 360.1]; 'pitch', [-5 5]; 'roll', [-7 7];...
            'lon', [-181 181]; 'lat', [-91 91];...
            'airtemp', [-50 50]; 'humid', [0.1 110];...
            'rwindd', [-0.1 360.1]; 'twindd', [-0.1 360.1];...
            'rwinds', [-0.001 200]; 'twinds', [-0.001 200];...
            'airpres', [0.01 1500];...
            'ppar', [-10 1500]*1e6; 'ptir', [-10 1500]*1e6;...
            'spar', [-10 1500]*1e6; 'stir', [-10 1500]*1e6;...
            'sst', [-2 50]; 'temp', [-2 50];...
            'cond', [0 10]; 'trans', [0 105];...
            'dep', [20 7000]; 'depsref', [20 7000]; 'deptref', [20 7000]};
        for no = 1:size(r,1)
            n = munderway_varname([r{no,1} 'var'], varnames, 's');
            for nno = 1:length(n)
                opts.rangelim.(n{nno}) = r{no,2};
            end
        end

        %despike by default only for bathymetry
        n = munderway_varname('depvar', varnames, 's');
        n = union(n, munderway_varname('depsrefvar', varnames, 's'));
        n = union(n, munderway_varname('deptrefvar', varnames, 's'));
        opts.despike = cell2struct(repmat({[10 5 3]},length(n),1),n); %m

        %don't default to searching for/removing repeated or backwards times
        opts.fixtimes = 0;
        opts.check_mono = 0;

    case 'uway_av_ocean'
        %ucsw system things should be NaNed when pump speed out of range, including remote temp (inside inlet)
        fvars = {'temph','temp_remote','temp_tsg','temp_in','fluo','fluor','transmissivity','trans','cond','salinity','psal','conductivity'};
        for no = 1:length(fvars)
            opts.badflow.(fvars{no}) = [-inf 0.6; 2.5 inf];
        end
        %soundvelocity depends on remote temp
        opts.badtemp_remote.soundvelocity = [NaN NaN];
        %conductivity and salinity depend on housing temp
        opts.badtemph.cond = [NaN NaN];
        opts.badtemph.salinity = [NaN NaN];

    case 'uway_av_atmos'
        wvars = {'truwind_e','truwind_n','truwind_dir'};
        for no = 1:length(wvars)
            opts.badtruwind_spd.(wvars{no}) = [NaN NaN];
        end

    otherwise
        opts = 'no default correction coefficients/automatic edits defined';

end

%mask all other vars whenever P is bad
