function samp_process(ptlist, varargin)
% function samp_process(ptlist, 'restartnsam', [0], 'restartusam', [0])
%
% wrapper script for loading and processing sample data, from both Niskins
% and underway 
%
% to load all available data from all available parameter types and add to
%   existing sam_*_all.nc file, either:  
% samp_process({'sbe35','sal','oxy','nut','co2','iso','cfc','chl'})
%   or
% samp_process('all')
%
% to restart sam_*_all.nc file before loading all available parameter
%   types:   
% samp_process('all', 'restartnsam', 1)
%
% to load just inorganic carbon (dic, talk, ph) data and add to existing
%   sam_*_all.nc file: 
% samp_process({'co2'})
%
% for each parameter type specified, calls msam_load then msam_merge
% with second (optional) input argument set to 1, first calls mfir_to_sam
%   and get_sensor_groups 

m_common

%parameters to try if paramlist is 'all'
params = {'sal','oxy','nut','co2','iso','cfc','chl'};
if isfield(MEXEC_G.casts,'tref') && strcmpi(MEXEC_G.casts.tref.source,'sbe35')
    params = [params 'sbe35'];
end
if ~iscell(ptlist)
    if strcmp(ptlist,'all')
        ptlist = params;
    else
        ptlist = {ptlist};
    end
end
a = setdiff(ptlist,params);
if ~isempty(a)
    warning('bottle sample params not recognised: ')
    fprintf(1,'%s ',a{:})
    fprintf(1,'\n')
    ptlist = intersect(params,ptlist);
end

opt1 = 'setup'; opt2 = 'pfiles'; run(MEXEC_G.opt_cruise)
opt1 = 'samp_proc'; opt2 = 'samp_infiles'; run(MEXEC_G.opt_cruise)

restartnsam = exist(pfiles.samp_ctd,'file'); 
restartusam = exist(pfiles.samp_uway,'file');
if nargin>1
    for no = 1:2:length(varargin)
        eval([varargin{no} ' = varargin{no+1};']);
    end
end
sam_init(restartnsam, restartusam)

%now start loading parameter data
for pno = 1:size(ptlist,1)
    msam_load(ptlist(pno,:))
    msam_merge(ptlist(pno,:))
end

opt1 = 'outputs'; opt2 = 'columndata'; run(MEXEC_G.opt_cruise)
if exist('outtypes','var')
    for ono = 1:length(outtypes)
        if exist('outparams','var') && isfield(outparams,outtypes{ono})
            mout_columns('sam',outtypes{ono},outparams.(outtypes{ono}))
        else
            mout_columns('sam',outtypes{ono})
        end
    end
end


