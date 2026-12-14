function mutv = mudefine(varargin)
% function mutv = mudefine
% function mutv = mudefine('redo')
%
% define or load a table mapping underway data streams to mexec names and files
% used by functions called by uway_process.m
%
%   mutv = mudefine
%       loads existing (previously defined) table stored in ***
%
%   mutv = mudefine('redo')
%       queries (depending on underway data system type) data files/header
%       files/database/json files/metadatabase to redefine the table, and
%       save in ***
%
% currently contains code for rvdas,
% will have scs_nmea
% scs_nc
% techsas
% scs

m_common
%definitions will be saved to readable (and git-friendly) .csv
tabledefcsv = fullfile(fileparts(mfilename('fullpath')),['utabledef_' MEXEC_G.mcruise '.csv']);
%but it doesn't load back in the same way, so they are also saved as .mat
tabledefmat = fullfile(MEXEC_G.data_root,MEXEC_G.datatypes.uway,['utabledef_' MEXEC_G.mcruise '.mat']);

if nargin>0 && strcmp(varargin{1},'redo')

    quiet = 1; if nargin>1; quiet = varargin{2}; end

    switch MEXEC_G.Mshipdatasystem

        case 'rvdas'
            mutv = mrdefine(quiet);

            %for writing
            opt1 = 'uway_proc'; opt2 = 'rvdas_database'; run(MEXEC_G.opt_cruise)
            header = {sprintf('RVDAS info from database %s and .json files in %s',RVDAS.database,RVDAS.jsondir);...
                sprintf('loaded by mrdefine.m on %s',datestr(now));...
                sprintf('saved in %s and %s', tabledefmat, tabledefcsv);...
                sprintf('csv copy only for information (.mat used by mrdefine)');...
                };


        case 'scs_ascii'
            %used to set MEXEC_G.MDIRLIST
            nmeas = nmea_sentences;
            mutv = {'seapath','nav','pos','GGA','Seapath-GGA*.Raw',{'utctime','lat','lon','ggaqual','altitude'};...
                'simrad','nav','pos','GGA','Simrad-GGA*.Raw',{'utctime','lat','lon','ggaqual','altitude'};...
                'simrad','nav','shipmotion','VTG','Simrad-VTG*.Raw',{'tmg','speedkg','sog'};...
                %'mru','nav','att','PSXN','MRU*.Raw',{'roll','pitch','heading','heave'};...%all 0s
                'gyro','nav','head','HDT','Gyro-HDT*.Raw',{'head_true'};...
                'gyro','nav','shipmotion','ROT','Gyro-ROT*.Raw',{'rate_of_turn'};...
                'es18','bathy','fbm','','*ES18*.XYZ',{'lat','lon','depth'};...
                'es38','bathy','fbm','','*ES38*.XYZ',{'lat','lon','depth'};...
                'em2040','bathy','mbm','','*RV_Celtic_Explorer.csv',{'lat','lon','depth'};...
                'em340','bathy','mbm','','???_20260???_?????.csv',{'lat','lon','depth'};...
                'fluor','surfmet','tsg','','Fluorometer*.Raw',{'fluor'};...
                'sbe21','surfmet','tsg','','SBE21*.Raw',{'psal','temp_tsg','cond','temp_in'};...
                'smartguard','surfmet','tsg','PAAI','SooGuard*.Raw',setdiff(nmeas.PAAI(1,:),{'msg','checksum'});...
                'windtrue','surfmet','wind','WIMWD','Gill-WindDir*.Raw',{'winddir','windspd'};...
                'met','met','surfmet','CR6','CR6*.Raw',setdiff(nmeas.CR6(1,:),{'msg','timestamp'});...
                };
            mutv = cell2table(mutv,'VariableNames',{'mstarpre','mstardir','paramtype','nmeas_msg','scsfilepat','mstarvars'});
            mutv.tablenames = mutv.mstarpre;
            header = {' '};

        case 'techsas'

            

    end

    %write to .csv file
    fid = fopen(tabledefcsv,'w');
    fprintf(fid, '%s\n', header{:}); fprintf(fid, '\n');
    fprintf(fid, '%s', mutv.Properties.VariableNames{1});
    fprintf(fid, ', %s', mutv.Properties.VariableNames{2:end});
    fprintf(fid, '\n');
    fclose(fid);
    writetable(mutv, tabledefcsv, 'Delimiter', ',', 'WriteMode', 'append');
    %save to .mat file
    save(tabledefmat, 'mutv', 'header')

else

    df = dir(tabledefmat);
    if isempty(df)
        fprintf(2,'no %s found; try running with input argument ''redo''\n',tabledefmat)
    else
        fprintf(1,'loading %s last saved on %s\n',tabledefmat,df.date)
        load(tabledefmat,'mutv')
    end

end

%***write something to parse .csv file correctly later? .mat is kept with
%the backup of the raw data though
