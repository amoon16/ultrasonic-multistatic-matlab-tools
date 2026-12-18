%% Example: load and prepare the flat-target experimental measurements
% Before running:
%   1. Place DATA_flat_37_26012022.txt in the current folder, or
%      provide its full path below.
%   2. Add the src folder to the MATLAB path.
%
% The data file is not distributed with this repository. Confirm that you
% have permission to access and process your copy of the experimental data.

clear; clc; close all;

projectRoot = fileparts(fileparts(mfilename('fullpath')));
addpath(genpath(fullfile(projectRoot, 'src')));

dataFile = fullfile(projectRoot, 'data', 'DATA_flat_37_26012022.txt');

[W0, W, Tx, Rx, meta] = prepare_flat_measurements(dataFile);

fprintf('Loaded experimental measurements: %s\n', meta.filename);
fprintf('Selected data dimensions [Tx x time x Rx]: %d x %d x %d\n', ...
    size(W0,1), size(W0,2), size(W0,3));
fprintf('Active Tx: %d; selected Rx: %d\n', ...
    meta.numberOfAcquiredTransmitters, meta.numberOfSelectedReceivers);
fprintf('Sampling frequency: %.0f Hz\n', meta.sampleRateHz);

% Plot the planar geometry.
figure('Name','Planar multistatic array geometry');
plot(Rx(:,1), Rx(:,2), 'bo', 'MarkerFaceColor','b'); hold on;
plot(Tx(:,1), Tx(:,2), 'r^', 'MarkerFaceColor','r');
axis equal; grid on;
xlabel('x (m)'); ylabel('y (m)');
legend('Receivers','Transmitters','Location','best');
title('Planar transmitter-receiver geometry');

% Display one mean-removed transmitter/receiver measurement matrix.
% Rows: receiver index; columns: time samples.
txToDisplay = 1;
measurementImage = squeeze(W(txToDisplay,:,:)).';

timeMs = (0:size(W,2)-1) * meta.sampleIntervalSeconds * 1e3;
figure('Name','Mean-removed experimental measurements');
imagesc(timeMs, 1:size(W,3), measurementImage);
axis xy; colormap gray; colorbar;
xlabel('Time (ms)');
ylabel('Receiver index');
title(sprintf('Mean-removed measurements, acquired transmitter %d', txToDisplay));

% W0 contains the selected raw measurements.
% W contains the same measurements after per-trace temporal-mean removal.
