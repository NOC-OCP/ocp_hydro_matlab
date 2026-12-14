function pp = default_edplot_settings(dtype)
% sets default parameters to be passed to plotting functions used for
% manual editing and data comparisons, for different types and stages of
% data 
% 'ctd_raw': fields ccpars (for mctd_raw_show_check_edit), edpars, and yl
%   (passed to gui_editpoints by mctd_raw_show_check_edit)
% 'uway_raw': 
% 'uway_ocean_av', 'uway_atmos_av': fields edpars and yl (passed to
%   gui_editpoints by mday_02_merge_av) 

switch dtype

    case 'ctd_raw'
        %two groupings to show
        pp.ccpars = {{'temp','cond','press','oxy'}
            {'fluor','turbidity','transmittance','par'}};
        pp.edpars.g1 = {{'press'}, {'temp1','temp2'}, {'cond1','cond2'},{'oxy1','oxy2'}};
        %pp.edpars.g2 = {{'press'},{'fluor'},{'turbidity'},{'transmittance'},{'par'}};
        pp.yl.temp = [-2 40]; 
        pp.yl.cond = [0 6]; 
        pp.yl.oxy = [50 500];
        pp.yl.press = [-1 8000];
        pp.yl.fluor = [0 10]; 
        pp.yl.par = [0 50];
        pp.yl.turbidity = [0 1]; 
        pp.yl.transmittance = [60 101]; 
        pp.yl.par = [0 200];
        pp.yl.temp1 = pp.yl.temp; pp.yl.temp2 = pp.yl.temp;
        pp.yl.cond1 = pp.yl.cond; pp.yl.cond2 = pp.yl.cond;
        pp.yl.oxy1 = pp.yl.oxy; pp.yl.oxy2 = pp.yl.oxy;

    case 'uway_raw'

    case 'uway_ocean_av'

        pp.yl.trans = [-95 0.1]; %***
        pp.yl.cond = [20 40]; pp.yl.psal = [33 38]; pp.yl.salinity = pp.yl.psal;
        pp.yl.fluor = [0 12]; pp.yl.fluo = pp.yl.fluor;
        pp.yl.turbidity = [0 1];
        pp.yl.transmittance = [60 101];
        pp.yl.temph = [-2 30]; pp.yl.temp_remote = pp.yl.temph;
        pp.yl.temp_in = pp.yl.temph; pp.yl.temp_tsg = pp.yl.temph;
        pp.edvars.g1 = {{'temp_in','temp_remote','temph','temp_tsg'}, {'cond','conductivity'}, {'psal'}};
        pp.edvars.g2 = {{'temph'},{'fluor'},{'turbidity'},{'trans','transmittance'}};

    case 'uway_atmos_av'
        pp.yl.airpressure = [500 1500];
        pp.yl.airtemp = [0 30];
        pp.yl.humidity = [0 100];
        pp.yl.parport = [0 1e7];
        pp.yl.parstarboard = pp.yl.parport;
        pp.yl.tirport = pp.yl.parport;
        pp.yl.tirstarboard = pp.yl.parport;
        pp.yl.truwind_e = [-50 50]; pp.yl.truwind_n = pp.yl.truwind_e;
        pp.yl.truwind_spd = [0 round(pp.yl.truwind_e(2)*sqrt(2))];
        pp.yl.truwind_dir = [0 360];
        pp.edpars.g1 = {{'airpressure'},{'airtemp'},{'humidity'},{'truwind_spd','truwind_e','truwind_n'},{'parport','parstarboard','tirport','tirstarboard'}};
        
end