macro "MagicVJ" {

    // Step 1: Select input folder
    inputDir = getDirectory("Select a folder containing stacked TIF images");
    if (inputDir == "") exit("No input folder selected!");

    // Step 2: Select output folder
    outputDir = getDirectory("Select a folder to save processed images");
    if (outputDir == "") exit("No output folder selected!");
    
    
    // Ask for parameters
    EnhanceContrast = getNumber("Enhance Contrast: Saturated pixels (%)", 0.1);
    Sigma = getNumber("Gaussian Filtering radius (pixels)", 10);
    CLAHEslope = getNumber("Maxiumum Slope for CLAHE", 2);

    // CLAHE fast option
    claheFast = getBoolean("Use FAST CLAHE? (less accurate)");

    // Get list of files
    list = getFileList(inputDir);
    totalFiles = 0;
    
    print("Running MagicVJ");

    // Count only TIF/TIFF files (case-insensitive)
    for (i = 0; i < list.length; i++) {
        lower = toLowerCase(list[i]);
        if (endsWith(lower, ".tif") || endsWith(lower, ".tiff")) {
            totalFiles++;
        }
    }

    fileCount = 0;

    for (i = 0; i < list.length; i++) {
        lower = toLowerCase(list[i]);

        if (endsWith(lower, ".tif") || endsWith(lower, ".tiff")) {

            // Close all open images before processing the next one
            while (nImages > 0) {
                selectImage(nImages);
                close();
            }

            open(inputDir + list[i]);
            originalImage = getTitle();
            print("Opened Image: " + originalImage);

            // Step 1: Convert to 16-bit
            run("16-bit");

            // Get image dimensions
            getDimensions(width, height, channels, slices, frames);

            // Adaptive CLAHE block size = 50% of width (as you defined)
            claheBlock = round(width * 0.50);

            // Clamp to reasonable bounds
            if (claheBlock < 64) claheBlock = 64;
            if (claheBlock > 256) claheBlock = claheBlock;

            // Force odd
            if (claheBlock % 2 == 0)
                claheBlock = claheBlock + 1;

            print("CLAHE block size: " + claheBlock);

            // Step 2: Auto Brightness Adjustment
            run("Enhance Contrast", "saturated=0 stretch");

            // Step 3: Contrast Enhancement
            run("Enhance Contrast", "saturated=" + EnhanceContrast + " normalize");

            // Step 4: Gaussian Background Subtraction
            run("Duplicate...", "title=Gaussian_Background");
            selectWindow("Gaussian_Background");
            run("Gaussian Blur...", "sigma=" + Sigma);
            imageCalculator("Subtract create", originalImage, "Gaussian_Background");
            close("Gaussian_Background");

            selectWindow("Result of " + originalImage);
            rename("Background_Subtracted");

            // Step 5: CLAHE Intensity Normalization
            if (claheFast)
                run("Enhance Local Contrast (CLAHE)", 
                    "blocksize=" + claheBlock + 
                    " histogram=256 maximum=" + CLAHEslope + " mask=*None* fast_(less_accurate)");
            else
                run("Enhance Local Contrast (CLAHE)", 
                    "blocksize=" + claheBlock + 
                    " histogram=256 maximum=" + CLAHEslope + " mask=*None*");

            // Step 6: Global Intensity Normalization
            run("32-bit"); 
            getStatistics(area, mean, min, max, stdDev);
            if (max > 0) {
                run("Multiply...", "value=" + 255.0 / max);
                run("Enhance Contrast", "saturated=0 stretch");
                run("8-bit");
            }
            rename("Final_Image");

            // Step 7: Save Final Image (case-insensitive)
            saveName = list[i];
            saveName = replace(saveName, ".tif", "_MagicVJ.tif");
            saveName = replace(saveName, ".TIF", "_MagicVJ.tif");
            saveName = replace(saveName, ".tiff", "_MagicVJ.tif");
            saveName = replace(saveName, ".TIFF", "_MagicVJ.tif");

            savePath = outputDir + saveName;
            saveAs("Tiff", savePath);
            print("Saved: " + savePath);

            // Close all images
            while (nImages > 0) {
                selectImage(nImages);
                close();
            }

            // Update progress
            fileCount++;
            progress = round((fileCount / totalFiles) * 100);
            print("Progress: " + fileCount + "/" + totalFiles + " (" + progress + "%)");
        }
    }

    print("All images processed and saved to: " + outputDir);
}
