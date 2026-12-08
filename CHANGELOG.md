# Changelog

All notable changes to MAGICAL are recorded here. Dates are ISO (YYYY-MM-DD).

## [2.0.0] - 2026-12-08

### Removed
* `BagSub.ijm` (v1), superseded by `BagSubV2.ijm`. It was not referenced by any
  other macro in the suite, so the removal is self contained. `BagSubV2` is
  retained: it produces the process channel on which the arbor is segmented,
  and every analysed dataset depends on it.

### Changed
* Macros now live in `macros/`.
* The README documents `MagicVJ` and `BagSubV2` as the two channels of one
  pipeline (soma and process) rather than as interchangeable alternatives, and
  the workflow diagram shows the split and rejoin. `FilterSub` is marked as
  diagnostic only.
* Documentation corrected against the current macro code:
  * the adaptive CLAHE block size (50% of image width, clamped 64 to 256,
    forced odd) is documented once for both calibration macros, with the note
    that images of different width receive different block sizes;
  * the claim that Rolling Ball mode runs with the `light` option is removed;
    both macros call `Subtract Background` with default settings;
  * the claim that the final global rescale reduces CLAHE tile artefacts is
    corrected. The rescale harmonises intensity scale across images so one
    threshold transfers; tile artefacts are controlled by block size and slope
    only. The in-code comments in `BagSubV2.ijm` have not been edited and still
    state the old rationale;
  * `EdgiCut` mask construction (contrast stretch, `Apply LUT`, maximum filter,
    Gaussian blur, `Minimum dark` threshold) and its 16 bit in / 8 bit out
    behaviour are documented, and the shrink parameter is described as a count
    of `Erode` calls that depends on `Process > Binary > Options...`;
  * `zSqueeze` output bit depth is documented as following the projection
    method, with a note on the 32 bit to 16 bit display range dependency;
  * `BagSubV2` is noted as asking for parameters before the folders, unlike the
    other macros;
  * `ClusCrop` stacking and montage row behaviour is documented.

### Not included
* `SomaIsolate.ijm` (scale based suppression of processes to give a separate
  soma channel) is held outside the repository until it is part of the
  pipeline and the methods text. No analysed dataset uses it.
