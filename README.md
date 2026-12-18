# Ultrasonic Multistatic MATLAB Tools

Reusable MATLAB functions for preparing and processing multistatic ultrasonic
measurements in air. This repository is a **companion software package** to
the research project and publication listed below.

> The package documents and organizes the supplied research workflow. It does
> not claim a new imaging or reconstruction algorithm. Experimental data are
> not distributed here.

## Research links

- **Publication:** [Ultrasonic Probing System with Multiple Transmitters and
  Multiple Receivers with Undersampling](https://www.jpier.org/issues/reader.html?pid=22082905)
- **Related research/code repository:**
  [ultrasonic-multistatic-imaging-undersampling](https://github.com/amoon16/ultrasonic-multistatic-imaging-undersampling)

## Contents

```text
ultrasonic-multistatic-matlab-tools/
├── src/
│   ├── TDM_forward.m
│   ├── prepare_flat_measurements.m
│   └── process_flat_experiment.m
├── tests/
│   └── test_TDM_forward.m
├── examples/
│   ├── example_experimental_imaging.m
│   └── example_process_flat_experiment.m
├── docs/
│   └── METHOD_AND_DATA_LAYOUT.md
├── data/README.md
├── results/README.md
├── CITATION.cff
└── README.md
```

## Requirements

- MATLAB (R2017b or newer recommended; the package has not yet been tested
  across MATLAB releases).
- No third-party MATLAB toolbox is intentionally required by these functions.
- The private experimental text file is required for the experimental
  examples; it is not included.

## Quick start

1. Clone or download this repository.
2. Put your authorized copy of `DATA_flat_37_26012022.txt` in `data/`.
3. Open MATLAB at the repository root.
4. Add the source folder and run the loader:

```matlab
addpath('src');
[W0, W, Tx, Rx, meta] = prepare_flat_measurements( ...
    fullfile('data', 'DATA_flat_37_26012022.txt'));
```

5. Set `h` in `examples/example_process_flat_experiment.m` to the actual
   vertical offset used in the experiment, then run that example.

The loader returns `W0` (selected raw data), `W` (per-trace temporal-mean
removed data), planar transmitter and receiver coordinates, and metadata.

## Main functions

| Function | Purpose | Key output |
|---|---|---|
| `TDM_forward` | Direct-path 38–43 kHz chirp forward model | `U`: Tx × time × Rx |
| `prepare_flat_measurements` | Load, reshape, channel-select, and mean-remove the flat-target data | `W0`, `W`, `Tx`, `Rx`, `meta` |
| `process_flat_experiment` | Apply the supplied reference/phase-compensation and matched-filter sequence | `results.phaseCompensation`, `results.matchedFilterMeasured`, etc. |

See the function help in each `.m` file and `docs/METHOD_AND_DATA_LAYOUT.md`
for assumptions and dimensions.

## Important geometry distinction

The experimental loader in this repository selects **32 acquired transmitters
and 60 receivers**. The separate point-target simulation setup in the related
research workflow uses **32 transmitters and 61 receivers**. These are
purposefully different configurations; do not mix their channel maps or
measurement dimensions.

## Tests

From the repository root, run:

```matlab
addpath('src');
results = runtests('tests/test_TDM_forward.m');
disp(table(results));
```

The forward-model test includes a numerical comparison against a literal
reference implementation of the original nested-loop equation. The tests
have been authored but **have not yet been executed in MATLAB**. The
experimental loader and processing sequence also require validation against
the original script and actual measurement file before publication-grade use.

## Data and reproducibility notes

- `DATA_flat_37_26012022.txt` is not included. Confirm redistribution rights
  before making measurements public.
- Confirm the text export's transmitter/receiver/time ordering. The assumed
  reshape is documented in `docs/METHOD_AND_DATA_LAYOUT.md`.
- `process_flat_experiment` preserves the supplied processing sequence,
  including the calculated-but-unused frequency mask. Review this against the
  authoritative original script before treating it as a validated reference.
- Local `.mat` outputs, including `phaseCompensation.mat`, are excluded from
  Git by default.
- The point-target 32-Tx/61-Rx simulation is not represented by the 32-Tx/60-Rx
  experimental loader; keep its code and geometry documented separately.

## Citation

If you use this software in academic work, cite the associated publication
and, once this repository has a versioned release, cite the software release
using the metadata in `CITATION.cff`.

## License

This project is licensed under the **MIT License**. See the [`LICENSE`](LICENSE)
file for the complete license text.

Copyright (c) 2026 Amoon Khalil.

The MIT License permits use, copying, modification, merging, publication,
distribution, sublicensing, and sale of copies, including commercial use,
provided that the copyright notice and permission notice are included in
copies or substantial portions of the software. The software is provided
without warranty; see `LICENSE` for the full terms.

The license applies only to materials in this repository that the copyright
holder is authorized to license. It does not automatically cover the
associated research article, third-party materials, trademarks, or experimental
data that are not included here. Verify any institutional, employer, and
collaborator rights before redistribution.
