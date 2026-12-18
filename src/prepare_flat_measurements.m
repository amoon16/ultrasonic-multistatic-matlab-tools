function [W0, W, Tx, Rx, meta] = prepare_flat_measurements(filename)
%PREPARE_FLAT_MEASUREMENTS Load and prepare the flat-target experiment.
%
%   [W0,W,Tx,Rx,meta] = prepare_flat_measurements(filename)
%
% Reads the integer stream exported in DATA_flat_37_26012022.txt (or another
% file with the same layout), reconstructs the original acquisition cube,
% selects the recorded transmitter/receiver channels, creates the planar
% array coordinates, and removes each trace's temporal mean.
%
% Inputs
%   filename  Path to a text file containing 32*128*128 integer samples.
%             If omitted, 'DATA_flat_37_26012022.txt' is used.
%
% Outputs
%   W0    32-by-128-by-60 selected raw data cube (Tx, time, Rx).
%   W     32-by-128-by-60 data cube after temporal-mean subtraction.
%   Tx    37-by-2 transmitter coordinates in metres, in original geometry order.
%   Rx    60-by-2 receiver coordinates in metres, in original geometry order.
%   meta  Struct containing sampling, channel-map, and geometry metadata.
%
% Data ordering
%   The original acquisition script reads samples with nested loops ordered
%   transmitter, receiver, then time. This function reproduces that ordering
%   using reshape/permute:
%       raw = reshape(data,[Nt,Nr,Ns]);
%       U   = permute(raw,[3,1,2]);
%
% Important
%   This function reproduces the supplied data-preparation script. Confirm
%   that the text-file export uses the same transmitter/receiver/time order.
%   The experimental file itself is not included in this repository.

    if nargin < 1 || isempty(filename)
        filename = 'DATA_flat_37_26012022.txt';
    end
    if ~(ischar(filename) || (isstring(filename) && isscalar(filename)))
        error('prepare_flat_measurements:InvalidFilename', ...
              'filename must be a character vector or string scalar.');
    end
    filename = char(filename);

    Nt = 128;
    Nr = 128;
    Ns = 32;

    % Zero-based physical channel maps from the original experiment.
    Rx_indx = [101,31,127,15,111,37,69,95,63,79,47,117,5,119,7,39, ...
        103,109,53,85,55,87,71,93,125,45,21,100,6,23,29,61,13,77, ...
        36,68,102,70,76,12,60,28,4,52,38,108,44,124,92,116,84,110, ...
        78,62,30,20,46,14,126,94];

    Tx_indx = [10,22,30,26,28,24,4,12,0,6,20,-1,-1,8,1,14,16,2, ...
        -1,18,5,13,7,23,-1,-1,21,9,19,15,31,17,29,11,27,3,25];

    if ~isfile(filename)
        error('prepare_flat_measurements:FileNotFound', ...
              'Cannot find data file: %s', filename);
    end

    fid = fopen(filename, 'r');
    if fid < 0
        error('prepare_flat_measurements:FileOpenFailed', ...
              'Could not open data file: %s', filename);
    end
    cleanupObj = onCleanup(@() fclose(fid)); %#ok<NASGU>
    data = fscanf(fid, '%d');

    expectedCount = Ns * Nr * Nt;
    if numel(data) ~= expectedCount
        error('prepare_flat_measurements:UnexpectedSampleCount', ...
            ['Expected %d integer samples (%d transmitters x %d receivers x ' ...
             '%d time samples), but read %d from %s.'], ...
             expectedCount, Ns, Nr, Nt, numel(data), filename);
    end

    % Reconstruct U(s,t,r) using the exact loop ordering of the original code.
    raw = reshape(data, [Nt, Nr, Ns]);
    U = permute(raw, [3, 1, 2]);

    % Generate the 60 receiver coordinates (central point excluded).
    dRx = 0.08;
    xRx = 0:8;
    yRx = 0:8;
    Rx = zeros(60,2);
    k = 1;
    for i = 1:9
        for j = 1:9
            if (xRx(j)+yRx(i) >= 4) && ...
               (8-xRx(j)+8-yRx(i) >= 4) && ...
               ~((yRx(i) == 4) && (xRx(j) == 4))
                Rx(k,1) = -(xRx(j)+yRx(i)*0.5-6)*dRx;
                Rx(k,2) = -(yRx(i)-4)*dRx*sqrt(3)/2;
                k = k + 1;
            end
        end
    end

    % Generate all 37 transmitter coordinates.
    dTx = 0.012;
    xTx = 0:6;
    yTx = 0:6;
    Tx = zeros(37,2);
    k = 1;
    for i = 1:7
        for j = 1:7
            if (xTx(j)+yTx(i) >= 3) && ...
               (6-xTx(j)+6-yTx(i) >= 3)
                Tx(k,2) = -(xTx(j)+yTx(i)*0.5-4.5)*dTx;
                Tx(k,1) = (yTx(i)-3)*dTx*sqrt(3)/2;
                k = k + 1;
            end
        end
    end

    if k ~= 38
        error('prepare_flat_measurements:GeometryCountMismatch', ...
              'Expected 37 transmitter positions; generated %d.', k-1);
    end
    if size(Rx,1) ~= numel(Rx_indx)
        error('prepare_flat_measurements:ReceiverCountMismatch', ...
              'Receiver geometry and receiver channel map have different lengths.');
    end

    % Select the 32 acquired transmitter records and 60 receiver channels.
    activeTxMap = Tx_indx(Tx_indx >= 0) + 1; % convert zero-based to MATLAB indices
    if numel(activeTxMap) ~= Ns
        error('prepare_flat_measurements:TransmitterMapMismatch', ...
              'Expected %d active transmitter indices; found %d.', Ns, numel(activeTxMap));
    end
    W0 = U(activeTxMap, :, Rx_indx + 1);

    % Remove temporal mean independently from each Tx/Rx trace.
    W = W0 - mean(W0, 2);

    meta = struct();
    meta.filename = filename;
    meta.numberOfAcquiredTransmitters = Ns;
    meta.numberOfPhysicalTransmitterPositions = size(Tx,1);
    meta.numberOfSelectedReceivers = size(Rx,1);
    meta.samplesPerTrace = Nt;
    meta.sampleRateHz = 18088; % original script uses dt = 1/18088
    meta.sampleIntervalSeconds = 1/18088;
    meta.receiverChannelMapZeroBased = Rx_indx;
    meta.transmitterChannelMapZeroBased = Tx_indx;
    meta.activeTransmitterMapOneBased = activeTxMap;
    meta.receiverMapOneBased = Rx_indx + 1;
    meta.transmitterSpacingMeters = dTx;
    meta.receiverSpacingParameterMeters = dRx;
    meta.dataDimensions = size(W0);
    meta.meanRemoval = 'Temporal mean removed independently for each Tx/Rx trace.';
end
