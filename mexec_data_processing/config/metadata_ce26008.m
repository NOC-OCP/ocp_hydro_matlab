function metadata_ce26008
% define, and add to MEXEC_G, one or more structures containing overall
% metadata to describe the types of data processed on/from this cruise that
% may interact with ocp_hydro_matlab mexec processing. some of the
% information is used by processing or option-setting functions, other
% information is simply added to the data files as metadata
% 
% MEXEC_G.cruise is required, and its fields must include at least start
% (yyyymmdd string e.g. MEXEC_G.cruise.start = '20260723'); should also
% include end, cs, region, acknowl, and may if relevant include co-CS,
% oops_id, and tags 
%
% MEXEC_G.casts, MEXEC_G.uway, MEXEC_G.bottles, MEXEC_G.moored should also
% exist, set to [] if the observation type is not being
% collected/processed; otherwise, each contains the field submitter
% (who is submitting the data) and one or more fields for data types, each
% of which has fields 
%   who (processed/QC'd the data), 
%   source (instrument or data acquisition system, to tell the code types
%     of input files to expect or configure for, e.g. MEXEC_G.casts.ctd = 'SBE'; MEXEC_G.uway.tsg = 'nmea_scs'; MEXEC_G.uway.sadcp = 'RDI OS75 via UHDAS';), 
%   status ('not yet analysed','preliminary','final'), 
% and optionally 
%   processing (software used for processing outside of mexec,
%     e.g. MEXEC_G.casts.ladcp.processing = 'LDEO_IX'), and 
%   comment (e.g. MEXEC_G.bottles.sal.comment = 'SSW batch P168')

m_common

MEXEC_G.cruise.start = '20260723'; %yyyymmdd
MEXEC_G.cruise.end = '20260811'; %yyyymmdd
MEXEC_G.cruise.cs = 'Y. Firing (NOC)';
MEXEC_G.cruise.co_cs = 'M. Clark (NOC)';
MEXEC_G.cruise.oops_id = '';
MEXEC_G.cruise.tags = 'GO-SHIP AR7E; AR07E; AR7E-2026';
MEXEC_G.cruise.region = 'subpolar North Atlantic';
MEXEC_G.cruise.acknowl = 'Supported by ';

MEXEC_G.casts.submitter = 'OOPNOCYLF'; %group institution person
MEXEC_G.casts.ctd.who = 'Y. Firing (NOC) and M. Clark (NOC)';
MEXEC_G.casts.ctd.source = 'SBE911+ + SBE43';
MEXEC_G.casts.ctd.status = 'final';
MEXEC_G.casts.ctd.comment = '';
MEXEC_G.casts.tref.source = 'SBE35';
MEXEC_G.casts.tref.status = 'final';
MEXEC_G.casts.bdep.who = 'Y. Firing (NOC)';
MEXEC_G.casts.bdep.status = 'final';
MEXEC_G.casts.bdep.comment = 'depth from CTDPRS + CTD altimeter range to bottom';
MEXEC_G.casts.ladcp.who = 'Y. Firing (NOC) and E. Daly (MI)';
MEXEC_G.casts.ladcp.source = '2 RDI WH300';
MEXEC_G.casts.ladcp.processing = 'LDEO_IX';
MEXEC_G.casts.ladcp.status = 'final';
MEXEC_G.casts.ladcp.comment = '';
MEXEC_G.casts.suna.who = 'E. Daly (MI)';
MEXEC_G.casts.suna.source = 'Deep-SUNA'; %***
MEXEC_G.casts.suna.status = 'preliminary';

MEXEC_G.uway.submitter = 'OOPNOCYLF';
MEXEC_G.uway.gas.who = 'H. Theetaert (VLIZ)';
MEXEC_G.uway.gas.status = 'preliminary';
MEXEC_G.uway.tsg.who = 'Y. Firing (NOC)';
MEXEC_G.uway.tsg.source = 'SBE *** nmea_scs';
MEXEC_G.uway.tsg.status = 'final';
MEXEC_G.uway.met.who = 'Y. Firing (NOC)';
MEXEC_G.uway.met.source = '*** nmea_scs';
MEXEC_G.uway.met.status = 'final';
MEXEC_G.uway.nav.who = 'Y. Firing (NOC)';
MEXEC_G.uway.met.source = '*** nmea_scs';
MEXEC_G.uway.nav.status = 'final';
MEXEC_G.uway.bathy.who = 'Y. Firing (NOC)';
MEXEC_G.uway.bathy.source = 'EK80, *** exported as xyz';
MEXEC_G.uway.bathy.status = 'preliminary';
MEXEC_G.uway.sadcp.who = 'J. Hummon (University of Hawaii)';
MEXEC_G.uway.sadcp.source = 'RDI OS75 via UHDAS';
MEXEC_G.uway.sadcp.processing = 'CODAS';
MEXEC_G.uway.sadcp.status = 'final';

MEXEC_G.bottles.submitter = 'OCPNOCYLF'; %group institution person
MEXEC_G.bottles.sal.who = ' Y. Firing (NOC)';
MEXEC_G.bottles.sal.source = 'Portasal';
MEXEC_G.bottles.sal.status = 'final';
MEXEC_G.bottles.sal.comment = 'SSW batch P168';
MEXEC_G.bottles.sal.variables = {'botpsal'};
MEXEC_G.bottles.oxy.who = 'R. Chu (University of Southampton)';
MEXEC_G.bottles.oxy.source = 'Winkler titration on Metrohm Ti-Touch';
MEXEC_G.bottles.oxy.status = 'final';
MEXEC_G.bottles.oxy.variables = {'botoxy'};
MEXEC_G.bottles.nuts.who = 'L. Marx (Rost Marine Research Institute) and E. Mawji (NOC)';
MEXEC_G.bottles.nuts.source = 'Seal Quaatro AutoAnalyser';
MEXEC_G.bottles.nuts.status = 'preliminary';
MEXEC_G.bottles.nuts.variables = {'silc','phos','totnit'};
MEXEC_G.bottles.co2.who = 'P. Brown (NOC)';
MEXEC_G.bottles.co2.source = 'VINDTA and Licor pH spectrophotometer';
MEXEC_G.bottles.co2.status = 'preliminary';
MEXEC_G.bottles.co2.variables = {'dic','talk','ph'};
MEXEC_G.bottles.co2.samples = {'dic_ta','ph'}; %for counting samples collected not yet analysed
MEXEC_G.bottles.tt.who = 'E. Jeansson (NORCE)';
MEXEC_G.bottles.tt.source = 'gas chromatograph with electron capture detector';
MEXEC_G.bottles.tt.status = 'preliminary';
MEXEC_G.bottles.tt.variables = {'sf6','cfc13'};
MEXEC_G.bottles.doc.who = 'E. Garcia-Martin (NOC)';
MEXEC_G.bottles.doc.status = 'not yet analysed';
MEXEC_G.bottles.pig.who = 'E. Garcia-Martin (NOC) and A. Ferreira (MARE)';
MEXEC_G.bottles.pig.status = 'not yet analysed';
MEXEC_G.bottles.pig.variables = {'chla','hplc'};
MEXEC_G.bottles.d18o.who = 'H. Theetaert (VLIZ)' ;
MEXEC_G.bottles.d18o.status = 'not yet analysed';
MEXEC_G.bottles.gas.who = 'H. Theetaert (VLIZ)';
MEXEC_G.bottles.gas.status = 'not yet analysed';
MEXEC_G.bottles.gas.variables = {'n2o','ch4'};
MEXEC_G.bottles.gas.samples = {'n2o_ch4'}; %for counting samples collected not yet analysed
MEXEC_G.bottles.dic14.who = 'N. Casacuberta Arola ()';
MEXEC_G.bottles.dic14.status = 'not yet analysed';
MEXEC_G.bottles.rn.who = 'N. Casacuberta Arola ()';
MEXEC_G.bottles.rn.status = 'not yet analysed';
MEXEC_G.bottles.rn.variables = {};
MEXEC_G.bottles.bioo.who = 'S. Clayton (NOC) and A. Ferreira (MARE)';
MEXEC_G.bottles.bioo.status = 'not yet analysed';
MEXEC_G.bottles.bioo.samples = {'ifcb_planktoscope','lugols'};
MEXEC_G.bottles.omic.who = 'S. Clayton (NOC) and A. Tsiola (HCMR)';
MEXEC_G.bottles.omic.status = 'not yet analysed';
MEXEC_G.bottles.omic.samples = {'edna','viral'};

MEXEC_G.moored = []; %no moored data
