macro "zSqueeze" {

    // Select input folder
    inputDir = getDirectory("Choose folder containing Z-stacks");
    if (inputDir == "") exit("No folder selected");
    
    // Select output folder
    outputDir = getDirectory("Choose output folder");
    if (outputDir == "") exit("No output folder selected");
    
    // --- Dialog for Parameters and Projection Method ---
    Dialog.create("Z Projection Settings");
    Dialog.addCheckbox("Apply background subtraction?", true);
    Dialog.addNumber("Rolling ball radius:", 50);
    Dialog.addCheckbox("Apply Unsharp Mask?", true);
    Dialog.addNumber("Unsharp Mask radius:", 2);
    Dialog.addNumber("Unsharp Mask amount (0–1):", 0.80);
    Dialog.addChoice(
        "Z Projection Method:",
        newArray("Average Intensity", "Max Intensity", "Min Intensity", 
                 "Sum Slices", "Standard Deviation", "Median"),
        "Sum Slices"
    );
    Dialog.show();

    doBackgroundSub = Dialog.getCheckbox();
    ballRadius = Dialog.getNumber();
    doUnsharp = Dialog.getCheckbox();
    unsharpRadius = Dialog.getNumber();
    unsharpMask = Dialog.getNumber();
    projMethod = Dialog.getChoice();
    
    // Validate method
    validMethods = newArray(
        "Average Intensity", "Max Intensity", "Min Intensity", 
        "Sum Slices", "Standard Deviation", "Median"
    );
    isValid = false;
    for (m = 0; m < validMethods.length; m++) {
        if (projMethod == validMethods[m]) {
            isValid = true;
            break;
        }
    }
    if (!isValid) exit("Invalid projection method: " + projMethod);

    // Process all TIFF files
    list = getFileList(inputDir);
    setBatchMode(true);
    
    for (i = 0; i < list.length; i++) {
        filename = list[i];
        lower = toLowerCase(filename);

        if (endsWith(lower, ".tif") || endsWith(lower, ".tiff")) {
            print("Processing: " + filename);
            
            // Open stack
            open(inputDir + filename);
            originalTitle = getTitle();
            
            // Convert stack to individual images
            run("Stack to Images");
            wait(200);
            
            // Get list of slice images
            sliceNames = newArray(nImages);
            for (s = 0; s < nImages; s++) {
                selectImage(s + 1);
                sliceNames[s] = getTitle();
            }
            
            // Process each slice
            for (s = 0; s < sliceNames.length; s++) {
                selectWindow(sliceNames[s]);

                if (doBackgroundSub) {
                    run("Subtract Background...", 
                        "rolling=" + ballRadius + " sliding");
                }

                print("Processed slice: " + sliceNames[s]);
            }
            
            // Recombine into stack
            run("Images to Stack", "name=Processed_Stack title=[] use");
            processedStack = getTitle();
            
            // Create Z-projection
            selectWindow(processedStack);
            run("Z Project...", "projection=[" + projMethod + "]");
            projTitle = getTitle();
            
            // Optional Unsharp Mask
            if (doUnsharp) {
                selectWindow(projTitle);
                run("Unsharp Mask...", 
                    "radius=" + unsharpRadius + " mask=" + unsharpMask);
            }
            
            // Save result
            baseName = replace(filename, ".tiff", "");
            baseName = replace(baseName, ".tif", "");
            saveAs("Tiff", outputDir + baseName + "_zSqueeze.tif");
            print("Saved: " + baseName + "_zSqueeze.tif");

            // Clean up
            run("Close All");
            wait(3000);
        }
    }

    setBatchMode(false);
    print("All stacks processed successfully!");
}
