%% ============================================================
%  MAIN_CTM_POPUP
%  ------------------------------------------------------------
%  Entry point of the project.
%
%  This script:
%    1) Requests user inputs via pop-up window
%    2) Builds parameter structure
%    3) Calls main CTM + ALINEA simulation
%% ============================================================

clear; clc;

%% Default values raghad
% defaultN = '10';
% defaultOnramps = '[3 5 7]';
% defaultOfframps = '[8]';
% defaultCellLength = '0.7';
% defaultAffCell = '6';
% defaultAffStart = '70';
% defaultAffEnd = '180';
% defaultAffSeverity = '0.55';

%%% Default values Miguel
defaultN = '15';
defaultOnramps = '[4 8 12]';
defaultOfframps = '[10]';
defaultCellLength = '0.5';
defaultAffCell = '0';
defaultAffStart = '0';
defaultAffEnd = '0';
defaultAffSeverity = '1';

% %%% Default values Camila
% defaultN = '20';
% defaultOnramps = '[5 10 15]';
% defaultOfframps = '[18]';
% defaultCellLength = '0.5';
% defaultAffCell = '11';
% defaultAffStart = '40';
% defaultAffEnd = '220';
% defaultAffSeverity = '0.25';


%% Input window
prompt = {
    'Number of cells N (1 to 20):',
    'ON-ramp cell positions [example: 5 10 12] (max 3):',
    'OFF-ramp cell position [example: 8] (leave empty if none):',
    'Cell length in km (must be positive):',
    'Traffic affected cell (0 = no affectation):',
    'Affectation start time step:',   
    'Affectation end time step:',
    'Affectation severity factor (0 = strong affectation, 1 = no affectation):'
};

answer = inputdlg(prompt,'CTM Inputs',[1 50],...
    {defaultN,defaultOnramps,defaultOfframps,defaultCellLength, ...
     defaultAffCell,defaultAffStart,defaultAffEnd,defaultAffSeverity});

if isempty(answer), return; end

%% Convert inputs
params.N = str2double(answer{1});
params.onramps = str2num(answer{2}); %#ok<ST2NM>
params.offramps = str2num(answer{3}); %#ok<ST2NM>
params.cellLength = str2double(answer{4});
params.affCell = str2double(answer{5});
params.affStart = str2double(answer{6});
params.affEnd = str2double(answer{7});
params.affSeverity = str2double(answer{8});

% ---------- VALIDATIONS ----------
if params.N < 1 || params.N > 20 || mod(params.N,1) ~= 0
    errordlg('Number of cells N must be an integer between 1 and 20.');
    return;
end

if params.cellLength <= 0
    errordlg('Cell length must be positive.');
    return;
end

if length(params.onramps) > 3
    errordlg('Maximum number of ON-ramps is 3.');
    return;
end

if any(params.onramps < 1) || any(params.onramps > params.N)
    errordlg('ON-ramp cells must be between 1 and N.');
    return;
end

if length(params.offramps) > 1
    errordlg('Only one OFF-ramp is allowed.');
    return;
end

if ~isempty(params.offramps)
    if params.offramps < 1 || params.offramps > params.N
        errordlg('OFF-ramp cell must be between 1 and N.');
        return;
    end
end

if params.affCell > params.N
    errordlg('Affected cell cannot be greater than N.');
    return;
end

%% Run simulation
results = run_ctm_alinea_project(params); %#ok<NASGU>