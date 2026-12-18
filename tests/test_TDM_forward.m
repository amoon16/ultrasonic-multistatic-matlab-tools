function tests = test_TDM_forward
%TEST_TDM_FORWARD Basic regression tests for TDM_forward.
% Run with:
%   results = runtests('tests/test_TDM_forward.m')
%
% The regression test compares TDM_forward against a literal reference
% implementation of the original nested-loop function.

    tests = functiontests(localfunctions);
end

function testOutputDimensions(testCase)
    Tx = [0 0; 0.02 0];
    Rx = [0.01 0.03; 0.04 0.02; -0.01 0.02];
    Ts = 1/18088;
    Tobs = 0.0071;
    U = TDM_forward(340, Tx, Rx, Ts, Tobs);

    expectedTo = floor(Tobs/Ts);
    verifySize(testCase, U, [size(Tx,1), expectedTo, size(Rx,1)]);
end

function testMatchesOriginalReference(testCase)
    Tx = [0 0; 0.012 0.004; -0.006 0.009];
    Rx = [0.025 0.015; 0.031 -0.004];
    c = 340;
    Ts = 1/18088;
    Tobs = 0.0071;

    actual = TDM_forward(c, Tx, Rx, Ts, Tobs);
    expected = original_TDM_forward_reference(c, Tx, Rx, Ts, Tobs);

    verifyEqual(testCase, actual, expected, 'AbsTol', 1e-12);
end

function testSignalIsZeroBeforeArrival(testCase)
    % Large propagation delay ensures the earliest samples precede arrival.
    Tx = [0 0];
    Rx = [10 0];
    c = 340;
    Ts = 1/18088;
    Tobs = 0.0071;

    U = TDM_forward(c, Tx, Rx, Ts, Tobs);
    verifyEqual(testCase, U(1,1:10,1), zeros(1,10), 'AbsTol', 0);
end

function testSignalAppearsAfterArrival(testCase)
    Tx = [0 0];
    Rx = [0.01 0];
    c = 340;
    Ts = 1/18088;
    Tobs = 0.0071;

    U = TDM_forward(c, Tx, Rx, Ts, Tobs);
    verifyGreaterThan(testCase, nnz(U), 0);
end

function testDelayAndAmplitudeAtKnownSample(testCase)
    % At sample t=0, the delayed time is negative, so the output is zero.
    % At a later sample after arrival, compare the exact original expression.
    Tx = [0 0];
    Rx = [0.01 0];
    c = 340;
    Ts = 1/18088;
    Tobs = 0.0071;
    U = TDM_forward(c, Tx, Rx, Ts, Tobs);

    distance = 0.01;
    delay = distance/c;
    To = floor(Tobs/Ts);
    t = find(((0:To-1)*Ts - delay) >= 0, 1, 'first') - 1;
    tt = t*Ts - delay;
    expected = -sin(2*pi*tt*(38000 + (43000-38000)*tt/(2*To*Ts))) / distance;

    verifyEqual(testCase, U(1,t+1,1), expected, 'AbsTol', 1e-12);
end

function testRejectsCoincidentElements(testCase)
    Tx = [0 0];
    Rx = [0 0];
    verifyError(testCase, @() TDM_forward(340, Tx, Rx, 1/18088, 0.0071), ...
        'TDM_forward:CoincidentElements');
end

function U = original_TDM_forward_reference(c, Tx_pos, Rx_pos, Ts, T_observation)
% Literal copy of the original algorithm for regression comparison.
    N = size(Tx_pos,1);
    M = size(Rx_pos,1);
    To = floor(T_observation/Ts);
    to = zeros(M,N);

    for m = 1:M
        for n = 1:N
            to(m,n) = sqrt(sum((Rx_pos(m,:)-Tx_pos(n,:)).^2))/c;
        end
    end

    f1 = 38000;
    f2 = 43000;
    U = zeros(N,To,M);

    for m = 1:M
        for n = 1:N
            for t = 0:To-1
                tt = t*Ts-to(m,n);
                if (0 <= tt && tt < To*Ts)
                    U(n,t+1,m) = -sin(2*pi*tt*(f1+(f2-f1)*tt/(2*To*Ts))) / ...
                        (to(m,n)*c);
                end
            end
        end
    end
end
