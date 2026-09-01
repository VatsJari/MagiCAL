macro "MagicVJ" {

    // Step 1: Select input folder
    inputDir = getDirectory("Select a folder containing stacked TIF images");
    if (inputDir == "") exit("No input folder selected!");

    // Step 2: Select output folder
    outputDir = getDirectory("Select a folder to save processed images");
    if (outputDir == "") exit("No output folder selected!");
    
    // --- Main parameter dialog ---
    Dialog.create("MagicVJ Preprocessing Parameters");
    Dialog.addMessage("ENHANCE CONTRAST");
    Dialog.addNumber("Saturated pixels (%)", 0.1);
    
    Dialog.addMessage("BACKGROUND SUBTRACTION");
    Dialog.addChoice("Background filter type", newArray("Gaussian Blur", "Rolling Ball", "Median Filter"), "Gaussian Blur");
    
    // Parameters for Gaussian Blur
    Dialog.addNumber("Gaussian sigma (pixels)", 10);
    
    // Parameters for Rolling Ball
    Dialog.addNumber("Rolling Ball radius (pixels)", 50);
    
    // Parameters for Median Filter
    Dialog.addNumber("Median filter radius (pixels)", 2);
    
    Dialog.addMessage("CLAHE");
    Dialog.addNumber("CLAHE: Maximum slope (e.g. 1-4)", 2);
    Dialog.addNumber("CLAHE: Histogram bins (e.g. 256, 512)", 256);
    Dialog.addCheckbox("Use FAST CLAHE? (less accurate)", false);
    
    Dialog.show();
    
    // Retrieve values
    EnhanceContrast = Dialog.getNumber();
    bgFilterType = Dialog.getChoice();
    gaussianSigma = Dialog.getNumber();
    rollingBallRadius = Dialog.getNumber();
    medianFilterRadius = Dialog.getNumber();
    CLAHEslope = Dialog.getNumber();
    CLAHEbins = Dialog.getNumber();
    claheFast = Dialog.getCheckbox();

    // Get list of files
    list = getFileList(inputDir);
    totalFiles = 0;
    
    print("Running MagicVJ with " + bgFilterType + " background subtraction");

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
            print("\nProcessing: " + originalImage);

            // Step 1: Convert to 16-bit
            run("16-bit");

            // Get image dimensions
            getDimensions(width, height, channels, slices, frames);

            // Adaptive CLAHE block size = 50% of width (as you defined)
            claheBlock = round(width * 0.50);

            // Clamp to reasonable bounds
            if (claheBlock < 64) claheBlock = 64;
            if (claheBlock > 256) claheBlock = 256;

            // Force odd
            if (claheBlock % 2 == 0)
                claheBlock = claheBlock + 1;

            print("  CLAHE block size: " + claheBlock);

            // Step 2: Auto Brightness Adjustment
            run("Enhance Contrast", "saturated=0 stretch");

            // Step 3: Contrast Enhancement
            run("Enhance Contrast", "saturated=" + EnhanceContrast + " normalize");
            print("  Contrast enhancement: " + EnhanceContrast + "% saturated");

            // Step 4: Background Subtraction based on selected method
            if (bgFilterType == "Gaussian Blur") {
                // Gaussian Background Subtraction
                run("Duplicate...", "title=Background");
                selectWindow("Background");
                run("Gaussian Blur...", "sigma=" + gaussianSigma);
                imageCalculator("Subtract create", originalImage, "Background");
                close("Background");
                selectWindow("Result of " + originalImage);
                rename("Background_Subtracted");
                print("  Background: Gaussian Blur (sigma=" + gaussianSigma + ")");
                
            } else if (bgFilterType == "Rolling Ball") {
                // Rolling Ball Background Subtraction
                run("Subtract Background...", "rolling=" + rollingBallRadius + " light");
                // Rename the current image
                rename("Background_Subtracted");
                print("  Background: Rolling Ball (radius=" + rollingBallRadius + ")");
                
            } else if (bgFilterType == "Median Filter") {
                // Median Filter Background Subtraction
                run("Duplicate...", "title=Background");
                selectWindow("Background");
                run("Median...", "radius=" + medianFilterRadius);
                imageCalculator("Subtract create", originalImage, "Background");
                close("Background");
                selectWindow("Result of " + originalImage);
                rename("Background_Subtracted");
                print("  Background: Median Filter (radius=" + medianFilterRadius + ")");
            }

            // Step 5: CLAHE Intensity Normalization
            if (claheFast) {
                run("Enhance Local Contrast (CLAHE)", 
                    "blocksize=" + claheBlock + 
                    " histogram=" + CLAHEbins + 
                    " maximum=" + CLAHEslope + 
                    " mask=*None* fast_(less_accurate)");
            } else {
                run("Enhance Local Contrast (CLAHE)", 
                    "blocksize=" + claheBlock + 
                    " histogram=" + CLAHEbins + 
                    " maximum=" + CLAHEslope + 
                    " mask=*None*");
            }
            print("  CLAHE applied: bins=" + CLAHEbins + ", slope=" + CLAHEslope);

            // Step 6: Global Intensity Normalization
            run("32-bit"); 
            getStatistics(area, mean, min, max, stdDev);
            if (max > 0) {
                run("Multiply...", "value=" + 255.0 / max);
                run("Enhance Contrast", "saturated=0 stretch");
                run("8-bit");
            }
            rename("Final_Image");
            print("  Global normalization applied");

            // Step 7: Save Final Image (case-insensitive)
            saveName = list[i];
            saveName = replace(saveName, ".tif", "_MagicVJ.tif");
            saveName = replace(saveName, ".TIF", "_MagicVJ.tif");
            saveName = replace(saveName, ".tiff", "_MagicVJ.tif");
            saveName = replace(saveName, ".TIFF", "_MagicVJ.tif");

            savePath = outputDir + saveName;
            saveAs("Tiff", savePath);
            print("  Saved: " + savePath);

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

    print("\n✅ All images processed and saved to: " + outputDir);
}