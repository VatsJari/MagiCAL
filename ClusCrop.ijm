// ===== Macro: Crop by cluster across all animals, make stack + montage per cluster =====

// helper function for checking membership
function inArray(arr, val) {
    for (ii=0; ii<arr.length; ii++) {
        if (arr[ii]==val) return true;
    }
    return false;
}

// ===== Select folders and CSV =====
print("Select Folder to Images that needs to be cropped");
inputDir = getDirectory("Select folder containing PNG/TIF images");
list = getFileList(inputDir);

pngList = newArray();
for (i=0; i<list.length; i++) {
    name = list[i];
    if (endsWith(name, ".png") || endsWith(name, ".PNG") || endsWith(name, ".tif") || endsWith(name, ".tiff")) {
        pngList = Array.concat(pngList, name);
    }
}
if (pngList.length==0) exit("No image files found in selected folder.");

print("Select .csv life that has Coloums for ImageNumber, Cluster, X and Y coordinates");
csvPath = File.openDialog("Select coordinate CSV file");
csvContent = File.openAsString(csvPath);
lines = split(csvContent, "\n");

print("Select Output folder");
baseDir = getDirectory("Select base output folder");

width = getNumber("Crop width (px)", 50);
height = getNumber("Crop height (px)", 50);
montCols = getNumber("Montage columns", 10);
montRows = pngList.length;   // automatic: one row per image
print("Montage rows set to: " + montRows);

// ===== Find all unique clusters from CSV =====
clusterNumbers = newArray();
for (r=1; r<lines.length; r++) {
    line = trim(lines[r]);
    if (line=="") continue;
    fields = split(line, ",");
    if (fields.length<4) continue;
    clusterVal = replace(trim(fields[1]), "\"", "");
    if (!inArray(clusterNumbers, clusterVal)) clusterNumbers = Array.concat(clusterNumbers, clusterVal);
}

// ===== Loop through each cluster =====
for (ci=0; ci<clusterNumbers.length; ci++) {
    cVal = clusterNumbers[ci];
    print("Processing Cluster " + cVal);

    clusterDir = baseDir + "Cluster_" + cVal + "/";
    File.makeDirectory(clusterDir);

    // Loop through all images
    for (f=0; f<pngList.length; f++) {
        imgName = pngList[f];
        imgPath = inputDir + imgName;
        open(imgPath);
        titleImg = getTitle();
        animal_ID = trim(substring(imgName, 0, 3));

        cropCount = 0;

        // Loop through CSV rows for this image & this cluster
        for (r=1; r<lines.length; r++) {
            line = trim(lines[r]);
            if (line=="") continue;
            fields = split(line,",");
            if (fields.length<4) continue;

            csv_animalID = replace(trim(fields[0]), "\"", "");
            cluster = replace(trim(fields[1]), "\"", "");
            if (csv_animalID != animal_ID) continue;
            if (cluster != cVal) continue;

            x = parseFloat(replace(trim(fields[2]), "\"", ""));
            y = parseFloat(replace(trim(fields[3]), "\"", ""));

            x0 = round(x - width/2.0);
            y0 = round(y - height/2.0);
            if (x0<0) x0=0;
            if (y0<0) y0=0;

            selectWindow(titleImg);
            run("Select None");

            makeRectangle(x0, y0, width, height);
            uniqueTitle = "crop_" + f + "_" + r;
            run("Duplicate...", "title=" + uniqueTitle);

            cropCount++;
            saveName = animal_ID + "_Cluster_" + cVal + "_crop" + cropCount + ".png";
            selectWindow(uniqueTitle);
            saveAs("PNG", clusterDir + saveName);
            // leave open for stacking
        }

        close(titleImg);
    }

    // ===== Make stack + montage for this cluster =====
    run("Images to Stack");
    rename("ClusterStack_" + cVal);
    stackTitle = getTitle();
    saveAs("Tiff", clusterDir + "Cluster_" + cVal + "_stack.tif");

    run("Make Montage...", "columns=" + montCols + " rows=" + montRows + " scale=1");
    montTitle = getTitle();
    saveAs("PNG", clusterDir + "Cluster_" + cVal + "_montage.png");

    close(montTitle);
    close(stackTitle);
    run("Close All");

    print("✅ Cluster " + cVal + " done!");
}

print("✅ All clusters processed, stacks & montages created!");
