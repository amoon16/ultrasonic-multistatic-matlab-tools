function results = process_flat_experiment(W, Tx, Rx, Tx_indx, h, makePlots)
%PROCESS_FLAT_EXPERIMENT Simulate and process flat-target multistatic data.
%
% Compatible with outputs from:
%   [W0, W, Tx, Rx, meta] = prepare_flat_measurements(dataFile);
%
% Inputs
%   W         32-by-128-by-60 mean-removed data [active Tx, time, receiver].
%   Tx        37-by-2 transmitter coordinates in metres.
%   Rx        60-by-2 receiver coordinates in metres.
%   Tx_indx   Original 37-element zero-based map; entries >= 0 are active.
%             Use meta.transmitterChannelMapZeroBased from the data loader.
%   h         Vertical offset parameter in metres; original code sets Tx z=2*h.
%   makePlots Optional true/false (default true).
%
% Output
%   results   Struct containing simulated data, spectra, compensation arrays,
%             matched-filter outputs, geometry, and processing parameters.
%
% Fidelity notes
%   The equations and processing order from the supplied script are retained.
%   The original frequency mask FM is calculated but not applied.
%   f0=40500 Hz is retained as metadata; it is not used in the supplied code.
%   The simulated signal uses TDM_forward with c=340 m/s and Tobs=0.0071 s.
%
% Example
%   [raw,W,Tx,Rx,meta] = prepare_flat_measurements(dataFile);
%   R = process_flat_experiment(W,Tx,Rx, ...
%       meta.transmitterChannelMapZeroBased,0.25,true);

    if nargin < 6 || isempty(makePlots), makePlots = true; end

    validateattributes(W, {'numeric'}, {'finite','nonempty','3d'}, mfilename, 'W');
    validateattributes(Tx, {'numeric'}, {'real','finite','2d','nonempty'}, mfilename, 'Tx');
    validateattributes(Rx, {'numeric'}, {'real','finite','2d','nonempty'}, mfilename, 'Rx');
    validateattributes(Tx_indx, {'numeric'}, {'real','finite','vector'}, mfilename, 'Tx_indx');
    validateattributes(h, {'numeric'}, {'real','finite','scalar','nonnegative'}, mfilename, 'h');
    if size(Tx,2) ~= 2 || size(Rx,2) ~= 2
        error('process_flat_experiment:CoordinateSize', 'Tx and Rx must each have two columns.');
    end
    if numel(Tx_indx) ~= size(Tx,1)
        error('process_flat_experiment:MapSize', 'Tx_indx must have one entry per row of Tx.');
    end

    f1 = 38000;
    f2 = 43000;
    f0 = 40500; %#ok<NASGU>
    dt = 1/18088;
    Nt = 128;

    activeTxRows = find(Tx_indx >= 0);
    N = numel(activeTxRows);
    M = size(Rx,1);
    if size(W,1) ~= N || size(W,2) ~= Nt || size(W,3) ~= M
        error('process_flat_experiment:DataSizeMismatch', ...
            'W must be [%d %d %d] = [active Tx, time samples, receivers]; received [%s].', ...
            N, Nt, M, num2str(size(W)));
    end

    n = (0:Nt-1).';
    ss = -sin(2*pi*n*dt .* (f1 + (f2-f1)*n*0.5/Nt));
    F_sref = fft(ss);
    F_sref = F_sref / sum(abs(F_sref)) .* (n <= Nt/2);

    % Match the active measured transmitter records to their physical positions.
    TTX = Tx(activeTxRows,:);
    RRX = Rx;
    TTX3 = [TTX, 2*h*ones(N,1)];
    RRX3 = [RRX, zeros(M,1)];

    % Flat-scatterer simulated reference.
    W0 = TDM_forward(340, TTX3, RRX3, dt, 0.0071);

    % FFT along dimension 2 (time), preserving [Tx x Nt x Rx].
    W0F = fft(W0, [], 2);
    WWF = fft(W,  [], 2);

    % Original average magnitude spectrum over all transmitter/receiver pairs.
    absW = squeeze(mean(mean(abs(WWF),1),3));
    absW = reshape(absW, 1, Nt, 1);

    for j = 1:N
        for i = 1:M
            WWF(j,:,i) = WWF(j,:,i) ./ (absW + 1);
        end
    end

    % Preserve the original phase/reference compensation sequence.
    WC = WWF .* conj(W0F) ./ abs(W0F + 0.001);
    WCC = conj(WC);
    WD = WWF .* WCC;

    V = zeros(size(WD), 'like', WD);
    V0 = zeros(size(W0F), 'like', W0F);
    for j = 1:N
        for i = 1:M
            UU = reshape(WD(j,:,i), Nt, 1);
            V(j,:,i) = ifft(UU .* conj(F_sref)).';

            UU = reshape(W0F(j,:,i), Nt, 1);
            V0(j,:,i) = ifft(UU .* conj(F_sref)).';
        end
    end

    % These are calculated in the original script but FM is not applied.
    DF = 1/dt;
    nt = 1:Nt;
    F = (nt-1)/(dt*Nt) + DF*2;
    FM = (F > f1) .* (F < f2);

    results = struct();
    results.referenceSignal = ss;
    results.referenceSpectrum = F_sref;
    results.simulatedSignals = W0;
    results.simulatedSpectrum = W0F;
    results.measuredSpectrum = fft(W, [], 2);
    results.normalizedMeasuredSpectrum = WWF;
    results.phaseCompensation = WC;
    results.weightedSpectrum = WD;
    results.matchedFilterMeasured = V;
    results.matchedFilterReference = V0;
    results.transmitterPositions3D = TTX3;
    results.receiverPositions3D = RRX3;
    results.activeTransmitterRows = activeTxRows;
    results.sampleIntervalSeconds = dt;
    results.sampleRateHz = 1/dt;
    results.numberOfSamples = Nt;
    results.frequencyAxisOriginal = F;
    results.frequencyMaskOriginal = FM;
    results.parameters = struct('c',340,'f1',f1,'f2',f2,'f0',40500, ...
                                'h',h,'observationTime',0.0071);

    if makePlots
        timeMs = (0:Nt-1)*dt*1000;
        receiverIndex = 1:M;
        txToDisplay = min(30,N);

        figure('Name','Simulated flat-scatterer response');
        imagesc(receiverIndex, timeMs, squeeze(W0(txToDisplay,:,:)).');
        axis xy; colormap gray; colorbar;
        xlabel('Receiver'); ylabel('Time (ms)');
        title(sprintf('Simulated response, transmitter %d', txToDisplay));

        imageToShow = squeeze(V(txToDisplay,:,:));
        imageToShow = imageToShow - mean(imageToShow,1);
        figure('Name','Measured matched-filter output');
        imagesc(receiverIndex, timeMs, -abs(imageToShow).');
        axis xy; colormap gray; colorbar;
        xlabel('Receiver'); ylabel('Time (ms)');
        title(sprintf('Measured processed data, transmitter %d', txToDisplay));

        imageToShow0 = squeeze(V0(txToDisplay,:,:));
        imageToShow0 = imageToShow0 - mean(imageToShow0,1);
        figure('Name','Simulated reference matched-filter output');
        imagesc(receiverIndex, timeMs, -abs(imageToShow0).');
        axis xy; colormap gray; colorbar;
        xlabel('Receiver'); ylabel('Time (ms)');
        title(sprintf('Reference processed data, transmitter %d', txToDisplay));
    end
end
