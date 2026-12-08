macro "EdgiCut" {

    // Step 1: Select input folder
    inputDir = getDirectory("Select a folder containing stacked TIF images");
    if (inputDir == "") exit("No input folder selected!");

    // Step 2: Select output folder
    outputDir = getDirectory("Select a folder to save processed images");
    if (outputDir == "") exit("No output folder selected!");

    // Step 3: Get parameters once at the beginning
    maxRadius = getNumber("Maximum filter radius:", 10);
    sigmaValue = getNumber("Gaussian Blur sigma value:", 50);
    expandPixels = getNumber("Shrink mask inward by how many pixels?", 100);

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

        if (endsWith(list[i], ".tif") || endsWith(list[i], ".TIF") || 
            endsWith(list[i], ".tiff") || endsWith(list[i], ".TIFF")) {
        	
            // Close all open images
            while (nImages > 0) {
                selectImage(nImages);
                close();
            }

            // Open and convert original to 16-bit
            open(inputDir + fileName);
            originalTitle = getTitle();
            print("Opened: " + originalTitle);
            run("16-bit");

            // Duplicate for processing
            run("Duplicate...", "title=Processing");
            selectWindow("Processing");

            // Enhance contrast
            run("Enhance Contrast", "saturated=7");

            // Apply LUT to lock contrast
            run("Apply LUT");

            // ---- NEW STEP: Maximum filter ----
            run("Maximum...", "radius=" + maxRadius);

            // Gaussian Blur
            run("Gaussian Blur...", "sigma=" + sigmaValue);

            // Auto thresholding (Minimum dark)
            setAutoThreshold("Minimum dark");
            setOption("BlackBackground", true);
            run("Convert to Mask");

            // Erode to shrink mask
            for (j = 0; j < expandPixels; j++) {
                run("Erode");
            }

            // Create selection from mask
            run("Create Selection");

            // Apply selection to original image
            selectWindow(originalTitle);
            run("Duplicate...", "title=Trimmed_Image");
            selectWindow("Trimmed_Image");
            run("Restore Selection");
            run("Clear Outside");

            // Remove selection outline
            run("Select None");

            // ---- NEW: Convert to 8-bit before saving ----
            run("8-bit");

            // Save image
            saveName = fileName;
            if (endsWith(lowerFileName, ".tiff")) {
                saveName = replace(saveName, ".tiff", "_EdgiCut.tif");
                saveName = replace(saveName, ".TIFF", "_EdgiCut.tif");
            } else {
                saveName = replace(saveName, ".tif", "_EdgiCut.tif");
                saveName = replace(saveName, ".TIF", "_EdgiCut.tif");
            }

            saveAs("Tiff", outputDir + saveName);
            print("Saved: " + outputDir + saveName);

            fileCount++;
            print("Progress: " + fileCount + "/" + totalFiles);
        }
    }

    print("✅ All images processed and saved to: " + outputDir);
}