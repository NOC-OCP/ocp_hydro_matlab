function m_setup(varargin)
%  m_setup: to be run before attempting any mexec processing of
%  cruise data; sets up environment (global variables and paths)
%
%  for a given cruise, you can configure the first block of code below
%  initially. the first time this is run, the cruise options file will be
%  initialised, and other processing parameters should be set there
%
%  for later processing you may then just change the first block of code,
%  or at most down to line containing "End of items to be edited on each
%  site/cruise"
%
%
%  you can also pass selected fields (below) to MEXEC_G by passing a
%  structure as input, e.g.:
%    >> m_setup(MEXEC_G_user)
%    these may be useful if you want to reprocess an old cruise's data with
%    a newer branch's software.
%      mcruise (e.g. 'jc238')
%      data_time_origin_string (e.g. '2022-01-01 00:00:00)
%      SITE_suf (e.g. 'atsea' or 'atnoc' to make SITE 'jc238_atsea' etc.)
%      data_root (e.g. '~/cruises/jc238/mcruise/data/')
%      mexec_shell_scripts (if you are using them to sync data at sea,
%        specify the path)
%      datatypes is itself a structure with fields specifying the types of
%        data available for processing:
%        ctd ('sbe') or 'rbr'
%        nisk ('sbe')
%        tref ('sbe35') or 'no'
%        sadcp ('codas') or 'no'
%        ladcp ('ix') or 'no'
%        uway ('rvdas', 'scs', 'techsas', or 'no')
%      quiet (2) 0 to make both mexec_processing_scripts and
%        file_tools/mexec programs verbose, 1 to make only
%        mexec_processing_scripts verbose, 2 to minimise intermediate
%        output to screen
%
%  note: m_setup is necessary for reading in raw data and outputting
%  mexec-processed files, but if you only want to use mexec tools to
%  read/parse existing mexec-format files (e.g. mload, mloadq,
%  m_commontime), just add ocp_hydro_matlab and its subdirectories to your
%  path
%

clear MEXEC_G
global MEXEC_G

%defaults that can be overwritten by input structure: what cruise is being
%processed, where, and possibly in parallel or not?  
MEXEC_G.mcruise='ce26008';
%directory that contains/will contain raw and processed data
%MEXEC_G.data_root = '/noc/mpoc/eurogoship/ce26008/data'; 
%MEXEC_G.data_root = '/data/pstar/projects/osnap/cruises/dy214/data';
MEXEC_G.data_root = '/data/pstar/projects/goship/cruises/ce26008/data';
MEXEC_G.SITE_suf = 'atnoc'; % common suffixes 'atsea', 'athome', '', etc.
%quiet flag: if 0, both file_tools/mexec programs and mexec_data_processing
%programs will be verbose; if 1, only the latter; if 2, neither 
MEXEC_G.quiet = 2;
%usually don't change the next line, unless temporarily to try a different
%configuration/different choices for processing parameters
MEXEC_G.opt_cruise = ['opt_' MEXEC_G.mcruise '.m']; 
if strcmp(MEXEC_G.SITE_suf,'atsea') && exist('data/pstar/programs/repos_github/mexec_exec','dir')
    %we are probably working on a NOC Linux workstation and want to sync
    %data over before processing
    MEXEC_G.mexec_shell_scripts = '/data/pstar/programs/repos_github/mexec_exec/'; %optional; only relevant for on-ship processing to run bash scripts to sync data to Linux workstations
    %and there are multiple users processing at once (potentially)
    MEXEC_G.multiuser = true;
else
    %can change this, for instance if multiple people may be working on a shoreside networked
    %drive
    MEXEC_G.multiuser = false;
end
%not generally recommended to change the following, but you can
MEXEC_G.perms = [664; 775]; % permissions for files and directories (n*x systems), keep rwX for at least user + group to allow multiple users to modify the processed files
% path for directory with housekeeping (version and history) files
housekeeping_root = fullfile(MEXEC_G.data_root, 'mexec_housekeeping');

%replace above with any user-supplied parameters for this session/run
if nargin>0 && isstruct(varargin{1})
    MGu = varargin{1};
    fnu = fieldnames(MGu);
    for fno = 1:length(fnu)
        MEXEC_G.(fnu{fno}) = MGu.(fnu{fno});
    end
end
clear MGu

%%%%% with luck, you don't need to edit anything after this for standard installations %%%%%

fprintf(1,'m_setup for %s mexec (ocp_hydro_matlab)\n', MEXEC_G.mcruise)
%add ocp_hydro_tools to path
MEXEC_G.mexec_source_root = fileparts(which('m_setup'));
if isempty(which('mexec_defaults_all')) || isempty(which('m_common'))
    fprintf(1,'adding %s to path',MEXEC_G.mexec_source_root)
    % add paths at and below source
    addpath(genpath(MEXEC_G.mexec_source_root))
    rmpath(genpath(fullfile(MEXEC_G.mexec_source_root,'.git')))
end

%find cruise metadata and add to MEXEC_G
MEXEC_G.metadata_file = ['metadata_' MEXEC_G.mcruise '.m'];
if ~exist(MEXEC_G.metadata_file,'file')
    warning('create cruise metadata file, enter to continue')
    pause
end
run(MEXEC_G.metadata_file)
check_add_metadata
%set time origin string in MEXEC_G based on metadata file
MEXEC_G.data_time_origin_string = [num2str(MEXEC_G.cruise.start(1:4)) '-01-01 00:00:00']; %yyyy-MM-dd HH:mm:SS, usually midnight on 1 Jan of the start year of the cruise. do not change once processing for a given cruise has started!

% set more defaults
MEXEC_G.SITE = [MEXEC_G.mcruise '_' MEXEC_G.SITE_suf];
MEXEC_G = rmfield(MEXEC_G, 'SITE_suf');
MEXEC_G.PLATFORM_TYPE= 'ship';
MEXEC_G.PLATFORM_NUMBER = ['Cruise ' upper(MEXEC_G.mcruise)];
MEXEC_G.COMMENT_DELIMITER_STRING = ' \n ';     % This setting should not normally be changed

% cruise-specific settings
if ~exist(MEXEC_G.opt_cruise,'file')
    create_opt_cruise
    %also runs test at the end
else
    %just test the syntax
    opt1 = 'test'; run(MEXEC_G.opt_cruise)
end

% location processing and writing mexec files
if isempty(MEXEC_G.data_root) || ~exist(MEXEC_G.data_root,'dir')
    MEXEC_G.data_root = input('input path to data directory (e.g. ~/cruises/ce26008/data/) where processed data will be written   ','s');
else
    fprintf(1,'working in %s\n',MEXEC_G.data_root)
end

% underway data streams and variable definitions
if ~isempty(MEXEC_G.uway)
    init_uway_define
end

% Check existence and availability of version lock file, if it is set to be used
if MEXEC_G.multiuser
    init_check_version_file(housekeeping_root)
end

% Check existence of history directory and make if necessary
MEXEC_G.HISTORY_DIRECTORY = fullfile(housekeeping_root, 'history');
if exist(MEXEC_G.HISTORY_DIRECTORY,'dir') ~= 7
    disp('history directory does not seem to exist; will create it');
    mkdir(MEXEC_G.HISTORY_DIRECTORY); mfixperms(MEXEC_G.HISTORY_DIRECTORY,'dir');
end


%%%%% subfunctions %%%%%

%%% check the cruise metadata, add some more items, and check for external software libraries %%%
function check_add_metadata

m_common

%check cruise.start
pass = false;
try
    if ischar(MEXEC_G.cruise.start) && length(MEXEC_G.cruise.start)==8
        s = str2num([MEXEC_G.cruise.start(1:4), ' ', MEXEC_G.cruise.start(5:6), ' ', MEXEC_G.cruise.start(7:8)]);
        if s(1)>1900 && s(2)>=1 && s(2)<=12 && s(3)>=1 && s(3)<=31
            pass = true;
        end
    end
catch
end
if ~pass
    warning('metadata file %s must set MEXEC_G.cruise.start as yyyymmdd string; fix and enter to continue', MEXEC_G.metadata_file)
    pause
    run(MEXEC_G.metadata_file)
end

[MEXEC_G.PLATFORM_IDENTIFIER, expopre] = ship_codes(MEXEC_G.mcruise(1:2));
if isfield(MEXEC_G.cruise,'start')
    MEXEC_G.cruise.expocode = [expopre MEXEC_G.cruise.start];
end

%display summary of what is being processed
c = {'casts','uway','bottles','moored'};
for no = 1:length(c)
    if ~isempty(MEXEC_G.(c{no}))
        fprintf(1,'found metadata for %s ( ',c{no})
        t = setdiff(fieldnames(MEXEC_G.(c{no}))','submitter');
        fprintf(1,'%s ',t{:})
        fprintf(1,')\n')
    end
end
fprintf(1,'processing using settings in %s\n', MEXEC_G.opt_cruise)

%information on the ocp_hydro_matlab version
if isunix
    cdir = pwd; 
    cd(MEXEC_G.mexec_source_root)
    [s,c] = system('git log -1 | head -1');
    if s==0 && length(c)>=15 && ~contains(c, 'fatal:') && strcmp(c(1:6),'commit')
        MEXEC_G.mexec_version = [c(8:15) ' (last commit)'];
    end
    cd(cdir)
    clear s c cdir pdir
end
if ~isfield(MEXEC_G,'mexec_version')
    warning('could not detect mexec version information; suggest setting MEXEC_G.mexec_version manually\n')
    MEXEC_G.mexec_version = '';
end

%information on the user
[status, uuser] = system('whoami');
if status ~= 0; uuser = 'user_not_identified'; end
[status, uname] = system('uname -n');
if status ~= 0; uname = 'unixname_not_identified'; end
[~, dat] = version(); MEXEC_G.MMatlab_version_date = datenum(dat);
if MEXEC_G.MMatlab_version_date>=datenum(2016,1,1)
    uuser = replace(uuser,newline,''); %strip newlines out of unix response
    uname = replace(uname,newline,''); %strip newlines out of unix response
else
    uuser = uuser(1:end-1);
    uname = uname(1:end-1);
end
MEXEC_G.MUSER = [uuser ' on ' uname];

% check if required software toolboxes are on path, try to avoid conflicts
% between m_moorproc_toolbox and LDEO_IX, and store information on other
% toolboxes

slibs.seawater = 'sw_svel';
slibs.gsw_matlab = 'gsw_CT_from_t';
if isfield(MEXEC_G.casts,'ladcp') && contains(lower(MEXEC_G.casts.ladcp.processing),'ix')
    l = 1;
    if ~isempty(MEXEC_G.moored)
        l = input('processing ladcp (1) or moored (2) data this session?  ');
    end
    if l==1
        %check paths for LDEO_IX below
        slibs.LDEO_IX = 'getinv';
    else
        %if LDEO_IX is on path, remove because there are conflicts with
        %names of functions in mooring toolbox
        prm = which('getinv');
        if ~isempty(prm)
            rmpath(genpath(prm))
        end
    end
end
slibs.gamma_n = 'eos80_legacy_gamma_n';
%slibs.m_map = 'm_coast';

ls = fieldnames(slibs);
for no = 1:length(ls)
    w = which(slibs.(ls{no}));
    if isempty(w)
        warning('%s not found, add to path',ls{no})
    else
        %store directory name (informative if it contains version)
        [~,MEXEC_G.slibs.(ls{no}),~] = fileparts(fileparts(w));
    end
end


%%% ship metadata %%%
function [ship, expopre] = ship_codes(cc)
%lookup for ship name from 2-letter code
switch cc
    case 'di'
        ship = 'RRS Discovery';
        expopre = '';
    case 'dy'
        ship = 'RRS Discovery';
        expopre = '74EQ';
    case 'jc'
        ship = 'RRS James Cook';
        expopre = '740H';
    case 'sd'
        ship = 'RRS Sir David Attenborough';
        expopre = '';
    case 'jr'
        ship = 'RRS James Clark Ross';
        expopre = '74JC';
    case 'kn'
        ship = 'RV Knorr';
        expopre = '';
    case 'en'
        ship = 'RV Endeavor';
        expopre = '';
    case 'ce'
        ship = 'RV Celtic Explorer';
        expopre = '54CE';
    case 'md'
        ship = 'RV Marion Dufresne';
        expopre = '';
    otherwise
        expopre = '';
        ship = input('ship ID not recognised in cruise; enter platform identifier (ship long name), e.g. ''RRS James Cook'' ','s');
        warning('add case to %s', mfilename); pause(0.1)
end


%%%% define the underway data streams and check access; create directories*** %%%%
function init_uway_define
%***still need to configure where directories are for some applications***
try
    mutv = mudefine; %***test for currency?
    fprintf(1,'using cached %s stream/table list & mstar lookup\n',MEXEC_G.Mshipdatasystem)
catch
    try
        fprintf(1,'regenerating mstar-stream/table lookup by running mudefine(''redo'')\n')
        mutv = mudefine('redo');
        fprintf(1,'reloaded underway stream/table definitions\n')
    catch
        warning('skipping underway data setup')
    end
end


%%% version file %%%
function init_check_version_file(housekeeping_root)

m_common

% Make version file and lock file if version file doesn't already exist.
% Should only happen once per cruise or data installation
housekeeping_version = fullfile(housekeeping_root, 'version');
if ~exist(housekeeping_version,'dir')
    disp('making directory for tracking Mstar .nc data file versions')
    mkdir(housekeeping_version); mfixperms(housekeeping_version, 'dir');
end
version_file_name = ['mstar_versionfile_' MEXEC_G.SITE '.mat'];  % This setting should not normally be changed
MEXEC_G.VERSION_FILE = fullfile(housekeeping_version, version_file_name);
versfile = MEXEC_G.VERSION_FILE;
simplelockfile = [versfile(1:end-4) '_lock'];

if exist(MEXEC_G.VERSION_FILE,'file') ~= 2 || exist(simplelockfile,'file') ~= 2
    disp('Version file does not seem to exist; will create version file and version lock file')
    datanames = {};
    versions = [];
    save(MEXEC_G.VERSION_FILE,'datanames','versions'); mfixperms(MEXEC_G.VERSION_FILE);
    if isunix
        [us,~] = system(['touch ''' simplelockfile '''']); mfixperms(simplelockfile);
    else
        fprintf(2,'create empty file %s then enter to continue',simplelockfile)
        pause
        us = 0;
    end
    if us == 0 && exist(simplelockfile,'file') == 2 % seems to be a successful create of lock file
        m = 'Version lock file touched successfully';
        fprintf(MEXEC_A.Mfidterm,'%s\n',m)
    end
end
clear us

% might have to wait a bit to find it
nsecwait = 0;
while exist(simplelockfile,'file')~=2 && nsecwait<40
    fprintf(MEXEC_A.Mfider, '%s\n', 'waiting for version lock file');
    pause(2); nsecwait = nsecwait + 2;
end

% waited long enough; is it there now?
if exist(simplelockfile,'file')
    if nsecwait > 2
        fprintf(MEXEC_A.Mfider, '%s\n', ['lock file found OK after waiting ' num2str(nsecwait) ' s'], 'it must have been in use; continuing with m_setup');
    end
    % it is; don't need to do anything else

else % no it is not; suggest how to fix this
    m = {'There is a problem finding the version lock file in m_setup.m:'
        'The lock file is required by the setting of variable MEXEC_G.Muse_version_lockfile'
        ['m_setup.m has waited 40 seconds for ' simplelockfile]
        'to become available but it still does not exist.'
        'If you don''t wish to use the version lock file,'
        '  set MEXEC_G.Muse_version_lockfile to ''no'' in m_setup.'
        'If you intend to use the version lockfile, investigate why the'
        '  standard lock file name above does not exist'
        ' '
        'If all that has happened is that m_setup has been upgraded to use a version'
        '  lock file where it has not been used previously, and if you are sure that'
        '  the version lock file is not in use by another user or program, then create a file with'
        '  the standard name given above using the unix ''touch'' command, and'
        '  re-run m_setup.'
        'It would be a good idea to check in '
        ['  ' housekeeping_version]
        '  where you expect to find the version file'
        ['  ' versfile]
        '  but no lock files'
        ' '
        'To exit this error mode, type ''enter'', and m_setup will exit normally.'
        ' '
        'Sort out m_setup, and then run m_setup again before continuing with mexec processing'
        '**********'
        };
    fprintf(MEXEC_A.Mfider, '%s\n', m{:});
    pause

end
