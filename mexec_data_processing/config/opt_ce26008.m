% processing settings for cruise ce26008

% at the time this file was initialised, MEXEC_G included:
% datatypes.ctd: 'sbe'
% datatypes.tref: 'sbe35'
% datatypes.uway: 'scs'
% datatypes.sadcp: 'codas'
% datatypes.ladcp: 'ix'
% datatypes.moor: 'no'
% data_time_origin_string: '2026-01-01 00:00:00'
% mexec_version: '5ed81ad5 (last commit)'

% CTD station notes:
% cast 1 and 48 aborted, converted from .hex but not processed
% cast 42 aborted, not converted from .hex
% cast 2 deep test cast, cast 3 shallow test dip with ***
% cast 71 and 72 yo-yos, no Niskins
% cast 25 CTD deck box restarted, CTD recorded in 025 and 025b
% cast 22 exported without time elapsed***
%
% record of Niskin samples collected, and Niskin flags observed at collection, in bottle_samples/LOGS/niskin_samples_log.xlsx
% record of underway samples collected in ***
%
% SUNA on *** casts

foundit = false; outofopts = false;
while ~foundit & ~outofopts

    switch opt1

        case 'test'
            foundit = true;
            if ~exist('MEXEC_G','var')
                fprintf(2,'running the cruise options file %s requires global MEXEC_G\n', mfilename)
            elseif ~strcmp(MEXEC_G.opt_cruise,[mfilename '.m'])
                fprintf(2,'this file (%s) is not the cruise options file set in MEXEC_G.opt_cruise (%s)\n',[mfilename '.m'], MEXEC_G.opt_cruise)
            else
                fprintf(1, 'the cruise options file %s has no syntax errors that prevent it from being called\n', mfilename)
            end

        case 'setup'
            switch opt2
                case 'station_lists'
                    foundit = true;
                    %1, 42, 48 were aborted casts; 3 was very shallow dip
                    %to test a cable
                    stnlists.all = [2 4:41 43:47 49:70 71:.1:71.8 72:.1:72.2]; %all CTD casts to process
                    stnlists.stns_short = []; %no non-full-depth casts being processed (if not within ??? m of bottom, different treatment in LADCP processing)
                    stnlists.ar7e = [4:41 43:47 49:51]; %AR7E section
                    stnlists.km = 52:57; %KM
                    stnlists.ta = 58:63; %TA
                    stnlists.kgh = 64:69; %KGH
                    stnlists.berg = 70; %iceberg not quite on KGH line?
                    stnlists.yoyo1 = 71.0:.1:71.8;
                    stnlists.yoyo2 = 72.0:72.2;
                case 'm_stn_string'
                    foundit = true;
                    %CTD station/cast naming convention
                    if ~exist('stn', 'var')
                        stn = input('type stn number ');
                    end
                    if stn<=70
                        stn_string = sprintf('%03d',stn); %used for file names, default: 001, 002, etc.
                    else
                        stn_string = sprintf('%05.1f',stn);
                        % %CE26008_071.cnv is a yo-yo file containing casts
                        % %71.0:71.8; CE26008_072.cnv is a yo-yo file containing
                        % %casts 72.0:72.2
                        % infiles.ctd_raw = fullfile(MEXEC_G.data_root, 'ctd', 'ASCII_FILES', 'CE26008_072.cnv');
                    end
                case 'pfiles'
                    foundit = true;
                    %specify paths and names of processed data files (created by mexec_data_processing, and possibly used by later steps)
                    default_processed_filenames %use the defaults
            end

        case 'adcp_proc'
            %set input files, instrument names, parameters for averaging
            %sadcp data processed using CODAS or another system
            switch opt2
                case 'sadcp_on_station'
                    foundit = true;
                    [sadcp_in, avp] = default_setup_for_adcp('sadcp_on_station', 'os75nb');
                case 'ladcp_cast_params'
                    foundit = true;
                    %uplooker and downlooker files in uppat and dnpat
                    %(allows wildcards in case of rare case of multiple
                    %files for one cast)
                    if stn==6
                        %mistakenly deployed with uplooker as master
                        uppat = ['UL' stn_string '00*m.000'];
                        dnpat = ['DL' stn_string '00*s.000'];
                    else
                        uppat = ['UL' stn_string '00*s.000'];
                        dnpat = ['DL' stn_string '00*m.000'];
                    end
                    [f, p] = default_setup_for_adcp('ladcp_cast_params', uppat, dnpat);
            end

        case 'ctd_proc'
            %set input files and parameters for processing of data from sensors
            %on the CTD frame (other than LADCP)
            switch opt2
                case 'ctd_infiles'
                    foundit = true;
                    %files that are taken as input to initial mexec processing steps
                    ctdin = default_setup_for_ctd('input');
                    ctdin.ctd_raw = fullfile(MEXEC_G.data_root, 'ctd', 'ASCII_FILES', sprintf('%s_%s.cnv', upper(MEXEC_G.mcruise), stn_string));
                    ctdin.ctd_nisk = fullfile(MEXEC_G.data_root, 'ctd', 'ASCII_FILES', sprintf('%s_%s.bl', upper(MEXEC_G.mcruise), stn_string));
                    if stn==25
                        %cast split over two .cnv files, 025 and 025b
                        ctdin.ctd_append.stn_strings = {'025b'};
                        ctdin.ctd_append.scan_offsets = 154152;
                    elseif stn==71
                        %files CE26008_071.cnv and CE26008_072.cnv contain casts 071.0, 071.1, ... 072.0, 072.1, 072.2. msbe_01_load produces a file for each cast, so stn_string includes the decimal
                        ctdin.ctd_raw = fullfile(MEXEC_G.data_root, 'ctd', 'ASCII_FILES', 'CE26008_071.cnv');
                        ctdin.ctd_nisk = 'no file';
                        %one cnv file contains 9 yo-yo casts stn_string and end scan for each new file to be split off one cnv file
                        a = {'071.0' 35334;
                            '071.1' 63917;
                            '071.2' 91835;
                            '071.3' 121035;
                            '071.4' 151810;
                            '071.5' 180860;
                            '071.6' 210901;
                            '071.7' 242311;
                            '071.8' inf};
                        ctdin.ctd_split.stn_strings = a(:,1);
                        ctdin.ctd_split.end_scans = a(:,2);
                        ctdin.ctd_raw = fullfile(MEXEC_G.data_root, 'ctd', 'ASCII_FILES', 'CE26008_071.cnv');
                        ctdin.ctd_nisk = 'no file';
                    elseif stn==72
                        %one cnv file contains 3 yo-yo casts
                        ctdin.ctd_split.stn_strings = {'072.0';'072.1';'072.2'};
                        ctdin.ctd_split.end_scans = {74124; 132166; inf};
                        ctdin.ctd_raw = fullfile(MEXEC_G.data_root, 'ctd', 'ASCII_FILES', 'CE26008_072.cnv');
                        ctdin.ctd_nisk = 'no file';
                    end
                    %extra step: edit header (e.g. comment, or fldserial)
                    ctdin.ctd_extra = {'h.comment = replace(replace(h.comment,''PSO: Caroline Cusack'',''PSO: Yvonne Firing'');', '', '';...
                        'h.platform_number = ''CE26008'';','',''};
                    if stn==22
                        %add time since it was not exported
                        ctdin.ctd_extra = [ctdin.ctd_extra;
                            'd.time = d.scan/24;', 'time', 'seconds since 2026-07-28 15:41:17'];
                    end
                    %uploaded in terminal from sbe35, used by msbe35_01
                    %containing the station number; use negative to indicate
                    %distance from end e.g. [-6:-4] for dy113_SBE35_CTD_010.asc
                case 'raw_edits_corrs'
                    foundit = true;
                    co = default_conversions_and_edits(['ctd_' MEXEC_G.datatypes.ctd], h.fldnam); %set co.hyst_oxy0 and co.pumpsNaN
                    %use rangelim first to exclude large spikes
                    co.rangelim.press = [-1.25 3300];
                    if stn<=45
                        co.rangelim.cond1 = [3 5];
                    else
                        co.rangelim.cond1 = [2.5 5];
                    end
                    co.rangelim.cond2 = co.rangelim.cond1;
                    co.rangelim.temp1 = [-2 18]; co.rangelim.temp2 = co.rangelim.temp1;
                    co.rangelim.turbidity = [0 1];
                    co.rangelim.fluor = [-0.05 8]; %leave values below 0 as this could be a calibration issue?
                    co.rangelim.transmittance = [0 100];
                    co.rangelim.turbidity = [0 1];
                    %co.rangelim.par = [0 100];
                    %then despike with 2 repetitions of a 12-scan median
                    %despiker
                    co.despike.press = [2 12; 2 12]; %avg 1m/s so 2 dbar/0.5 s is large
                    co.despike.temp1 = [0.5 12; 0.5 12];
                    co.despike.cond1 = [0.02 12; 0.02 12];
                    co.despike.temp2 = co.despike.temp1;
                    co.despike.cond2 = co.despike.cond1;
                    %23 has an oddity where the regularly-occurring spike
                    %in oxy2 stops at the bottom stop; meanwhile on 24 it
                    %looks worse there if anything, also on 28. likely
                    %depends on the wireout.
                    %025 unfortunately oxy2 also goes completely bad on the upcast
                    if stn<=34 %oxy1 is s/n 3339, oxy2 is s/n 2819
                        if ismember(stn,[2 13:15 18 19 21 22 24:32 34])
                            co.badscan.oxy1 = [-inf inf]; %2 bad coeffs, 13-15, 18, 22 have numerous/prolonged steps, others have too many bad segments, especially on the downcast
                        else
                            co.rangelim.oxy1 = [155 275];
                        end
                        co.rangelim.oxy2 = [170 290];
                        if stn==25
                            co.badscan.oxy2 = [151660 inf];
                        end
                    elseif stn>=35 && stn<=45 %oxy1 is s/n 3339, oxy2 is s/n 2819
                        co.badscan.oxy1 = [-inf inf]; %will have too many gaps to correct for hysteresis. 39 is missing points even in the cnv/raw stage
                        %co.rangelim.oxy1 = [215 290];
                        co.rangelim.oxy2 = [230 310];
                    elseif stn>=46 && stn<=58 %oxy1 is s/n 3339, oxy2 is s/n 2819
                        if ismember(stn,[46 52 53 56 57])
                            co.badscan.oxy1 = [-inf inf];
                        else
                            co.rangelim.oxy1 = [230 385];
                        end
                        co.rangelim.oxy2 = [240 390];
                    elseif stn>=59 && stn<=62 %oxy1 is s/n 2539, oxy2 is s/n 2819
                        co.rangelim.oxy2 = [260 385];
                        co.rangelim.oxy1 = [240 370];
                    elseif stn>=63 && stn<=68 %oxy1 is s/n 2819, oxy2 is s/n 2539
                        if ismember(stn,[63 66 68])
                            co.badscan.oxy1 = [-inf inf];
                        else
                            co.rangelim.oxy1 = [260 400];
                        end
                        co.rangelim.oxy2 = [230 400];
                    elseif stn>=69 %oxy1 is s/n 2819, oxy2 is s/n 2539
                        co.badscan.oxy1 = [-inf inf]; %not worth keeping oxy1 for these casts
                        co.rangelim.oxy2 = [220 400];
                    end
                    if ~isfield(co,'badscan') || ~isfield(co.badscan,'oxy1')
                        co.special.oxy1 = {
                            %@(x) isnan(median_despike(x(:,1)./x(:,2),24*20,0.02,[])) | [false; abs(diff(x(:,1)))>1], {'oxy1','oxy2'};...
                            @(x) isnan(oxy_spikeclean(x,24,0.02)), {'oxy1'}};
                        co.despike.oxy1 = [3 24; 3 24];
                    end
                    co.despike.oxy2 = [3 24; 3 24];
                    co.dpoff_checked = [(71.1:.1:71.8)', repmat(0.278,8,1);... %use dpoff from cast 71 for all yos in this set
                        [72.1;72.22], repmat(0.274,2,1)]; %use dpoff from cast 80 for all yos in this set
                    co.dooxy1V = 0; co.dooxy2V = 0; %don't recalculate oxy from V (set to 1 or 2 to recalculate using temp1 or temp2)
                    %set re_dooxyhyst = 1 to (re)do the oxygen hysteresis correction:
                    % if a correction was already applied in SBE processing,
                    %   reverse it using hyst_oxy0 (set in sbe_ctd_coeffs
                    %   above), then apply oxygen hysteresis correction
                    %   hyst_oxy1 (for oxy1) and hyst_oxy2 (for oxy2)
                    co.re_dooxyhyst = 1; %default: chose not to apply in SBE processing, so need to apply here even if coefficients not changed from default
                    co.hyst_oxy1 = co.hyst_oxy0; %apply default coefficients (defined in sbe_ctd_coeffs) to oxy1
                    co.hyst_oxy2 = co.hyst_oxy0;
                    co.hyst_oxy2.H3 = 1450;
                    co.hyst_oxy2.H1 = -0.026;
                    % number of seconds to shift oxygen earlier, based on delay in membrane response (varies from 1-8 S partially depending on temperature)
                    co.oxy_align = 1.5; %make upcast oxy(potemp) line up with downcast
                    co.doturbV = 0; %don't recalculate turbidity from V
                                case 'tref_infiles'
                    ctdin.sbe35 = fullfile(MEXEC_G.data_root, 'ctd', 'ASCII_FILES', 'SBE35', sprintf('%s_*.txt', upper(MEXEC_G.mcruise)));
                    ctdin.sbe35_stnind = -6:-4; %stnind is indices in filename sbe35file normally
                case 'tref_irreguar_parse'
                    foundit = true;
                    %deal with combined file(s)
                    if strcmp(file_list{kf},'CE26008_002_003.txt')
                        m = t.datnum<datenum(2026,7,24,10,0,0);
                        t.statnum(m) = 2;
                    elseif strcmp(file_list{kf},'CE26008_005_006_007.txt')
                        m = t.datnum<datenum(2026,7,25,5,0,0);
                        t.statnum(m) = 5;
                        m = t.statnum==7 & t.datnum<datenum(2026,7,25,9,0,0);
                        t.statnum(m) = 6;
                    end
                case 'tref_flags'
                    foundit = true;
                    %convention to follow: as for CTD or as for bottle data?
                    %no defaults
            end
            switch opt2
                case 'ctd_cals'
                    foundit = true;
                    co.docal.temp = 0; %do not apply any user calibration to temp
                    co.docal.cond = 0; %do not apply any user calibration to cond
                    co.docal.oxy = 0; %do not apply any user calibration to oxy
                    co.docal.fluor = 0; %etc
                    co.docal.transmittance = 0; %etc
                case 'sensor_choice'
                    foundit = true;
                    %we often have a pair of CT sensors (temp1, cond1 and
                    %temp2, cond2) and sometimes a pair of DO sensors
                    %(oxy1, oxy2); the preferred sensor (can vary by cast) will
                    %be copied to suffix-less temp, cond and oxy
                    %ts_choice and o_choice are not required to be the same,
                    %but it may be preferrable as temp1 will have been used to
                    %calculate oxy1 from volts, and temp2 to calculate oxy2
                    if stn == 4 %oxy1 switched to good cable, oxy2 off
                        ts_choice = 1;
                        o_choice = 1;
                    else
                        ts_choice = 2; %CTD2 is preferred; temp = temp2, cond = cond2
                        o_choice = 2; %oxygen 1 on bad y-cable (shared with par but par end okay), so CTD DO2 is preferred; oxy = oxy2
                    end
                case 'ctd_checkplots'
                    foundit = true;
                    saltype = 'psal'; %plot practical salinity
                case '1hz'
                    foundit = true;
                    av1hz = default_setup_for_ctd('1hz');
                case 'profiles'
                    foundit = true;
                    pp = default_setup_for_ctd('profiles');
                case 'cast_divide'
                    foundit = true;
                    force_auto.start = 0; force_auto.bot = 0; force_auto.end = 0;
                case 'rawshow'
                    foundit = true;
                    pp = default_edplot_settings('ctd_raw');
                    pp.yl.temp = [0 18]; pp.yl.cond = [3 5]; pp.yl.oxy = [120 300];
                    pp.yl.press = [-1 ceil(d.press(find(abs(d.scan-ddcs.scan_bot)<1,1,'first'))/100)*100+10];
                    pp.yl.fluor = [0 8]; pp.yl.par = [0 40];
                    if stn>24
                        pp.yl.oxy = [180 320];
                    end
                    if stn>40
                        pp.yl.temp = [-2 10]; pp.yl.cond = [2.5 4.5]; pp.yl.oxy = [200 380];
                        pp.yl.fluor = [0 5];
                    end
                    pp.yl.turbidity = [0 1]; pp.yl.transmittance = [60 101]; pp.yl.par = [0 200];
                    doed = 1; %always end mctd_raw_show_check by running mctd_rawedit (can turn this off in opt_cruise)
                    %ctd flags: 1 not calibrated, 2 acceptable, 3 questionable
                    %,4 bad, 5 not reported, 6 interpolated over > 2 dbar, 7
                    %despiked
                    edit_vars_exclude = {'pressure_temp'}; %starts with press but don't plot this
                    edit_vars_exclude = [edit_vars_exclude 'par_corrected']; %this seems to be identically 0 so don't bother
                case 'nisk_numbers'
                    foundit = true;
                    nisknum_all = (0:24)'; %replace with S/N, bedford number, etc.
                    niskpos_all = (0:24)'; %position on firing carousel
                    [~,ia,ib] = intersect(data.niskin_position,niskpos_all); %***this should be in the main function?
                    data.niskin_number(ia) = nisknum_all(ib);
                case 'nisk_fir_av'
                    foundit = true;
                    nfopts = default_setup_for_ctd('nisk_fir_av');
            end

        case 'samp_proc'
            switch opt2
                case 'nisk_flags'
                    niskin_flag(position==3) = 4; %latch does not release
                case 'samp_infiles'
                    foundit = true;
                    helptext = 'set list of files to load for a particular samtyp, and set sopts to specify how to read in csv/spreadsheet files';
                    %nisk_samp_flags file is a spreadsheet or .csv created
                    %by mfir_00_init and updated by the user based on niskin
                    %sampling logsheets, as well as by mfir_01_concat
                    sampin.nisk_samp_flags = fullfile(MEXEC_G.data_root, 'bottle_samples', 'niskin_samples_log_ce26008.csv'); %flags from sampling logsheet (leaks or misfires)
                    %uway_samp_flags file is a spreadsheet or .csv created
                    %by user and includes columns for date, time, parameter
                    %sampled, and flag
                    sampin.uway_samp_flags = fullfile(MEXEC_G.data_root,'bottle_samples','uway_samples_log_ce26008.csv');
                    sampin.uway_samp_flags_cols = {'sampler','date','time','sample','bottleLabel','notes'};
                    sampin.uway_samp_flags_parse = {'d.sampnum = (2026*1e4+d.date)*1e4 + d.time;';...
                        'd.sample = cellfun(@(x) replace(x,''salt'',''botpsal'');'};
                    sopts.remove_empty_cols = 1;
                    if exist('samtyp','var')
                        switch samtyp
                            case 'ulog'
                            case 'chl'
                            case 'oxy'
                                files = {fullfile(MEXEC_G.MDIRLIST.M_BOT_OXY,'Oxygen_concentration_calculation_worksheet_final.xlsx')};
                                sopts.numhead = 9;
                                %force column names and types
                                ct = {'statnum','double';...
                                    'position','double';...
                                    'd','char';...
                                    'botno','char';...
                                    'botvol25','double';...
                                    'blank_titre','double';...
                                    'vol_std','double';...
                                    'std_titre','double';...
                                    'fix_temp','double';...
                                    'bot_vol_tfix','double';...
                                    'sample_titre','double';...
                                    'iodatemol','double';...
                                    'n_o2','double';...
                                    'conc_o2','double';...
                                    'notes','char'};
                                sopts.VariableNames = ct(:,1)';
                                sopts.VariableTypes = ct(:,2)';
                                sopts.sheets = 1:15;
                            case 'sal'
                                %files = {dir(fullfile(MEXEC_G.MDIRLIST.M_BOT_SAL,'portasal*.csv')).name};
                                %files = cellfun(@(x) fullfile(MEXEC_G.MDIRLIST.M_BOT_SAL,x),files,'UniformOutput',false);
                                files = {fullfile(MEXEC_G.MDIRLIST.M_BOT_SAL,'sal_all.csv')};
                                ct = {'bottle_no','char';...
                                    'reading1','double';...
                                    'reading2','double';...
                                    'reading3','double';...
                                    'reading4','double';...
                                    'cellT','double';...
                                    'sampnum','double';...
                                    'runtime','char';...
                                    'notes','char'};
                                sopts.VariableNames = ct(:,1)';
                                sopts.VariableTypes = ct(:,2)';
                                sopts.numhead = 4;
                            case 'nut'
                            case 'co2'
                            case 'cfc'
                            case 'doc'
                            case 'iso'
                        end
                    end
                case 'samp_file_parse'
                    foundit = true;
                    clear varmap
                    %keepothervars, varmap
                    addcomment = '';
                case 'parse'
                    foundit = true;
                    switch samtyp
                        case 'sal'
                            ssw_k15 = 0.99983;
                            ssw_batch = 'P169';
                            %combine replicates in different columns
                            sdata.reading = [sdata.reading1 sdata.reading2 sdata.reading3 sdata.reading4];
                            sdata.reading(cellfun(@(x) contains(x,'bad'),sdata.notes),:) = NaN;
                            sdata.runtime = datetime(sdata.runtime,'InputFormat','MMddHHmm');
                            sdata.flag = 2+zeros(size(sdata.reading));
                            sdata.flag(cellfun(@(x) contains(x,'bad'),sdata.notes)) = 4;
                            sdata.flag(cellfun(@(x) contains(x,'questionable'),sdata.notes)) = 3;
                            sdata.flag(strcmp('ignore readings 3 and 4',sdata.notes),3:4) = 4;
                            sdata.flag(strcmp('start level a little low still on shoulder',sdata.notes),:) = 3;
                            sdata.flag(strcmp('larger variations',sdata.notes),:) = 3;
                            sdata.flag(strcmp('Mislabeled?',sdata.notes),:) = 3;
                            %sdata(sdata.flag(:,1)==2 & ~cellfun('isempty',sdata.notes),:)
                            sdata.reading(sdata.flag==4) = NaN;
                        case 'oxy'
                            sdata.flag = 2+zeros(size(sdata.statnum));
                            m = ~cellfun('isempty',sdata.notes);
                            sdata.flag(m) = 5; %various notes mean (should) not (be) reported
                            sdata.sample_titre(m) = NaN;
                            sdata.conc_o2(m) = NaN;
                            sdata(:,ismember(sdata.Properties.VariableNames,{'botno','botvol25','notes','statnum','position'})) = [];
                    end
                case 'samp_repls'
                    foundit = true;
                    %threshold to use to check replicate agreement (set to 0 to
                    %skip checking that sample type)
                    rc.chl = [1 2]; %compare by ratio, highlight differences over factor of 2
                    rc.oxy = [2 0.01]; %compare by ratio, highlight differences over +/- 1%
                    rc.nut = [2 0.05]; %compare by ratio, highlight differences over +/- 5%
                    rc.sal = [0 1e-5]; %compare (salinometer reading) by difference, highlight differences over +/- 1e-5
                    rc.co2 = [2 0.05]; %***confirm default
                    rc.sbe35 = 0; %no threshold but if set to 1, check ascii file download quality (rarely necessary)
                case 'samp_flags'
                    foundit = true;
                    if ~MEXEC_G.quiet || (exist('helpmode','var') && helpmode)
                        ft = flag_conventions('woce','samp');
                        fprintf(1,'WOCE flags: \n%s', ft{:})
                    end
                    %***these should be set using gui and editlogs and
                    %apply_edits, so record is all in one place. only niskin
                    %flags should be set in opt_cruise*** also data file
                    %metadata should list location/name pattern of editlogs
                    %files (when they exist/have been applied)
                case 'oxy_calc'
                    foundit = true;
                    %calculate oxygen concentration (umol/kg) from winkler
                    %titre volume and fixing temperature?
                    calc_oxy_from_titre = true;
                case 'nut_calc'
                    foundit = true;
                    %***convert units?
                case 'sal_calc'
                    foundit = true;
                    %***
            end

        case 'uway_proc'
            switch opt2
                case 'scs_skip'
                    foundit = true;
                    skip = {'USBL'};
                case 'scs_nmea_form'
                    foundit = true;
                    colsi = {}; colsf = {};
                    untsi = {}; untsf = {};
                case 'scs_nmea_custom'
                    foundit = true;
                    inform = '';
                case 'uway_ascii_parse'
                    foundit = true;
                    if exist('inform','var') && ~isempty(inform) && ~strcmp(inform,'none')
                        t = ua_times_parse(t, MEXEC_G.data_time_origin_string, 'inform', inform);
                    elseif strcmp(inform,'none')
                        t.time = [1:length(t.lat)]'+t0; t.Properties.VariableUnits(end) = {'temporary invented seconds'};
                        t.dday = t.time/86400; t.Properties.VariableUnits(end) = {'temporary invented days'};
                    else
                        t = ua_times_parse(t, MEXEC_G.data_time_origin_string);
                    end
                    if sum(strcmp(t.Properties.VariableNames','msg')) && strcmp(t.msg(1),'$PSXN')
                        t = t(t.linetype==23,:);
                    end
                    m = strcmp(t.Properties.VariableNames,'nslatitude');
                    if sum(m)
                        if strcmp(t.Properties.VariableUnits(m),'cdegrees')
                            t.lat = t.nslatitude/100;
                        else
                            t.lat = t.nslatitude;
                        end
                        t.lat(strcmp(t.ns,'S')) = -t.lat(strcmp(t.ns,'S'));
                        t.Properties.VariableUnits{strcmp(t.Properties.VariableNames,'lat')} = 'degrees N';
                    end
                    m = strcmp(t.Properties.VariableNames,'ewlongitude');
                    if sum(m)
                        if strcmp(t.Properties.VariableUnits(m),'cdegrees')
                            t.lon = t.ewlongitude/100;
                        else
                            t.lon = t.ewlongitude;
                        end
                        t.lon(strcmp(t.ew,'W')) = -t.lon(strcmp(t.ew,'W'));
                        t.Properties.VariableUnits{strcmp(t.Properties.VariableNames,'lon')} = 'degrees E';
                    end
                    m = strcmp(t.Properties.VariableNames,'psxn_heave');
                    if sum(m)
                        t.heave = cellfun(@(x) str2double(x(1:end-3)), t.psxn_heave);
                        t.Properties.VariableUnits{strcmp(t.Properties.VariableNames,'heave')} = 'm';
                    end
            end
            switch opt2
                case 'uway_raw_tstep_save'
                    foundit = true;
                    %subsample high-frequency streams and match up different
                    %messages from the same system by rounding timestamp
                    %if your samples are coming in at a *regular* high
                    %frequency (e.g. 40Hz on the SDA), set stepfreq_force to
                    %subsample to (approximately) 1/tstep_force hz before
                    %saving
                    stepfreq_force = [];
                    %round time to nearest tstep_resol s before saving, to
                    %avoid precision-related duplicate time steps (lots of
                    %time steps that have data from A but not B, or B but not A) later
                    tstep_resol = 1; %this should be much shorter than the later averaging interval (e.g. 30 or 60 s)
                case 'uway_raw_edit'
                    foundit = true;
                    opts = default_conversions_and_edits('uway_raw',h.fldnam);
                    handedit = 0;
                case 'uway_sensor_unit_conversions'
                    foundit = true;
                    so = struct(); %default: none, parameters are read from database in physical units
                case 'avedit'
                    foundit = true;
                    uopts = struct();
                    tvars = fieldnames(dg)';
                    tvars = [tvars(cellfun(@(x) contains(x,'time'),tvars)) 'dday'];
                    vars_to_ed.g1 = {setdiff(fieldnames(dg)',tvars)};
                    switch datatype
                        case 'bathy'
                            handedit = 1;
                        case 'ocean'
                            handedit = 1;
                            uopts = default_conversions_and_edits('uway_av_ocean',h.fldnam);
                            pp = default_edplot_settings('uway_av_ocean');
                        case 'atmos'
                            handedit = 1;
                            uopts = default_conversions_and_edits('uway_av_atmos',h.fldnam);
                            pp = default_edplot_settings('uway_av_atmos');
                        case 'nav'
                            handedit = 0;
                    end
                case 'tsg_cals'
                    foundit = true;
                    uo.docal.temp = 0; %do not apply any calibration to tsg temp
                    uo.docal.cond = 0; %etc
                    uo.docal.fluor = 0; %etc
                    if isfield(uo,'calstr')
                        uo = rmfield(uo,'calstr'); %no default, must be set by opt_{cruise}
                        %see opt_sd025 for examples
                    end
            end

        case 'outputs'
            switch opt2
                case 'grid'
                    foundit = true;
                    %compile and grid these sensor variables:
                    ctd_regridlist  = {'temp', 'psal', 'potemp', 'oxy', 'fluor', 'transmittance', 'par'};
                    %and these sample variables:
                    sam_gridlist = {'botoxy', 'silc', 'phos', 'totnit', 'botpsal', 'dic', 'talk', 'ph'};
                    mgrid.sdata_flag_accept = [2 3]; %***or just 2
                    if contains(section,'ar7e')
                        mgrid.xlim = 2; mgrid.zlim = 4;
                    elseif contains(section,'km')
                        mgrid.xlim = 2; mgrid.zlim = 4;
                    elseif contains(section,'ta')
                    elseif contains(section,'kgh')
                    end
                    if strcmp(section,'ungridded')
                        otfile = fullfile(MEXEC_G.data_root,'ctd',['allctd_' MEXEC_G.mcruise '_2db.mat']);
                    elseif strcmp(section,'quick')
                        otfile = fullfile(MEXEC_G.data_root,'ctd',['allctd_' MEXEC_G.mcruise '_quick.mat']);
                    else
                        otfile = fullfile(MEXEC_G.data_root,'mapped',['grid_' MEXEC_G.mcruise '_' section '.mat']);
                    end
                case 'plot' %***
                    foundit = true;
                    station_depth_width = 0;
                    bottle_depth_size = 0;
            end

    end
    outofopts = true;

end

if ~foundit
    if exist('opt2','var')
        fprintf(2,'opt1 = ''%s'', opt2 = ''%s'' was not found in %s\n',opt1,opt2,mfilename)
    else
        fprintf(2,'opt1 = ''%s'' with no opt2 was not found in %s\n',opt1,mfilename)
    end
end