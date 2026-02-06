
![ImageJ](https://img.shields.io/badge/ImageJ-Macro-blue)
![Status](https://img.shields.io/badge/status-Prototype--Stable-yellow)

---

# MagiCAL 🧙‍♂️

**Modular Automated Group of Image Contrast And Local processing**

*MagiCAL* is a collection of **ImageJ/Fiji macros** for reproducible, batch-based image preprocessing and analysis, primarily designed for **microscopy and biological imaging workflows**.

The package provides modular pipelines for:

* Contrast normalization
* Background subtraction
* Local contrast enhancement (CLAHE)
* Z-stack projection
* Tissue masking and edge trimming
* Cluster-based cropping and montage generation

All macros are designed to be:

* **Resolution-independent**
* **Batch-compatible**
* **Reproducible**
* **User-interactive (parameter dialogs)**

---

## Requirements

* **Fiji / ImageJ** (recommended: Fiji)
* Supported input formats:

  * `.tif`, `.tiff`, `.png` (depending on macro)

---

## Installation

1. Clone or download this repository.
2. Open Fiji / ImageJ.
3. Drag any macro (`.ijm`) file into Fiji, or place them in:

   ```
   Fiji.app/macros/
   ```
4. Run from:

   ```
   Plugins → Macros → Run...
   ```

---

## Overview of Macros

### 1. `BagSub.ijm`

**Batch background subtraction & contrast enhancement**

Pipeline:

```
16-bit conversion  
→ Unsharp Mask  
→ CLAHE (adaptive, resolution-scaled)  
→ Rolling-ball background subtraction  
→ Auto contrast  
→ Save
```

Input:

* Folder of `.tif/.tiff` images

Output:

* Processed images with suffix:

  ```
  *_BagSub.tif
  ```

Use case:

* General preprocessing for microscopy images before segmentation or quantification.

---

### 2. `BagSub_V2 / MagicVJ.ijm`

**Advanced adaptive normalization pipeline**

Pipeline:

```
Enhance contrast  
→ Gaussian background subtraction  
→ CLAHE (fast or accurate)  
→ Global intensity normalization  
→ Save
```

Features:

* Adaptive CLAHE block size based on image width
* Optional fast CLAHE mode
* Resolution-invariant processing

Input:

* Folder of `.tif/.tiff`

Output:

* Files saved as:

  ```
  *_MagicVJ.tif
  ```

Use case:

* Robust intensity normalization across datasets and experiments.

---

### 3. `PseudoSoma.ijm`

**Gaussian-based background subtraction + CLAHE**

Pipeline:

```
Auto contrast  
→ Gaussian background estimation  
→ Subtraction  
→ CLAHE  
→ Global rescaling to 8-bit  
→ Save
```

Input:

* Folder of `.tif/.tiff`

Output:

```
*_iba1_processed.tif
```

Use case:

* Cell body / soma enhancement, especially for Iba1 or similar stains.

---

### 4. `EdgiCut.ijm`

**Edge trimming & tissue masking**

Pipeline:

```
Enhance contrast  
→ Apply LUT (lock contrast)  
→ Maximum filter  
→ Gaussian blur  
→ Auto threshold  
→ Morphology (erosion)  
→ Mask original image  
→ Save
```

Input:

* Folder of `.tif/.tiff`

Output:

```
*_Trimmed.tif
```

Use case:

* Automatic removal of background and extraction of tissue regions.

---

### 5. `zSqueeze.ijm`

**Z-stack projection with optional preprocessing**

Features:

* Optional rolling-ball background subtraction
* Optional unsharp masking
* User-selectable Z-projection method

Pipeline:

```
(Stack to images)  
→ (optional) Background subtraction  
→ Z-projection (mean / max / sum / etc.)  
→ (optional) Unsharp mask  
→ Save
```

Input:

* Folder of Z-stack `.tif/.tiff`

Output:

```
*_zSqueeze.tif
```

Use case:

* Converting Z-stacks into clean 2D projections for analysis.

---

### 6. `ClusterCropMontage.ijm`

**Cluster-based cropping + stack + montage**

This macro:

* Reads a CSV file containing:

  ```
  ImageNumber, Cluster, X, Y
  ```
* Crops regions around coordinates
* Groups by cluster
* Creates:

  * Individual crops
  * Stack per cluster
  * Montage per cluster

Input:

* Folder of images (`.png/.tif`)
* CSV file with coordinates

Output structure:

```
Output/
  Cluster_1/
    *.png (individual crops)
    Cluster_1_stack.tif
    Cluster_1_montage.png
  Cluster_2/
  ...
```

Montage rows are **automatically set to the number of images** in the input folder.

Use case:

* Spatial analysis, clustering, ROI extraction, multi-animal comparisons.

---

## Design Philosophy

All MagiCAL macros follow these principles:

### 1. Resolution-independent

Key parameters (e.g. CLAHE block size) scale with image size.

### 2. Modular

Most steps (background subtraction, sharpening, CLAHE) are optional and switchable.

### 3. Batch-first

Every macro processes entire folders, not single images.

### 4. Reproducible

All parameters are:

* Explicit
* User-defined
* Printed in the log

---

## Typical Workflow Example

A common pipeline might be:

1. `zSqueeze` → project Z-stacks
2. `BagSub` or `MagicVJ` → normalize intensities
3. `EdgiCut` → isolate tissue
4. `ClusterCropMontage` → extract ROIs

All steps can be done **fully automatically on hundreds of images**.

---

## Who is this for?

MagiCAL is designed for:

* Neuroscience
* Histology
* Cell biology
* Microscopy-based quantification
* Anyone doing large-scale biological image analysis in Fiji


---

## Final Note

MagiCAL is not a single tool.
It is a **processing framework**: a toolbox of reproducible, modular image pipelines that can be combined, extended, and adapted to new experiments.


##  Author

**Vatsal D. Jariwala**  
NeuroEngineering Laboratory, 
Department of Neurosurgery,  
University Hospital Freiburg, Germany

---

##  License

This project is licensed under the **MIT License**.  
See the `LICENSE` file for full terms.

---

##  Acknowledgements

- Developed in the context of reproducible single-cell imaging workflows.
- Built using [Fiji/ImageJ](https://imagej.net/) – a powerful tool for bioimage analysis.

---

##  Citation

If you use MagiCAL in your work, please cite the GitHub repository or mention:

**Vatsal D. Jariwala, MagiCAL (2025), University Hospital Freiburg.**  
*A preprocessing pipeline for standardized fluorescent image normalization.*  

---

##  Feedback & Contributions

We welcome suggestions and contributions.  
Feel free to open an issue or submit a pull request!
