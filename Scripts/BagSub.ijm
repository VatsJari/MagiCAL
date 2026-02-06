macro "BagSub" {

    // Step 1: Select input and output folders
    inputDir = getDirectory("Select a folder containing TIF images");
    if (inputDir == "") exit("No input folder selected!");

    outputDir = getDirectory("Select a folder to save processed images");
    if (outputDir == "") exit("No output folder selected!");

    // Step 2: Get processing parameters once at the beginning
    unsharpRadius = getNumber("Unsharp Mask radius:", 2);
    unsharpMask = getNumber("Unsharp Mask amount (0-1):", 0.80);
    claheMax = getNumber("CLAHE maximum slope:", 3);
    rollingBall = getNumber("Background subtraction rolling ball radius:", 50);

    // CLAHE fast option
    claheFast = getBoolean("Use FAST CLAHE? (less accurate)");

    // Get list of TIF/TIFF files
    list = getFileList(inputDir);
    totalFiles = 0;

    for (i = 0; i < list.length; i++) {
        fileName = list[i];
        lowerFileName = toLowerCase(fileName);
        if (endsWith(lowerFileName, ".tif") || endsWith(lowerFileName, ".tiff")) {
            totalFiles++;
        }
    }

    fileCount = 0;

    for (i = 0; i < list.length; i++) {
        fileName = list[i];
        lowerFileName = toLowerCase(fileName);

        if (endsWith(lowerFileName, ".tif") || endsWith(lowerFileName, ".tiff")) {

            // Close all open images
            while (nImages > 0) {
                selectImage(nImages);
                close();
            }

            open(inputDir + fileName);
            originalImage = getTitle();
            print("Processing: " + originalImage);

            // Convert to 16-bit
            run("16-bit");

            // Get image dimensions
            getDimensions(width, height, channels, slices, frames);

            // Adaptive CLAHE block size = 10% of width
            claheBlocksize = round(width * 0.10);

            // Clamp to reasonable bounds
            if (claheBlocksize < 64) claheBlocksize = 64;
            if (claheBlocksize > 256) claheBlocksize = 256;

            // Force odd
            if (claheBlocksize % 2 == 0)
                claheBlocksize = claheBlocksize + 1;

            print("CLAHE block size: " + claheBlocksize);

            // Unsharp mask
            run("Unsharp Mask...", "radius=" + unsharpRadius + " mask=" + unsharpMask);

            // CLAHE
            if (claheFast)
                run("Enhance Local Contrast (CLAHE)", 
                    "blocksize=" + claheBlocksize + " histogram=256 maximum=" + claheMax + " mask=*None* fast_(less_accurate)");
            else
                run("Enhance Local Contrast (CLAHE)", 
                    "blocksize=" + claheBlocksize + " histogram=256 maximum=" + claheMax + " mask=*None*");

            // Background subtraction
            run("Subtract Background...", "rolling=" + rollingBall + " disable");

            // Auto contrast
            run("Enhance Contrast", "saturated=0 stretch");

            // Save
            saveName = fileName;
            if (endsWith(lowerFileName, ".tiff")) {
                saveName = replace(saveName, ".tiff", "_BagSub.tif");
                saveName = replace(saveName, ".TIFF", "_BagSub.tif");
            } else {
                saveName = replace(saveName, ".tif", "_BagSub.tif");
                saveName = replace(saveName, ".TIF", "_BagSub.tif");
            }

            savePath = outputDir + saveName;
            saveAs("Tiff", savePath);
            print("Saved: " + savePath);

            close();

            fileCount++;
            progress = round((fileCount / totalFiles) * 100);
            print("Progress: " + fileCount + "/" + totalFiles + " (" + progress + "%)");
        }
    }

    print("Batch processing complete! Files saved to: " + outputDir);
}
