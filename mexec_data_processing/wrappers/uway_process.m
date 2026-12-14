function uway_process(dates, useGUI, streams, steps)
% uway_process(dates, useGUI, streams, steps)
%
% wrapper to load and process underway data
%
% uway_process(dates, useGUI, 'load', 'edit', 'average', 'merge')
%   runs through loading, automatic editing of raw data, and averaging,
%   merging, and editing of combined data
%
%    dates can be either an Nx1 vector of decimal days
%   (dates since the start of the year in MEXEC_G.data_time_origin_string)
%   or a Nx6 vector of [yyyy mm dd HH MM SS]

m_common

if size(dates,2)==6 && dates(1,1)>1900
    ddays = datenum(dates)'-datenum([str2double(MEXEC_G.data_time_origin_string(1:4)) 1 1 0 0 0]);
elseif size(dates,2)==1
    ddays = dates';
elseif size(dates,1)==1
    ddays = dates;
elseif isempty(dates)
    ddays = datenum(now)-datenum([str2double(MEXEC_G.data_time_origin_string(1:4)) 1 1 0 0 0]);
else
    error('dates must be either Nx1 or 1xN vector of decimal days or Nx6 vector of [yyyy mm dd HH MM SS]')
end

%%%%% get list of underway streams to process %%%%%
mtable = mudefine;
opt1 = 'uway_proc'; opt2 = 'proc_streams';
if exist('uway_proc_list','var') %only from this list
    [~,iik,~] = intersect(mtable.mstardir,uway_proc_list,'stable');
    mtable = mtable(iik,:);
elseif exist('uway_excludes','var')
    [~,iie,~] = intersect(mtable.mstardir, uway_excludes);
    mtable(iie,:) = [];
end
if nargin>1 && ~isempty(varargin{1}) && ~ischar(varargin{1})
    %only run reload_uway steps for one type, and don't run 
    mtable = mtable(ismember(mtable.mstarpre,varargin{1}),:);
    varargin(1) = [];
end
keyboard
if ischar(streams) && strcmp(streams,'all')
else
    iik = intersect(streams,mtable.names); %***
end

%%%%% get list of steps to do %%%%%
allsteps = {'load', 'edit_raw', 'average', 'edit_av', 'reformat'};
dostep = array2table(ismember(allsteps,steps),'VariableNames',allsteps);

%%%%% loop through processing steps for list of ddays %%%%%

if dostep.load
    % load one day at a time and append to one file per stream
    ns = length(mtable.mstardir);
    ls = nan+zeros(ns,length(ddays));
    for sno = 1:ns
            p = mtable.tablenames{sno};
        if strcmp(MEXEC_G.Mshipdatasystem,'scs_ascii')
            ls(sno,1) = mday_00_load(p, [], mtable);
        else
            for day = ddays
                ls(sno,day-ddays(1)+1) = mday_00_load(p, day, mtable);
                 disp(['loaded day ' num2str(day)]); pause(0.1)
            end
        end
    end
    ls(isnan(ls)) = 1;
    ms = logical(sum(ls,2)');
    if sum(ms)>0
        disp('some missing from: ')
        disp(mtable.tablenames(ms))
    end
end

% for each stream, starting with nav streams, apply additional processing
% and cleaning to data 
if dostep.edit_raw 
    mudirs = cellfun(@(x,y) [x '/' y],mtable.mstardir,mtable.mstarpre,'UniformOutput',false);
    [mudirs,ii] = unique(mudirs);
    mufiles = mtable.mstarpre(ii);
    iin = find(contains(mudirs,'nav/'));
    iio = setdiff([1:length(mudirs)]',iin);
    mufiles = mufiles([iin;iio]);
    if exist('never_edit','var')
        mufiles = setdiff(mufiles,never_edit);
    end
    for sno = 1:length(mufiles)
        de = mday_01_edit(mufiles{sno}, ddays, mtable);
        if de
            fprintf(1,'edited %s\n', mufiles{sno})
        end
    end
end

% return %first examine all the edited data before merging/deciding what to do?***
%combine streams, do hand edits (for some streams), and average to produce
%output/best files
if dostep.average
    ctypes = {'nav','bathy','atmos','ocean'}; %important that nav file exists before others are processed
for cno = 1:length(ctypes)
    % try
        mday_02_merge_av(ctypes{cno}, ddays, mtable, reload_av);
        fprintf(1,'merged %s files\n',ctypes{cno})
    % catch me
    %     fprintf(1,'could not merge %s files\n',ctypes{cno})
    %     warning(me.message)
    % end
end
end

if ismember(ctypes,'ocean')
    disp('you could now run mtsg_bottle_ctd_compare')
end

% % make plots
