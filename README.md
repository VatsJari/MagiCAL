![ImageJ](https://img.shields.io/badge/ImageJ-Macro-blue)
![Status](https://img.shields.io/badge/status-Prototype--Stable-yellow)
![License](https://img.shields.io/badge/license-MIT-green)

# MAGICAL

**M**acro **A**utomated **G**eneral **I**mage **CAL**ibration

A small suite of ImageJ/Fiji macros (`.ijm`) for batch preprocessing of fluorescence microscopy images before automated single cell segmentation and morphology analysis (e.g. CellProfiler, Ilastik, custom pipelines).

Every macro is a batch macro: you point it at an input folder and an output folder, set the parameters once in a dialog, and it processes every TIFF in the folder and writes a suffixed copy. Originals are never overwritten.

---

## Contents

| Macro | Purpose | Output suffix |
|---|---|---|
| `zSqueese.ijm` (`zSqueeze`) | Per slice background subtraction and Z projection of stacks | `_zSqueeze.tif` |
| `EdgiCut.ijm` | Detects the tissue/section boundary and clears everything outside it | `_EdgiCut.tif` |
| `MagicVJ.ijm` | Contrast, selectable background model, CLAHE, global normalisation (8 bit). Produces the **soma channel** | `_MagicVJ.tif` |
| `BagSubV2.ijm` | Contrast, rolling ball background, unsharp mask, CLAHE, global normalisation (16 bit). Produces the **process channel** | `_BagSub_V2.tif` |
| `FilterSub.ijm` | Generic "original minus filtered" background removal (Gaussian / median / mean / maximum). Diagnostic only | `_FilteredSubtracted.tif` |
| `ClusCrop.ijm` | Crops cells by coordinate and cluster label from a CSV, then builds per cluster stacks and montages | folder per cluster |

`MagicVJ` and `BagSubV2` are not alternatives. They are run on the same input to produce the two channels the segmentation consumes: somata are detected as primary objects on the `MagicVJ` image, and the arbor is grown on the `BagSubV2` image. The original `BagSub.ijm` (v1) has been retired, see `CHANGELOG.md`.

---

## Requirements

* [Fiji](https://fiji.sc/) (ImageJ 1.53 or newer recommended)
* No extra installation needed. `Enhance Local Contrast (CLAHE)` ships with Fiji.
* Input images must be TIFF (`.tif` / `.tiff`, case insensitive). `ClusCrop` also accepts `.png`.

## Installation

**Option A, run directly (quickest)**

1. Drag the `.ijm` file onto the Fiji main window, or open it with `File > Open...`.
2. Press **Run**.

**Option B, install into the menu**

1. Copy the contents of `macros/` into `Fiji.app/plugins/MAGICAL/` (create the folder). On macOS that is usually `/Applications/Fiji/plugins/MAGICAL/`. `Fiji.app/scripts/Plugins/MAGICAL/` works equally well.
2. `Help > Refresh Menus`.
3. The macros appear under `Plugins > MAGICAL`.

---

## Typical workflow

```
raw z-stacks
    |
    v  zSqueeze            project stacks to 2D
    |
    v  EdgiCut             remove out-of-tissue background and edge artefacts
    |
    +-----------------------------+
    |                             |
    v  MagicVJ                    v  BagSubV2
    soma channel (8 bit)          process channel (16 bit)
    |                             |
    +--------------+--------------+
                   |
                   v  segmentation (CellProfiler, etc.)
                   |  somata as primary objects on the soma channel,
                   |  arbor grown on the process channel
                   |  -> per-cell features + coordinates
                   |
                   v  clustering (R, Python) -> CSV with cluster labels
                   |
                   v  ClusCrop    visual gallery of each morphological cluster

FilterSub sits outside the sequence, as a diagnostic on individual images.
```

Not every dataset needs every step. Single plane images skip `zSqueeze`; whole-slide images with clean edges skip `EdgiCut`. Keep both calibration parameter sets fixed across all images of an experiment so that downstream segmentation parameters remain comparable, and record the Log for each batch.

---

## Macro reference

### 1. zSqueeze (`zSqueese.ijm`)

Converts Z stacks into a single 2D image. Background subtraction is applied slice by slice **before** projection, which preserves thin processes better than subtracting after projection. The stack is split with `Stack to Images`, each slice is corrected, the slices are recombined, and the projection is taken.

Prompts: input folder, output folder, then one dialog.

| Parameter | Default | Notes |
|---|---|---|
| Apply background subtraction | on | rolling ball, `sliding` mode, applied to each slice |
| Rolling ball radius | 50 | in pixels; set larger than the largest structure of interest |
| Apply Unsharp Mask | on | applied to the projection, not to slices |
| Unsharp Mask radius | 2 | |
| Unsharp Mask amount | 0.80 | 0 to 1 |
| Z Projection Method | Sum Slices | Average / Max / Min / Sum / Standard Deviation / Median |

Use **Sum Slices** or **Average Intensity** when you want to keep faint distal processes; **Max Intensity** is brighter but exaggerates single noisy voxels.

The macro performs no bit depth conversion, so the output type follows the projection method: `Sum Slices` and `Standard Deviation` return a 32 bit projection, the other methods return the bit depth of the input. This matters for the next step, see Practical notes.

### 2. EdgiCut

Builds a smooth mask of the tissue, shrinks it inward, and clears everything outside it on a duplicate of the original. Useful for removing section edges, folds and bright rim artefacts that otherwise dominate intensity normalisation.

The mask is built on a working copy: contrast stretch (7% saturated) with `Apply LUT` to fix it, a maximum filter to close gaps in sparse labelling, a large Gaussian blur to smooth the outline, then `Minimum dark` auto thresholding and `Convert to Mask`. The mask is eroded, converted to a selection, and that selection is used to clear outside on a duplicate of the original. Input is read as 16 bit, output is written as 8 bit.

Prompts: input folder, output folder, then three numbers.

| Parameter | Default | Notes |
|---|---|---|
| Maximum filter radius | 10 | closes gaps in sparse labelling before masking |
| Gaussian Blur sigma | 50 | large sigma gives a smooth tissue outline |
| Shrink mask inward (pixels) | 100 | number of `Erode` calls, not a distance in pixels |

The shrink value is a count of `Erode` calls, and how far each call travels depends on `Process > Binary > Options...` (iterations and count). Keep those options fixed across a dataset, or the same number means different things on different days.

Check one image before running the whole folder: if the mask eats real tissue, lower the shrink value; if edges survive, raise it.

### 3. MagicVJ (soma channel)

Order of operations: 16 bit conversion, display stretch, contrast normalisation, background subtraction with the selected model, CLAHE, then global rescaling to 0 to 255 and conversion to 8 bit. The target is a compact soma standing cleanly above the background, so that primary object detection is reliable.

| Parameter | Default | Notes |
|---|---|---|
| Saturated pixels (%) | 0.1 | contrast stretch with normalisation |
| Background filter type | Gaussian Blur | Gaussian Blur / Rolling Ball / Median Filter |
| Gaussian sigma | 10 | used only for Gaussian Blur |
| Rolling Ball radius | 50 | used only for Rolling Ball (`Subtract Background`, default settings) |
| Median filter radius | 2 | used only for Median Filter |
| CLAHE maximum slope | 2 | 1 for low noise images, up to 4 for noisy ones |
| CLAHE histogram bins | 256 | |
| Fast CLAHE | off | faster, slightly less accurate |

Gaussian and Median modes subtract a blurred or median filtered copy of the image from itself, which handles smoothly varying illumination gradients. Rolling Ball mode is better for a flat background with discrete bright objects, and is the comparison route against `BagSubV2`.

### 4. BagSubV2 (process channel)

Order of operations: 16 bit conversion, contrast normalisation, rolling ball background subtraction, unsharp mask, CLAHE, then global rescaling to the full 16 bit range. The target is different from `MagicVJ`: fine processes must be sharp enough to be segmented at high resolution without amplifying noise into false branches.

Note that this macro asks for its parameters **before** the folders, unlike the others.

| Parameter | Default | Notes |
|---|---|---|
| Saturated pixels (%) | 0.35 | contrast stretch with normalisation |
| Rolling Ball radius | 50 | `Subtract Background`, default settings |
| Unsharp Mask radius | 1.0 | |
| Unsharp Mask weight | 0.7 | 0 to 0.9 typical; higher values ring |
| CLAHE histogram bins | 512 | |
| CLAHE maximum slope | 2.0 | 1 for low noise images, up to 4 for noisy ones |
| Fast CLAHE | off | faster, slightly less accurate |

Output is 16 bit, suffix `_BagSub_V2.tif`.

### CLAHE block size and the global rescale (both calibration macros)

CLAHE block size is not a dialog parameter in either macro. It is set automatically to 50% of the image width, clamped to 64 to 256 pixels and forced odd, and printed to the Log for every image. Images of different width therefore receive different block sizes, which is worth stating explicitly in a methods section when a dataset mixes acquisition formats.

The final global rescale (multiply by 255/max or 65535/max, stretch, convert) puts every image of a dataset on a common intensity scale, so that one segmentation threshold transfers across images. It does **not** remove the tile boundary artefacts CLAHE can introduce; a global linear rescale cannot act on a local discontinuity. Tile artefacts are controlled by block size and maximum slope only. The in-code comments in `BagSubV2.ijm` still describe this step as reducing tile artefacts and should be read with that correction in mind.

### 5. FilterSub

A minimal, transparent "unsharp style" background removal: duplicate, filter, subtract. No contrast manipulation, so it is the safest option when absolute intensities must stay interpretable, and it is intended for diagnosis on individual images rather than for producing analysed datasets. Output is 16 bit.

Prompts: input folder, output folder, filter name (typed as text: `gaussian`, `median`, `mean` or `maximum`), and the filter radius (default 2.0).

The filter name is matched literally after lowercasing, and anything else aborts the run, so check the spelling before starting a long batch.

### 6. ClusCrop

Takes segmentation coordinates plus a cluster label and produces one folder per cluster containing the cropped cells, a stack, and a montage. Intended for visual inspection of clustering results.

Prompts, in order:

1. Folder of images to crop from (PNG or TIFF)
2. Coordinate CSV
3. Output base folder
4. Crop width (default 50 px), crop height (default 50 px), montage columns (default 10)

**CSV format.** No header assumptions beyond the first row being a header, which is skipped. Rows with fewer than four fields are skipped and surrounding quotes are stripped. Columns are read **by position**:

| Column | Content |
|---|---|
| 1 | Image / animal identifier |
| 2 | Cluster label |
| 3 | X centroid (pixels) |
| 4 | Y centroid (pixels) |

```csv
ImageNumber,Cluster,X,Y
154,3,1024.5,880.2
154,1,512.0,301.7
```

**Important:** an image is matched to a CSV row by comparing the **first three characters of the image filename** with column 1. Name your files accordingly (`154_MCAo_slice2.tif` matches identifier `154`).

Two behaviours to keep in mind. Crops are left open and then collected with `Images to Stack`, so close any unrelated image before starting, and a cluster with no matching crop in any image will stop the run at the stacking step. Montage rows are fixed to the number of images in the folder, not to the number of crops, so sparse clusters give montages with blank panels.

Output per cluster: `Cluster_<label>/` containing `<ID>_Cluster_<label>_crop<N>.png`, `Cluster_<label>_stack.tif` and `Cluster_<label>_montage.png`.

---

## Practical notes

* All macros print progress to the Fiji **Log** window. Keep it open, and copy it into your lab book or methods file: it is a complete record of the parameters used, including the CLAHE block size chosen per image.
* Parameters are asked once and applied to the whole folder. Run each experiment (or each imaging session) as its own batch so that acquisition settings and preprocessing settings stay coupled.
* Always validate on two or three representative images before batching: one bright, one dim, one with visible background structure.
* The two calibration channels differ in bit depth by design: `MagicVJ` writes 8 bit, `BagSubV2` writes 16 bit. `EdgiCut` writes 8 bit, `FilterSub` writes 16 bit, and `zSqueeze` follows the projection method. Keep this consistent across a dataset, and make sure the segmentation pipeline reads each channel with the right assumption.
* A 32 bit projection (`Sum Slices`, `Standard Deviation`) handed to a macro that starts with `run("16-bit")` is rescaled using the current display range, so the same raw stack can give different results depending on how the image was displayed. Either project with a method that preserves the input depth, or convert the projections explicitly and identically before batching. Verify this on one image if your dataset uses `Sum Slices`.
* `zSqueeze` closes all images and waits between files; large folders take time. Do not interact with Fiji while it runs.

## Troubleshooting

| Symptom | Likely cause |
|---|---|
| "No input folder selected" and the macro exits | the folder chooser was cancelled |
| Nothing is processed | the folder has no `.tif`/`.tiff` files, or images are in subfolders (the macros do not recurse) |
| `zSqueeze` fails on a file | the TIFF is a single plane, so `Stack to Images` has nothing to split |
| Visible square tiles in the output | CLAHE slope too high or block size too small for the structures; lower the slope |
| Processes disappear | rolling ball radius too small, or unsharp weight too high |
| False short branches everywhere | unsharp weight or CLAHE slope too high on the process channel |
| `EdgiCut` returns a nearly empty image | shrink value too large, or the auto threshold failed on a very dim image |
| `ClusCrop` produces empty cluster folders | image filename prefix does not match column 1 of the CSV |
| `ClusCrop` stops at the stacking step | that cluster has no crop in any image of the folder |

## Citation

If you use MAGICAL in a publication, please cite this repository.

```
MAGICAL: Macro Automated General Image CALibration.
ImageJ macro suite for batch preprocessing of fluorescence microscopy images.
V. D. Jariwala. https://github.com/<user>/<repo>
```

See `CITATION.cff` for machine readable metadata.

## License

MIT (see `LICENSE`).
