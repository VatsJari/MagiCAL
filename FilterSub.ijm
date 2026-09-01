macro "FilterSub" {
    // Select input and output folders
    inputDir = getDirectory("Select folder with TIF images");
    if (inputDir == "") exit("No input folder selected!");

    outputDir = getDirectory("Select folder to save results");
    if (outputDir == "") exit("No output folder selected!");

    // Ask user for filter choice
    filterChoice = getString("Choose filter: gaussian / median / mean / maximum", "gaussian");
    filterChoice = toLowerCase(filterChoice);

    // Ask for filter size
    filterSize = getNumber("Enter filter radius or size (e.g., 2.0)", 2.0);

    // Get list of all .tif, .TIF, .tiff, .TIFF
    list = getFileList(inputDir);
    exts = newArray(".tif", ".TIF", ".tiff", ".TIFF");

    for (i = 0; i < list.length; i++) {
        file = list[i];
        matched = false;

        for (j = 0; j < exts.length; j++) {
            if (endsWith(file, exts[j])) {
                matched = true;
                break;
            }
        }

        if (!matched) continue;

        open(inputDir + file);
        title = getTitle();
        originalID = getImageID();


        // Duplicate for filtering
        run("16-bit");

        // Duplicate for filtering
        run("Duplicate...", "title=Filtered");
        filteredID = getImageID();

        // Apply chosen filter
        if (filterChoice == "gaussian") {
            run("Gaussian Blur...", "sigma=" + filterSize);
        } else if (filterChoice == "median") {
            run("Median...", "radius=" + filterSize);
        } else if (filterChoice == "mean") {
            run("Mean...", "radius=" + filterSize);
        } else if (filterChoice == "maximum") {
            run("Maximum...", "radius=" + filterSize);
        } else {
            exit("Invalid filter choice: " + filterChoice);
        }

        // Subtract filtered from original
        selectImage(originalID);
        imageCalculator("Subtract create", title, "Filtered");

        // Save result
        resultTitle = replace(file, ".tif", "_FilteredSubtracted.tif");
        resultTitle = replace(resultTitle, ".TIF", "_FilteredSubtracted.tif");
        resultTitle = replace(resultTitle, ".tiff", "_FilteredSubtracted.tif");
        resultTitle = replace(resultTitle, ".TIFF", "_FilteredSubtracted.tif");
        saveAs("Tiff", outputDir + resultTitle);

        // Cleanup
        close("*");
        print("Processed: " + file);
    }

    print("All done. Files saved to: " + outputDir);
}
