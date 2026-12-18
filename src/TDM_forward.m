function U = TDM_forward(c, Tx_pos, Rx_pos, Ts, T_observation)
%TDM_FORWARD Generate direct-path time-domain signals for a multistatic array.
%
%   U = TDM_forward(c, Tx_pos, Rx_pos, Ts, T_observation)
%
% Inputs
%   c              Sound speed in m/s (positive scalar).
%   Tx_pos         N-by-D transmitter coordinates, in metres.
%   Rx_pos         M-by-D receiver coordinates, in metres. D must match Tx_pos.
%   Ts             Sampling interval in seconds (positive scalar).
%   T_observation  Observation duration in seconds (positive scalar).
%
% Output
%   U              N-by-To-by-M array. U(n,t,m) is the signal at receiver m
%                  due to transmitter n, with To = floor(T_observation/Ts).
%
% Model
%   This function preserves the original research implementation:
%       delay = distance/c
%       tt    = t*Ts - delay
%       U     = -sin(2*pi*tt*(f1 + (f2-f1)*tt/(2*To*Ts))) / distance
%   for 0 <= tt < To*Ts, with f1=38 kHz and f2=43 kHz.
%
% Notes
%   * Only the direct propagation path is modeled.
%   * The amplitude factor is 1/distance, since the original denominator
%     delay*c is exactly distance.
%   * No windowing, reflection, attenuation, or noise is added.
%   * Coincident Tx/Rx positions are rejected because the original 1/r
%     amplitude expression is singular there.
%
%   The implementation vectorizes the distance calculation but retains the
%   original sample-time loop and signal equation.

    validateattributes(c, {'numeric'}, {'real','finite','scalar','positive'}, mfilename, 'c');
    validateattributes(Tx_pos, {'numeric'}, {'real','finite','2d','nonempty'}, mfilename, 'Tx_pos');
    validateattributes(Rx_pos, {'numeric'}, {'real','finite','2d','nonempty'}, mfilename, 'Rx_pos');
    validateattributes(Ts, {'numeric'}, {'real','finite','scalar','positive'}, mfilename, 'Ts');
    validateattributes(T_observation, {'numeric'}, {'real','finite','scalar','positive'}, mfilename, 'T_observation');

    if size(Tx_pos,2) ~= size(Rx_pos,2)
        error('TDM_forward:CoordinateDimensionMismatch', ...
              'Tx_pos and Rx_pos must have the same number of coordinate columns.');
    end

    N = size(Tx_pos,1);
    M = size(Rx_pos,1);
    To = floor(T_observation / Ts);

    if To < 1
        error('TDM_forward:InsufficientObservation', ...
              'T_observation must be at least one sampling interval.');
    end

    % Distance matrix: rows correspond to transmitters, columns to receivers.
    delta = reshape(Tx_pos, N, 1, []) - reshape(Rx_pos, 1, M, []);
    distance = reshape(sqrt(sum(delta.^2, 3)), N, M);

    if any(distance(:) == 0)
        error('TDM_forward:CoincidentElements', ...
              'A transmitter and receiver occupy the same position; 1/r is singular.');
    end

    delay = distance ./ c;

    f1 = 38000;
    f2 = 43000;
    observation_end = To * Ts;

    U = zeros(N, To, M);

    for m = 1:M
        for n = 1:N
            for t = 0:To-1
                tt = t*Ts - delay(n,m);
                if (0 <= tt) && (tt < observation_end)
                    U(n,t+1,m) = -sin(2*pi*tt * ...
                        (f1 + (f2-f1)*tt/(2*observation_end))) / distance(n,m);
                end
            end
        end
    end
end
