// Batch macro: TIFF preprocessing with Enhance Contrast, Background Subtraction, Unsharp Mask, CLAHE

// Ask for input and output folders
inputDir = getDirectory("Select folder containing .tif/.tiff images");
outputDir = getDirectory("Select output folder for processed images");

// Ask for parameters
saturation = getNumber("Enhance Contrast: Saturated pixels (%)", 0.35);
rollingBall = getNumber("Rolling Ball radius (pixels)", 50);
usmRadius = getNumber("Unsharp Mask radius (pixels)", 1.0);
usmWeight = getNumber("Unsharp Mask weight (0–0.9 typical)", 0.7);
claheBins = getNumber("CLAHE: Histogram bins (e.g. 512)", 512);
claheSlope = getNumber("CLAHE: Maximum slope (e.g. 1-low BagNoise -> 4-high BagNoise ))", 2.0);

// CLAHE fast option
claheFast = getBoolean("Use FAST CLAHE? (less accurate)");

// --- Helper: remove extension ---
function stripExtension(name) {
    dot = lastIndexOf(name, ".");
    if (dot > -1)
        return substring(name, 0, dot);
    else
        return name;
}

// Get list of files
list = getFileList(inputDir);

// Process each file
for (i = 0; i < list.length; i++) {
    if (endsWith(list[i], ".tif") || endsWith(list[i], ".TIF") || 
        endsWith(list[i], ".tiff") || endsWith(list[i], ".TIFF")) {
        
        open(inputDir + list[i]);

        // Convert to 16-bit and allow scaling
        setOption("ScaleConversions", true);
        run("16-bit");

        // Get image dimensions
        getDimensions(width, height, channels, slices, frames);

        // Adaptive CLAHE block size = 10% of width
        claheBlock = round(width * 0.50);

        // Clamp to reasonable bounds
        if (claheBlock < 64) claheBlock = 64;
        if (claheBlock > 256) claheBlock = claheBlock;

        // Force odd
        if (claheBlock % 2 == 0)
            claheBlock = claheBlock + 1;

        print("CLAHE block size: " + claheBlock);

        // Enhance contrast
        run("Enhance Contrast...", "saturated=" + saturation + " normalize");

        // Subtract background
        run("Subtract Background...", "rolling=" + rollingBall);

        // Unsharp Mask
        run("Unsharp Mask...", "radius=" + usmRadius + " mask=" + usmWeight);

        // CLAHE
        if (claheFast)
            run("Enhance Local Contrast (CLAHE)", 
                "blocksize=" + claheBlock + 
                " histogram=" + claheBins + 
                " maximum=" + claheSlope + 
                " mask=*None* fast_(less_accurate)");
        else
            run("Enhance Local Contrast (CLAHE)", 
                "blocksize=" + claheBlock + 
                " histogram=" + claheBins + 
                " maximum=" + claheSlope + 
                " mask=*None*");

        // Save with suffix
        baseName = stripExtension(list[i]);
        saveAs("Tiff", outputDir + baseName + "_BagSub_V2.tif");

        // Close image
        close();
    }
}

print("✅ Processing complete. Results saved in: " + outputDir);
