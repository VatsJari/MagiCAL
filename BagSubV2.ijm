// Batch macro: TIFF preprocessing with Enhance Contrast, Background Subtraction, Unsharp Mask, CLAHE
// Updated with dialog interface and global normalization to reduce CLAHE tile artifacts
// Background Subtraction uses the EXACT original command (no "light" option)

// --- Main parameter dialog (similar to MagicVJ) ---
Dialog.create("BagSubV2 Preprocessing Parameters");
Dialog.addMessage("ENHANCE CONTRAST");
Dialog.addNumber("Saturated pixels (%)", 0.35);

Dialog.addMessage("BACKGROUND SUBTRACTION (Rolling Ball)");
Dialog.addNumber("Rolling Ball radius (pixels)", 50);

Dialog.addMessage("UNSHARP MASK");
Dialog.addNumber("Unsharp Mask radius (pixels)", 1.0);
Dialog.addNumber("Unsharp Mask weight (0–0.9 typical)", 0.7);

Dialog.addMessage("CLAHE");
Dialog.addNumber("CLAHE: Histogram bins (e.g. 512)", 512);
Dialog.addNumber("CLAHE: Maximum slope (e.g. 1 low noise → 4 high noise)", 2.0);
Dialog.addCheckbox("Use FAST CLAHE? (less accurate)", false);

Dialog.show();

// Retrieve values
saturation = Dialog.getNumber();
rollingBall = Dialog.getNumber();
usmRadius = Dialog.getNumber();
usmWeight = Dialog.getNumber();
claheBins = Dialog.getNumber();
claheSlope = Dialog.getNumber();
claheFast = Dialog.getCheckbox();

// --- Select input and output folders ---
inputDir = getDirectory("Select folder containing .tif/.tiff images");
if (inputDir == "") exit("No input folder selected!");

outputDir = getDirectory("Select output folder for processed images");
if (outputDir == "") exit("No output folder selected!");

// --- Helper: remove extension ---
function stripExtension(name) {
    dot = lastIndexOf(name, ".");
    if (dot > -1)
        return substring(name, 0, dot);
    else
        return name;
}

// --- Get list of files (case-insensitive) ---
list = getFileList(inputDir);
totalFiles = 0;
for (i = 0; i < list.length; i++) {
    lower = toLowerCase(list[i]);
    if (endsWith(lower, ".tif") || endsWith(lower, ".tiff")) {
        totalFiles++;
    }
}

if (totalFiles == 0) exit("No TIF/TIFF files found in the input folder.");

print("\n--- BagSubV2 Processing Started ---");
print("Saturation: " + saturation + "%");
print("Rolling Ball radius: " + rollingBall);
print("Unsharp Mask: radius=" + usmRadius + ", weight=" + usmWeight);
print("CLAHE: bins=" + claheBins + ", slope=" + claheSlope + ", fast=" + claheFast);
print("Total images to process: " + totalFiles);

fileCount = 0;

// --- Process each file ---
for (i = 0; i < list.length; i++) {
    lower = toLowerCase(list[i]);
    if (!(endsWith(lower, ".tif") || endsWith(lower, ".tiff"))) continue;

    // Close all open images before processing the next one (clean start)
    while (nImages > 0) {
        selectImage(nImages);
        close();
    }

    open(inputDir + list[i]);
    originalTitle = getTitle();
    print("\nProcessing: " + originalTitle);

    // --- Convert to 16-bit ---
    run("16-bit");

    // Get image dimensions for CLAHE block size
    getDimensions(width, height, channels, slices, frames);
    // Adaptive CLAHE block size = 50% of width (clamped and odd)
    claheBlock = round(width * 0.50);
    if (claheBlock < 64) claheBlock = 64;
    if (claheBlock > 256) claheBlock = 256;
    if (claheBlock % 2 == 0) claheBlock = claheBlock + 1;
    print("  CLAHE block size: " + claheBlock);

    // --- 1. Enhance Contrast ---
    run("Enhance Contrast...", "saturated=" + saturation + " normalize");
    print("  Contrast enhancement: " + saturation + "% saturated");

    // --- 2. Subtract Background (Rolling Ball) ---
    // EXACT original command – NO "light" option
    run("Subtract Background...", "rolling=" + rollingBall);
    print("  Background subtraction: rolling ball radius " + rollingBall);

    // --- 3. Unsharp Mask ---
    run("Unsharp Mask...", "radius=" + usmRadius + " mask=" + usmWeight);
    print("  Unsharp mask: radius=" + usmRadius + ", weight=" + usmWeight);

    // --- 4. CLAHE ---
    if (claheFast) {
        run("Enhance Local Contrast (CLAHE)",
            "blocksize=" + claheBlock +
            " histogram=" + claheBins +
            " maximum=" + claheSlope +
            " mask=*None* fast_(less_accurate)");
    } else {
        run("Enhance Local Contrast (CLAHE)",
            "blocksize=" + claheBlock +
            " histogram=" + claheBins +
            " maximum=" + claheSlope +
            " mask=*None*");
    }
    print("  CLAHE applied: bins=" + claheBins + ", slope=" + claheSlope);

    // --- 5. Global intensity normalization (reduces tile artifacts, similar to MagicVJ) ---
    run("32-bit");
    getStatistics(area, mean, min, max, stdDev);
    if (max > 0) {
        run("Multiply...", "value=" + (65535.0 / max));
        run("Enhance Contrast", "saturated=0 stretch");
    }
    run("16-bit");
    print("  Global normalization applied (scaled to 16-bit range)");

    // --- Save final image ---
    baseName = stripExtension(list[i]);
    saveAs("Tiff", outputDir + baseName + "_BagSub_V2.tif");
    print("  Saved: " + outputDir + baseName + "_BagSub_V2.tif");

    // Close all images
    while (nImages > 0) {
        selectImage(nImages);
        close();
    }

    fileCount++;
    progress = round((fileCount / totalFiles) * 100);
    print("Progress: " + fileCount + "/" + totalFiles + " (" + progress + "%)");
}

print("\n✅ Processing complete. Results saved in: " + outputDir);