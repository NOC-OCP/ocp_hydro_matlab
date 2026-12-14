function [time1_new, varargout] = m_commontime(varargin)
% function time1_new = m_commontime(time1,uo1,uo2);
% function time1_new = m_commontime(d,timevar,uo1,uo2);
% function [time1_new, units_new] = m_commontime(d,timevar,uo1,uo2);
%
% transform one time variable, time1 or d.(timevar), from the units-origin
%   base given by uo1 to that given by uo2 
%
% if timevar is not specified it defaults to 'time'
%
% uo1 and uo2 are input in order and can have information in one (the same)
%   or two (different) forms from this list:  
% a) string of cf-format units (e.g. 'seconds since 2023-01-31 10:00:05')
% b) the string 'datenum' (equivalent to 'days since 0000-00-00
%    00:00:00')
% c) a 3- to 6-element numeric vector [yyyy mm dd HH MM SS] giving the time
%    origin; units assumed to be in seconds
% d) structure containing either:
%    matching cell arrays fldnam and fldunt (or names and units), where
%      fldunt (or units) corresponding to timevar in fldnam (or names) is a
%      cf-compliant time units string; 
%    OR
%    6-element numeric vector data_time_origin [yyyy MM dd hh mm ss] as
%      well as matching cell arrays fldnam and fldunt (or names and units),
%      where fldunt (or units) corresponding to timevar in fldnam (or
%      names) is 'seconds', 'days', 'hours', or 'minutes'
%
% e.g.
%
% [d1,h1] = mload(file1,'/'); [d2,h2] = mload(file2,'/');
% time1_new = m_commontime(d1.time,h1.data_time_origin,h2.data_time_origin);
% % time1_new can now be compared with d2.time (assuming h1 and h2
% % data_time_origin were not empty)
%
% [d1,h1] = mload('sam_dy146_all','/');
% d1.utime = m_commontime(d1,'utime',h1,'days since 2022-01-01');
% % d1.utime is now decimal days in 2022
% d1.utime = m_commontime(d1,'utime','days since 2022-1-1',[2022 1 12]);
% % d1.utime has now had 11*86400 subtracted from it (is now in seconds
%   since 2022-01-12 00:00:00)
%
% optional second output units_new is the cf-format time units string
%   corresponding uo2 (it may be the same as uo2)


%figure out inputs
if nargin==4
    timevar = varargin{2};
    in1 = varargin{3};
    in2 = varargin{4};
elseif nargin==3
    timevar = 'time';
    in1 = varargin{2};
    in2 = varargin{3};
else
    error('must have 3 or 4 input arguments')
end
if isstruct(varargin{1}) || istable(varargin{1})
    d = varargin{1};
elseif isnumeric(varargin{1})
    d.(timevar) = varargin{1};
else
    error('first input must be structure, table, or vector')
end

%parse units and origins from inputs
[unt{1}, dto(1,:)] = parse_time_units(in1,timevar);
[unt{2}, dto(2,:)] = parse_time_units(in2,timevar);

%convert units to factor (divide by this to get days)
fac = nan(2,1);
for no = 1:2
    if strncmp(unt{no},'sec',3) || strcmp(unt{no},'s')
        fac(no) = 3600*24;
        ureg = 'seconds';
    elseif strncmp(unt{no},'min',3)
        fac(no) = 60*24;
        ureg = 'minutes';
    elseif strncmp(unt{no},'hour',4) || strcmp(unt{no},'h') || strcmp(unt{no},'hr')
        fac(no) = 24;
        ureg = 'hours';
    elseif strncmp(unt{no},'day',3) || strcmp(unt{no},'d')
        fac(no) = 1;
        ureg = 'days';
    end
end


if strcmp(unt{1},unt{2}) && ~sum(dto(1,:)~=dto(2,:))
    fprintf(1,'same time units and origin, no change needed to data')
    time1_new = d.(timevar);
else
    %apply factor and shift origin
    time1_new = (d.(timevar)/fac(1) + datenum(dto(1,:)) - datenum(dto(2,:)))*fac(2);
end

if nargout>1
    varargout{1} = ['ureg since ' sprintf('%04d-%02d-%02d %02d:%02d:%02d',dto(2,:))];
end


function [uni, ori] = parse_time_units(in, timevar)
%extract units and time origin from a string, structure, or numeric vector in

if iscell(in)
    if isscalar(in)
        in = in{1};
    else
        error('non-scalar cell array input not accepted')
    end
end

if ischar(in)
    if strcmp(in,'datenum')
        uni = 'days';
        ori = [0 0 0 0 0 0];
    elseif contains(in,' since ')
        a = strsplit(in,' since ');
        uni = a{1}; 
        ori = str2num(replace(a{2},{'-',':'},' '));
        if isempty(ori) || sum(isnan(ori))
            error('input %s not a cf time unit',in)
        end
    else
        error('input %s is not a cf time unit',in)
    end

elseif isstruct(in)

    if isfield(in,'fldnam')
        m = strcmp(timevar,in.fldnam);
        u = 'fldunt';

    elseif isfield(in,'names')
        m = strcmp(timevar,in.names);
        u = 'units';

    else
        m = 0;
    end

    if sum(m)==0
        error('%s not found in input fldnam or names',timevar) %in this case don't trust data_time_origin matches either
    elseif sum(m)==1
        tu = in.(u){m};
        if contains(tu,' since ')
            a = split(tu, ' since ');
            uni = a{1};
            ori = str2num(replace(a{2},{'-',':'},' '));
            if isempty(ori) || sum(isnan(ori))
                error('%s found in input matching %s is not a cf time unit',tu,timevar)
            end
        elseif isfield(in, 'data_time_origin')
            uni = tu;
            ori = in.data_time_origin;
        elseif isfield(in, 'data_time_origin_string')
            uni = tu;
            ori = str2num(replace(in.data_time_origin_string,{'-',':'},' '));
        else
            error('either %s found in input matching %s must be a cf time unit, or input must also contain data_time_origin',tu,timevar)
        end
    else
        error('%s found more than once in input fldnam or names field',timevar)
    end

elseif isnumeric(in) && length(in)>=3 
    warning('assuming seconds')
    ori = in;
    uni = 'seconds';
end

if length(ori)<6
    ori = [ori zeros(1,6-length(ori))];
elseif length(ori)>6
    error('more than 6 elements found for time origin vector')
end
