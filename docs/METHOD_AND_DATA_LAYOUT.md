# Method and data layout

## Scope

This companion package contains MATLAB utilities for the multistatic
ultrasonic measurement workflow associated with the publication cited in the
main README. It is a software companion, not a claim that every routine is a
new reconstruction algorithm.

## Array and data dimensions

The supplied flat-target measurement preparation script describes:

- 32 acquired transmitter records;
- 60 selected receiver channels (the central receiver is excluded);
- 128 time samples per transmitter/receiver trace;
- a sampling frequency of 18,088 Hz (`dt = 1/18088` s);
- a 37-position physical transmitter geometry, of which 32 positions are
  active according to the zero-based transmitter channel map.

The point-target simulation discussed separately in the research workflow
uses 32 transmitters and 61 receivers. Do not substitute that 61-receiver
configuration for the 60-receiver experimental loader in this package.

## Text-file ordering assumption

`prepare_flat_measurements` expects exactly `32*128*128` integer values. It
reconstructs the acquisition cube using the original nested-loop order:

1. transmitter index;
2. receiver index;
3. time-sample index (fastest-changing index in the text stream).

The implementation uses:

```matlab
raw = reshape(data, [Nt, Nr, Ns]);
U = permute(raw, [3, 1, 2]);
```

**Validation required:** before reporting experimental results or publishing
measurements derived from a particular export, compare this reconstruction
against the original loader using the actual data file. Confirm the export
order and channel maps against acquisition records. A matching sample count
alone does not prove the ordering is correct.

## Forward model

`TDM_forward` preserves the original direct-path chirp model. It uses a
38–43 kHz sweep, propagation delay `distance/c`, and amplitude proportional
to `1/distance`. It does not model reflections, attenuation, scattering,
transducer response, or additive noise.

## Processing routine

`process_flat_experiment` packages the supplied processing sequence. In
particular, it returns `results.phaseCompensation`, and retains the original
frequency-mask calculation without applying that mask. The reference
frequency `f0 = 40500 Hz` is stored as a parameter but is not used in the
provided sequence. These details are preserved for traceability; they should
not be interpreted as independently validated physical assumptions.

## Saving intermediate results

```matlab
phaseCompensation = results.phaseCompensation;
processingParameters = results.parameters;
save('phaseCompensation.mat', ...
    'phaseCompensation', 'processingParameters', '-v7.3');
```

Load later with:

```matlab
S = load('phaseCompensation.mat');
WC = S.phaseCompensation;
params = S.processingParameters;
```

Keep experimental arrays and proprietary measurements out of version control
unless publication and redistribution permissions have been confirmed.
