%% Process the flat-target multistatic experiment
% Required private input:
%   data/DATA_flat_37_26012022.txt
%
% Set h to the vertical Tx/Rx separation used in your experiment.
% The value is deliberately not guessed here.

clear; clc; close all;
projectRoot = fileparts(fileparts(mfilename('fullpath')));
addpath(genpath(fullfile(projectRoot, 'src')));

dataFile = fullfile(projectRoot, 'data', 'DATA_flat_37_26012022.txt');
[W0, W, Tx, Rx, meta] = prepare_flat_measurements(dataFile); %#ok<ASGLU>

h = NaN; % TODO: replace with the actual experimental height in metres.
assert(isfinite(h) && h >= 0, ...
    'Set h to the actual experimental vertical offset, in metres.');

results = process_flat_experiment(W, Tx, Rx, ...
    meta.transmitterChannelMapZeroBased, h, true);

% Save the phase-compensation array and the parameters needed to interpret it.
outputFile = fullfile(projectRoot, 'results', 'phaseCompensation.mat');
phaseCompensation = results.phaseCompensation; %#ok<NASGU>
processingParameters = results.parameters; %#ok<NASGU>
save(outputFile, 'phaseCompensation', 'processingParameters', '-v7.3');
fprintf('Saved phase compensation to: %s\n', outputFile);
