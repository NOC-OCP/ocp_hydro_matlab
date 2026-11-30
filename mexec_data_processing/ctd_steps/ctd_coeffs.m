function co = ctd_coeffs(ctdtype, varargin)
% default coefficients and editing for a type of ctd
% co = ctd_coeffs(ctdtype)
% 
% optional second input lists the available variables
% co = ctd_coeffs(ctdtype, h.fldnam)

switch ctdtype
    case 'sbe'

        %SBE default oxygen hysteresis coefficients
        co.hyst_oxy0.H1 = -0.033; %suggested range: [-0.02 -0.05], amplitude
        co.hyst_oxy0.H2 = 5000;
        co.hyst_oxy0.H3 = 1450; %suggested range: [1200 2000], time constant (s)

        %if pumps go off, default delays to recover, based on plumbing and sensor response
        co.pumpsNaN.temp1 = 12; %based on jc159, T takes 1/2 s to recover
        co.pumpsNaN.temp2 = 12;
        co.pumpsNaN.cond1 = 12;
        co.pumpsNaN.cond2 = 12;
        co.pumpsNaN.oxy1 = 8*24; %based on jc159, O takes 8 s to recover
        co.pumpsNaN.oxy2 = 8*24;

        co.dpoff_calc = 60; %try to calculate deck pressure from first 60 s of record, when it is assumed to be stable on deck

    otherwise
        co = 'no default correction coefficients/automatic edits defined';
end

%mask all other vars whenever P is bad
if nargin>1
    fn = setdiff(varargin{1},{'press','scan','time','pumps','altimeter','dday'});
    co.badpress = cell2struct(repmat({[NaN NaN]},length(fn),1),fn);
end
