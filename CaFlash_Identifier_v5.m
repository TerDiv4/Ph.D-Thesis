%% 

% Preamble
clearvars;
close all;

%% 

% Ask the user for the input directory containing the TIFF stack images
input_dir = uigetdir('', 'Select the input directory');

all_files = dir(input_dir);
tiff_files = all_files(contains({all_files.name}, '.tif', 'IgnoreCase', true));

% Define parameters 
ScaleFact = 1; % image scale factor value of 0.5 means half the size in the dimension x and y
filter = 'laplacian'; % filter option ('fft' , 'laplacian', or "rolling ball")
radius = 100; %  Radius for either bandpass filter (fft) or radius for the rolling ball analysis (default 50)
sigmaGrad = 2; % Sigma for gradient smoothing (default 3)
sigmaHeat = 2; % Sigma for heatmap smoothing (default 4)
nDeviation = 2; % Deviation threshold for calcium flash detection (default 2)
minArea = 2*10^3; % Lower bound for binary mask threshold in XY diretion (default 2000 CA, 2*10^-1 BF)
minAreaXY_Z = 1*10^3; % Lower bound for binary mask threshold in XZ and YZ direction should be smaller than in XY (default 1000 CA< 1*10^-1 BF)
maxArea = 10^6; % Upper bound for binary mask threshold in XY diretion(default 10^6)
maxAreaXY_Z = 10^4; % Upper bound for binary mask threshold in XZ and YZ direction should be smaller than in XY(default 10^4)
numClustersOG = 2; % Set the desired number of clusters/regions to be identified (default 5)

 BatchChoice = choose_binary('Do you want to batch process multiple files?','Yes','No');
 if BatchChoice == 1
     BatchProcess = 1;
 else
    BatchProcess = 0;
 end

 NumNoFlash = 0; % Define no Flash counter

% !!!!IMPORTANT!!!! ADJUST ACCORDING TO YOUR SPECIFIC IMAGE SETTINGS

% Define time increaments per frame in s
% timeIncr = 0.020659225; % Adjust this value based on your images
% timeIncr = 17.5;
% timeIncr = 16.6212602625547;
% timeIncr = 0.0316;
% timeIncr = 0.0315;
% timeIncr = 0.0282;
% timeIncr = 0.03236365;
% timeIncr = 0.01767225;
% timeIncr = 0.0319;
timeIncr = 0.03474869109947644;
% timeIncr = 0.0338562;
% timeIncr = 0.03286;
% timeIncr = 0.0347;
% timeIncr = 0.03485;
% timeIncr = 0.22899;


% Determine the scale (e.g., pixels per micrometer)
% pixelsPerMicrometer = 1/1.1;  % Adjust this value based on your images
pixelsPerMicrometer = 1/1.1;
% Calculate the length of the scale bar in pixels
scaleLengthMicrometer= 100;  % Adjust this value based on your needs
scaleLengthPixels = scaleLengthMicrometer * pixelsPerMicrometer * ScaleFact;


% Initialize the dimensions of the image stack (to be determined)
stackWidth = 0; % Width of the stack
stackDepth = 0; % Depth (number of frames) of the stack


%% Main Code
if BatchProcess == 0
    num_batch_files = 1;
%     WaitFig = waitbar(0,'Please wait...'); % creates a waitbar window
else
    set(groot, 'DefaultFigureVisible', 'off'); % turns figure visability off for current Matlab session
    WaitFig = waitbar(0,'Please wait...'); % creates a waitbar window
    num_batch_files = numel(tiff_files); % variable for number of files to be processed
end
tic;
% Loop through each TIFF file in the input directory
for i = 1:num_batch_files
    
    % Create a new folder for the current TIFF stack
    output_folder = fullfile(input_dir, sprintf('Result_%d', i));
    if exist("output_folder","dir")
        cd(output_folder);
    else
        mkdir(output_folder);
        cd(output_folder);
    end
    
    % Read the TIFF stack image
    tiff_stack = tiffreadVolume(fullfile(input_dir, tiff_files(i).name));
    firstFrame = tiff_stack(:, :, 1);
    
    [stackHeight, stackWidth, stackDepth] = size(tiff_stack);
    
    % Define the new size
    new_size = [stackHeight.*ScaleFact, stackWidth.*ScaleFact, stackDepth];
    % Resize the 3D image
    tiff_stack = imresize3(tiff_stack, new_size);
    
    %     Core of Analysis
    % use costume function to analyse tiff stack
    resultImage = processTiffStack(tiff_stack, sigmaHeat, sigmaGrad, filter, radius);
    heatmaps = num2cell(resultImage, [1 2]); % Convert to cell array
    
    
    % Update the MIP of heatmaps
    maxHeatmapProjection = max(cat(3, heatmaps{:}), [], 3);
    
    % Display completion message (optional)
    disp(['Heatmaps for ' tiff_files(i).name ' generated using a ' filter ' filter.']);
    
    %% Ca2+ Flash identification in XZ an YZ (XYZ)
    
    % Define corner size
    corner_size = 10;
    % Define threshold for combining centroids the bigger the value the
    % more centroids will be combined and thus less clusters in XYZ (default 20) 
    thresholdX = 20; % Adjust threshold for the X-dimension as needed
    thresholdZ = 20; % Adjust threshold for the Z-dimension as needed
    
    % Initialize arrays to store labeled regions and region statistics for x-z and y-z planes
    labeledRegionsCell_xz = cell(1, size(resultImage, 1));  
    regionStatsCell_xz = cell(1, size(resultImage, 1));
    labeledRegionsCell_yz = cell(1, size(resultImage, 2));  
    regionStatsCell_yz = cell(1, size(resultImage, 2));
    combinedLabeledRegions_XZ = zeros(size(resultImage, 2), size(resultImage, 3)); 
    combinedLabeledRegions_YZ = zeros(size(resultImage, 1), size(resultImage, 3)); 
    
    % Counter to assign unique identifiers to regions
    regionIDCounter_xz = 0;
    regionIDCounter_yz = 0;
    
    % Iterate through each x-z plane
    for xz = 1:size(resultImage, 1)
        % Extract current x-z plane
        currentPlane_xz = squeeze(resultImage(xz, :, :));  % Extract XZ slice
    
        % Extract corner regions for x-z plane
        top_corner_xz = currentPlane_xz(1:corner_size, 1:corner_size);
        bottom_corner_xz = currentPlane_xz(end - corner_size + 1:end, end - corner_size + 1:end);
    
        % Calculate mean values for corner regions in x-z plane
        mean_top_xz = median(top_corner_xz(:));
        mean_bottom_xz = median(bottom_corner_xz(:));
    
        mean_xz = [mean_top_xz, mean_bottom_xz];
    
        % Calculate background estimate for x-z plane
        background_estimate_xz = median(mean_xz);
        background_std_xz = std2(currentPlane_xz);
    
        % Generate binary mask for regions above background in x-z plane
        binaryMask_xz = currentPlane_xz > background_estimate_xz + background_std_xz;
        % Exclude noise based on the Calcium spark spacial dimensions set initially
        binaryMask_xz = bwpropfilt(binaryMask_xz, 'Area', [minAreaXY_Z maxAreaXY_Z]);
        % Label connected components (regions) in binary mask for x-z plane
        labeledRegions_xz = bwlabel(binaryMask_xz);
        regionStats_xz = regionprops(labeledRegions_xz, 'Centroid', 'Area');
    
        % Assign unique identifiers to each labeled region in x-z plane
        for regionIdx = 1:numel(regionStats_xz)
            regionIDCounter_xz = regionIDCounter_xz + 1;
            labeledRegions_xz(labeledRegions_xz == regionIdx) = regionIDCounter_xz;
        end
    
        % Store labeled regions and region stats for x-z plane
        labeledRegionsCell_xz{xz} = labeledRegions_xz;
        regionStatsCell_xz{xz} = regionStats_xz;
        combinedLabeledRegions_XZ = combinedLabeledRegions_XZ + labeledRegionsCell_xz{xz};
    end
    
    % Iterate through each y-z plane
    for yz = 1:size(resultImage, 2)
        % Extract current y-z plane
        currentPlane_yz = squeeze(resultImage(:, yz, :));
    
        % Extract corner regions for y-z plane
        top_corner_yz = currentPlane_yz(1:corner_size, 1:corner_size);
        bottom_corner_yz = currentPlane_yz(end - corner_size + 1:end, end - corner_size + 1:end);
    
        % Calculate mean values for corner regions in y-z plane
        mean_top_yz = median(top_corner_yz(:));
        mean_bottom_yz = median(bottom_corner_yz(:));
    
        mean_yz = [mean_top_yz, mean_bottom_yz];
    
        % Calculate background estimate for y-z plane
        background_estimate_yz = median(mean_yz);
        background_std_yz = std2(currentPlane_yz);
    
        % Generate binary mask for regions above background in y-z plane
        binaryMask_yz = currentPlane_yz > background_estimate_yz + background_std_yz;
        % Exclude noise based on the Calcium spark spacial dimensions set initially
        binaryMask_yz = bwpropfilt(binaryMask_yz, 'Area', [minAreaXY_Z maxAreaXY_Z]);
    
        % Label connected components (regions) in binary mask for y-z plane
        labeledRegions_yz = bwlabel(binaryMask_yz);
        regionStats_yz = regionprops(labeledRegions_yz, 'Centroid', 'Area');
    
        % Assign unique identifiers to each labeled region in y-z plane
        for regionIdx = 1:numel(regionStats_yz)
            regionIDCounter_yz = regionIDCounter_yz + 1;
            labeledRegions_yz(labeledRegions_yz == regionIdx) = regionIDCounter_yz;
        end
    
        % Store labeled regions and region stats for y-z plane
        labeledRegionsCell_yz{yz} = labeledRegions_yz;
        regionStatsCell_yz{yz} = regionStats_yz;
        combinedLabeledRegions_YZ = combinedLabeledRegions_YZ + labeledRegionsCell_yz{yz};
    end
    
    % Initialize arrays to store centroid positions for XZ and YZ planes
    centroidPositions_XZ = [];
    centroidPositions_YZ = [];
    
    % Extract centroid positions for XZ plane
    for j = 1:numel(regionStatsCell_xz)
        centroids_xz_plane = vertcat(regionStatsCell_xz{j}.Centroid);
        centroidPositions_XZ = [centroidPositions_XZ; centroids_xz_plane];
    end
    
    % Extract centroid positions for YZ plane
    for j = 1:numel(regionStatsCell_yz)
        centroids_yz_plane = vertcat(regionStatsCell_yz{j}.Centroid);
        centroidPositions_YZ = [centroidPositions_YZ; centroids_yz_plane];
    end
    
    % Combining centroids using costume function 'combineCentroids'
    % Combine centroids that are close to each other in X and Z dimensions
    if isempty(centroidPositions_XZ) == 0 && isempty(centroidPositions_YZ) == 0
    combinedCentroids_XZ = combineCentroids(centroidPositions_XZ, thresholdX, thresholdZ,'xz');
    % Combine centroids that are close to each other in Y and Z dimensions
    combinedCentroids_YZ = combineCentroids(centroidPositions_YZ, thresholdX, thresholdZ,'xz');
    % Combine centroids from XZ and YZ
    combinedCentroids_all = vertcat(combinedCentroids_XZ,combinedCentroids_YZ);
    end
    
    
    % %% Verify the Ca-signal in XZ and YZ plane
    % % Plot all centroids for XZ plane
    % fig = figure('Position', [100, 100, 1000, 600]);
    % subplot(1, 2, 1);
    % imshow(label2rgb(combinedLabeledRegions_XZ, 'jet', 'k'));
    % hold on;
    % 
    % % Plot combined centroids
    % scatter(combinedCentroids_XZ(:, 1), combinedCentroids_XZ(:, 2), 'r', 'filled');
    % title('Combined Centroids (XZ)');
    % xlabel('Z');
    % ylabel('X');
    % hold off;
    % 
    % % Plot all centroids for YZ plane
    % subplot(1, 2, 2);
    % imshow(label2rgb(combinedLabeledRegions_YZ, 'jet', 'k'));
    % hold on;
    % 
    % % Plot combined centroids
    % scatter(combinedCentroids_YZ(:, 1), combinedCentroids_YZ(:, 2), 'r', 'filled');
    % title('Combined Centroids (YZ)');
    % xlabel('Z');
    % ylabel('Y');
    % hold off;
    % saveas(fig, fullfile(output_folder,'Centroids_XZ_YZ.svg'));
    % 
    % % thresholdX = 1; % Adjust threshold for the X-dimension as needed
    % % thresholdZ = 5; % Adjust threshold for the Z-dimension as needed
    % % 
    % % 
    % % % Combine combined centroids first in X-direction alone and then
    % % % Z-direction alone
    % % combinedCentroids = combineCentroids(combinedCentroids_all,thresholdX, thresholdZ,'x');
    % % combinedCentroids = combineCentroids(combinedCentroids,thresholdX, thresholdZ,'z');
    % % 
    % % % Plot combined centroids 
    % % fig = figure('Position', [100, 100, 1000, 600]);
    % % subplot(1, 2, 1);
    % % imshow(label2rgb(combinedLabeledRegions_XZ, 'jet', 'k'));
    % % hold on;
    % % scatter(combinedCentroids(:, 1), combinedCentroids(:, 2), 'r', 'filled');
    % % hold off;
    % % subplot(1, 2, 2);
    % % imshow(label2rgb(combinedLabeledRegions_YZ, 'jet', 'k'));
    % % hold on;
    % % scatter(combinedCentroids(:, 1), combinedCentroids(:, 2), 'r', 'filled');
    % % hold off
    % % saveas(fig, 'CombinedcentroidsPlot.svg');
    % %  % Plot combined centroids

        
%% Ca2+ Flash analysis in XY  

% Structuring element neighborhood for imerode function, specified as a matrix of 0s and 1s.
    nhoodErod =  [1 0 1; 1 1 1; 1 0 1];
% Structuring element neighborhood for imclose function, specified as a matrix of 0s and 1s.
    nhoodClose =  [0 1 1; 1 1 1; 1 1 0];

% Calculate Background and define Region of flashes based on max heatmap
% projection
% Define the size of the corner regions (e.g., 10 pixels away from the corners)
corner_size = 10;
mean_tolerance = 0.1; % Adjust the tolerance as needed


% Initialize variables to keep track of the maximum change
maxChangeValue = 0;  % Maximum change value
maxChangeRow = 0;    % Row index of the maximum change
maxChangeCol = 0;    % Column index of the maximum change
maxChangeHeatmap = 0; % Index of the heatmap with maximum change


% Extract four ROIs from the currentHeatmap at the corners
corners = {
    maxHeatmapProjection(1:corner_size, 1:corner_size),               % Top-left
    maxHeatmapProjection(1:corner_size, end-corner_size+1:end),       % Top-right
    maxHeatmapProjection(end-corner_size+1:end, 1:corner_size),       % Bottom-left
    maxHeatmapProjection(end-corner_size+1:end, end-corner_size+1:end) % Bottom-right
};

corner_means = cellfun(@mean2, corners);

% Check if corner means are similar
if all(abs(corner_means - mean(corner_means)) < mean_tolerance)
    background_estimate = mean(corner_means);
    background_std = std(corner_means);
else
    % Remove outlier and recalculate
    [~, max_deviation_idx] = max(abs(corner_means - mean(corner_means)));
    corner_means(max_deviation_idx) = [];
    background_estimate = mean(corner_means);
    background_std = std(corner_means);
    disp('Warning: Issue with background ROI detected - removed ROI with biggest deviation from the mean');
end  

    
% Initialize cell array to store labeled regions for each time point
labeledRegionsCell = cell(1, numel(heatmaps));
regionStatsCell = cell(1, numel(heatmaps));

% Counter to assign unique identifiers to regions
regionIDCounter = 0;
    
% fig = figure;
    
% Iterate through each heatmap in the cell array and identify calcium
% flashes based on previous background estimate
% Iterate through each heatmap in the cell array and identify calcium flashes
% Initialize a cell array to store region information for each heatmap
labeledRegionsCell = cell(1, numel(heatmaps));

for k = 1:numel(heatmaps)
    % Get the current heatmap
    currentHeatmap = heatmaps{k};
    
    % Generate binary mask and process regions
    binaryMask = currentHeatmap > background_estimate + (background_std*nDeviation);
    binaryMask = imclose(binaryMask, nhoodClose);
    binaryMask = imerode(binaryMask, nhoodErod);
    binaryMask = bwpropfilt(binaryMask, 'Area', [minArea maxArea]);
    
    % Identify connected components (regions) in the binary mask
    labeledRegions = bwlabel(binaryMask);
    regionStats = regionprops(labeledRegions, 'Centroid', 'Circularity', 'Orientation', 'Eccentricity', 'Area');
    
    % Create a cell array to store region information for this heatmap
    currentHeatmapRegions = cell(1, numel(regionStats));
    
    % Assign unique identifiers to each labeled region
    for l = 1:numel(regionStats)
        % Get the current region's binary mask
        currentRegionMask = labeledRegions == l;
        
        % Assign the current region a unique identifier
        regionIDCounter = regionIDCounter + 1;
        labeledRegions(currentRegionMask) = regionIDCounter;
        
        % Create a structure for the current region
        regionInfo.labeledRegions = labeledRegions;
        regionInfo.regionIDCounter = regionIDCounter;

             % 
        % % Display the image with the current RegionID
        % imshow(label2rgb(labeledRegions, 'jet', 'k'));
        % hold on;
        % % Save the figure with a correct filename
        %  figName = sprintf('labeledRegion_%d.svg', q);
        %  saveas(fig, fullfile(output_folder,figName));
        % % Add RegionID as text to the centroid of the current region
        % currentCentroid = regionStats(l).Centroid;
        % text(currentCentroid(1), currentCentroid(2), num2str(regionIDCounter), ...
        %     'Color', 'w', 'FontSize', 12, 'FontWeight', 'bold');
        % 
        % % Close the figure to prevent memory buildup (optional)
        % % close(fig);
        % % Optionally, you can pause or wait for a key press between clusters
        % % pause(1);
        % waitforbuttonpress;
        % hold off
                
        % Store in the cell array for this heatmap
        currentHeatmapRegions{l} = regionInfo;
    end
    
    % Store the regions for this heatmap
    labeledRegionsCell{k} = currentHeatmapRegions;
    % Store region stats for this time point
    regionStatsCell{k} = regionStats;
end

% Initialize the cell array to store all centroid positions
allCentroidPositionsCell = cell(numel(heatmaps), 1); 
% Combine all labeled regions into one image
combinedLabeledRegions = zeros([stackHeight*ScaleFact, stackWidth*ScaleFact]);

for m = 1:numel(heatmaps)
    % Initialize an array to collect all centroids for the current heatmap
    centroidPositions = [];

    % Iterate through each sub-struct in regionStatsCell{m} 
    for n = 1:numel(regionStatsCell{m})
        % Check if Centroid exists and is not empty in the current sub-struct
        if isfield(regionStatsCell{m}(n), 'Centroid') && ~isempty(regionStatsCell{m}(n).Centroid)            
            % Append the centroids from the current sub-struct
            centroidPositions = [centroidPositions; regionStatsCell{m}(n).Centroid];
        if ~isempty(labeledRegionsCell{n})
             % Combine labeled regions
            combinedLabeledRegions = combinedLabeledRegions + regionInfo.labeledRegions;
        end
        end
    end

    % Store the combined centroids for this heatmap
    allCentroidPositionsCell{m} = centroidPositions;
end
% Combine all centroid positions into a single matrix
allCentroidPositions = vertcat(allCentroidPositionsCell{:});


%%  Check if any Ca flash region is identified

    if ~any(allCentroidPositions)
    % Display a warning
    warning('No Ca flash region was identified in the initial analysis.');

    % Generate a text file with the warning message and the title of the current TIFF stack
    warningMessage = 'No Ca flash region was identified in the initial analysis.';
    tiffTitle = tiff_files(i).name; % Replace with the actual title or obtain it from your data
    filename = fullfile(tiffTitle,'.txt');
    fileName = ['NoCaFlashWarning_', tiffTitle,'.txt'];
    
    NumNoFlash = NumNoFlash+1;
    % Write the warning message to a text file
    fid = fopen(fileName, 'w');
    fprintf(fid, 'Warning: %s\n', warningMessage);
    fprintf(fid, 'TIFF Stack Title: %s\n', tiffTitle);
    fclose(fid);
    close all;
    if BatchProcess==1
        continue
    end
    else
%% Check if labels and centroids have been generated correctly
% 
% for q = 1:numel(heatmaps)
%     fig = figure;
%     hold on;
% 
%     % Check if there are regions detected in this heatmap
%     if ~isempty(labeledRegionsCell{q})
%         % Extract the labeled regions image from the first region entry (all entries have the full labeled image)
%         labeledRegions = labeledRegionsCell{q}{1}.labeledRegions;
% 
%         % Display the labeled regions once per heatmap
%         imshow(label2rgb(labeledRegions, 'jet', 'k'));
%         hold on;
% 
%         % Collect all centroids for this heatmap
%         centroids = [];
%         for n = 1:numel(regionStatsCell{q})
%             if isfield(regionStatsCell{q}(n), 'Centroid') && ~isempty(regionStatsCell{q}(n).Centroid)
%                 centroids = [centroids; regionStatsCell{q}(n).Centroid];
%             end
%         end
% 
%         % Plot all centroids at once
%         if ~isempty(centroids)
%             scatter(centroids(:, 1), centroids(:, 2), 50, 'w', 'filled');
%         end
% 
%         % Add labels and title
%         xlabel('X-axis');
%         ylabel('Y-axis');
%         title(['Centroid Positions on Labeled Regions (Stack ', num2str(q), ')']);
%     else
%         % Handle case with no regions detected
%         imshow(zeros([stackHeight*ScaleFact, stackWidth*ScaleFact]));
%         title(['No Regions Detected (Stack ', num2str(q), ')']);
%     end
%     fig2name = sprintf('labeledRegionCentroids_%d.svg', q);
%     saveas(fig, fullfile(output_folder,fig2name));
%     hold off;
%     pause(1); % Optional pause to view each figure
% end
    
%% Cluster analysis on all centroids
    
% Perform hierarchical clustering using Ward's method
treeXY = linkage(allCentroidPositions, 'ward');
% Determine optimal clusters via silhouette criterion
evalResult = evalclusters(treeXY, 'linkage', 'silhouette', 'klist', 1:20);
numClustersXY = evalResult.OptimalK;
% C1 = cluster(treeXY,'cutoff',3,'Depth',4);
% numClustersC1 = length(unique(C1)); % Actual clusters formed

% Repeat for 3D centroids
treeXYZ = linkage(combinedCentroids_all, 'ward');
evalResult = evalclusters(treeXYZ, 'linkage', 'silhouette', 'klist', 1:20);
numClustersXYZ = evalResult.OptimalK;
% C2 = cluster(treeXYZ,'cutoff',3,'Depth',4);
% numClustersC2 = length(unique(C2)); % Actual clusters formed

% Select highest cluster count between XY/XYZ and user-defined minimum
numClusters = numClustersOG;
if numClustersXY >= numClustersXYZ && numClustersXY > numClusters
    numClusters = numClustersXY;
elseif numClustersXYZ >= numClustersXY && numClustersXYZ > numClusters
    numClusters = numClustersXYZ;
end
fprintf('Suggested clusters - XY: %d, XYZ: %d | Selected: %d \n',...
    numClustersXY, numClustersXYZ, numClusters);

% %%  Create figure with labeled subplots
% fig = figure('Position', [100, 100, 1200, 800]);
% sgtitle('Cluster Analysis of Centroids (Ward''s Method)'); % Main title
% 
% % XY Dendrogram
% subplot(2,2,1);
% dendrogram(treeXY);
% ylabel('Euclidean Distance');
% title(['XY Dendrogram | Silhouette K: ' num2str(numClustersXY)]);
% 
% % XY Cluster Scatter
% subplot(2,2,2);
% gscatter(allCentroidPositions(:,1), allCentroidPositions(:,2), C1);
% xlabel('X Position'); ylabel('Y Position');
% title(['XY Clusters | Actual K: ' num2str(numClustersC1)]);
% legend('Location', 'eastoutside');
% 
% % XYZ Dendrogram
% subplot(2,2,3);
% dendrogram(treeXYZ);
% ylabel('Euclidean Distance');
% title(['XYZ Dendrogram | Silhouette K: ' num2str(numClustersXYZ)]);
% 
% % XYZ Cluster Scatter (2D Projection)
% subplot(2,2,4);
% gscatter(combinedCentroids_all(:,1), combinedCentroids_all(:,2), C2);
% xlabel('X Position'); ylabel('Y Position'); 
% title(['XYZ Clusters (2D Projection) | Actual K: ' num2str(numClustersC2)]);
% legend('Location', 'eastoutside');
% 
% % Save high-quality figure
% saveas(fig, fullfile(output_folder,'ClusterAnal.svg'));
    %% 
    
    % Specify the number of replicates for k-means
    numReplicates = 10;
    
    % Initialize variables to store the results of multiple runs
    bestSumD = Inf;
    if size(allCentroidPositions,1)<numClusters
        numClusters = size(allCentroidPositions,1);
    end
    for replicate = 1:numReplicates
        % run kmeans analysis to cluster centroids and assign existing
        % centroids to cluster indicated by idx. C represents the positions
        % of the clusters and sumD is the sum of all distances to the
        % clusters.
        [idx, C, sumD] = kmeans(allCentroidPositions, numClusters, 'Replicates', numReplicates);
        
        % Check if this run has a lower total within-cluster variance
        if sumD < bestSumD
            bestIdx = idx;
            bestC = C;
            bestSumD = sumD;
        end
    end
    
    % Use the best results for further analysis
    idx = bestIdx;
    C = bestC;
    
    regionID = (1:numel(idx))';
     % Create a unique color map for each cluster
    colorMap = jet(numClusters);   
    % Initialize 3D matrix to store labeled regions for each time point
    cluster = cell(1, numClusters);
    
    for clusterIndex = 1:numClusters
        % Initialize a binary image for the current cluster
        clusterBinaryImage = false(size(combinedLabeledRegions));
    
        % Find centroids and regions in the current cluster
        clusterCentroids = allCentroidPositions(idx == clusterIndex, :);
    
        % Identify the valid Region IDs for the current cluster
        validRegionIDs = regionID(idx == clusterIndex);
    
        % Loop through each frame
        for k = 1:numel(heatmaps)
            % Check if labeledRegionsCell{k} is not empty
            for m = 1:numel(labeledRegionsCell{k})
                if ~isempty(labeledRegionsCell{k}{m})
                    % Extract RegionID and labeled regions from labeledRegionsCell{k}
                    labeledRegionsID = [labeledRegionsCell{k}{m}.regionIDCounter];
                    labeledRegions = labeledRegionsCell{k}{m}.labeledRegions;
                    numRegions = unique(labeledRegions);
                    numRegions = numRegions(numRegions~=0);
    %                 disp(num2str(numRegions))
        
                    % Check if the RegionID of the frame is within the valid range for the current cluster
                    isMember = ismember(numRegions, validRegionIDs);
                    if any(isMember)
                        % Identify the labeled region associated with the current cluster
                        if numel(numRegions)>1
                         clusterRegion = ismember(labeledRegions, numRegions(isMember));
    %                      imshow(label2rgb(clusterRegion, colorMap(clusterIndex,:), 'k'));   
                        else
                         clusterRegion = ismember(labeledRegions, labeledRegionsID(isMember));
                        end
                        % Add the labeled region of the frame associated with the current cluster
                        clusterBinaryImage = clusterBinaryImage | clusterRegion;
                    end
                end
            end
        end
    
        % Store the binary image for the current cluster
        cluster{clusterIndex} = clusterBinaryImage;   
    
    end
      
    


    combinedCluster = zeros(size(cluster{1}, 1), size(cluster{1}, 2), 3);  % Initialize an RGB image
    combinedLabeledRegionsNew = zeros([stackHeight*ScaleFact, stackWidth*ScaleFact]); % Initialize binary image
    
    % Loop through each cluster
    for clusterIndex = 1:numClusters
    
        combinedLabeledRegionsNew = max(combinedLabeledRegionsNew,(cluster{clusterIndex}* clusterIndex)); 
    
        % Create an RGB image for the current cluster with its unique color
        clusterImage = label2rgb(cluster{clusterIndex}, colorMap(clusterIndex, :), 'k');
        
        % Add the RGB image of the current cluster to the combined RGB image
        combinedCluster = max(combinedCluster, double(clusterImage));
        
        % Update only the regions in combinedLabeledRegionsNew that are currently zero
        mask = combinedLabeledRegionsNew == 0;
        combinedLabeledRegionsNew(mask) = cluster{clusterIndex}(mask) * clusterIndex;
    end
    % Identify overlapping regions (values greater than the number of clusters)
    overlappingMask = combinedLabeledRegionsNew > numClusters;

     % Identify regions of interest (clusters you want to keep)
    regionsOfInterestMask = ismember(combinedLabeledRegionsNew, 1:numClusters);
    
    % Assign a value of zero to the overlapping regions that are not regions of interest
    combinedLabeledRegionsNew(overlappingMask & ~regionsOfInterestMask) = 0;
    % Get all unique non-zero labels
    uniqueLabels = unique(combinedLabeledRegionsNew);
    uniqueLabels = uniqueLabels(uniqueLabels > 0);  % Exclude background (0)
    
    % Calculate total unique area
    totalUniqueArea = 0;
    totalUniqueAreaMicron = 0; % Initialize micron squared version
    for o = 1:length(uniqueLabels)
        mask = combinedLabeledRegionsNew == uniqueLabels(o);
        clusterAreas(o) = sum(mask(:));
        % Convert to micrometers squared accounting for scale factor
        % First convert pixels to microns, then square for area
        clusterAreasMicron(o) = (clusterAreas(o) * pixelsPerMicrometer * ScaleFact);
        totalUniqueArea = totalUniqueArea + clusterAreas(o);
        totalUniqueAreaMicron = totalUniqueAreaMicron + clusterAreasMicron(o);
    end
    clusterResults = struct();
    clusterResults.clusterAreas = clusterAreas;
    clusterResults.clusterAreasMicron = clusterAreasMicron; % in μm²
    clusterResults.clusters = cluster;
    clusterResults.totalUniqueArea = totalUniqueArea;
    clusterResults.totalUniqueAreaMicron = totalUniqueAreaMicron; % in μm²
    clusterResults.combinedLabeledRegions = combinedLabeledRegionsNew;
    % disp(['Total unique area (overlaps counted once): ', num2str(totalUniqueArea), ' pixels']);

  % %%  Display the combined RGB image
  %   fig4 = figure;    
  %   % imshow(uint8(combinedCluster));
  %   imshow(label2rgb(combinedLabeledRegionsNew, colorMap, 'k'))
  %   hold on
  %   % Plot dots at centroid positions of the remaining regions
  %   plot(C(:,1),C(:,2),'kx','MarkerSize',15,'LineWidth',3);
  % 
  %   for clusterIndex = 1:numClusters
  %       % Display cluster number at its centroid position
  %       text(C(clusterIndex, 1), C(clusterIndex, 2), num2str(clusterIndex), ...
  %               'Color', 'k', 'FontSize', 20,'FontWeight','bold', 'HorizontalAlignment', 'left', 'VerticalAlignment', 'middle');
  %   end
  % 
  %   hold off;
  %   title('Clusters with Centroid Labels');   
    
    %% Measuring intensity values using identified clusters 
    
     intensity_dataCell = cell(1,size(heatmaps,3)); 


    for k = 1:numel(heatmaps)
        % Get the current heatmap
        currentHeatmap = heatmaps{k};
        currentTiff = tiff_stack(:, :, k);
    
            % Measure intensity values over time for each region
            regionDataHeat = measureIntensityOverTime(currentHeatmap, combinedLabeledRegionsNew);
            regionDataTiff = measureIntensityOverTime(currentTiff, combinedLabeledRegionsNew);
            % Store the region information for this time point
            intensity_dataCell{k} = struct('HeatmapIntensityData', regionDataHeat,'TiffIntensityData', regionDataTiff);
          
        
        % Find the maximum value and its indices in the current heatmap using max2
        [maxValue, IJ] = max2(currentHeatmap);
        
        % Check if the maximum value in the current heatmap is greater than the overall maximum
        if maxValue > maxChangeValue
            maxChangeValue = maxValue;
            maxChangeRow = IJ(1);
            maxChangeCol = IJ(2);
            maxChangeHeatmap = k;
        end
    end
       
    fig6 = figure;
    
    % Define the position and thickness of the scale bar
    scaleBarX = (stackWidth) - scaleLengthMicrometer;  % X-coordinate of the scale bar based on scaleLengthMicrometer
    scaleBarY = (stackHeight) - (scaleLengthMicrometer/10);  % Y-coordinate of the scale bar based on scaleLengthMicrometer
    scaleBarThickness = 5;  % Thickness of the scale bar

    % Show combination of generated regions and computed max heatmap
    % projection
    combo = imfuse(label2rgb(combinedLabeledRegionsNew, 'cool', 'w'),maxHeatmapProjection,'blend');
    imshow(combo);
   
    hold on;
   
    plot(C(:,1),C(:,2),'kx','MarkerSize',15,'LineWidth',3); % Plot an black x (kx) at centroid position of identified clusters 

    for clusterIndex = 1:numClusters
        % Display cluster number at its centroid position
        text(C(clusterIndex, 1), C(clusterIndex, 2), sprintf('Region %d', clusterIndex), ...
                'Color', 'w', 'FontSize', 20,'FontWeight','bold', 'HorizontalAlignment', 'left', 'VerticalAlignment', 'middle');
    end
     % Display the scale bar as a rectangle
    rectangle('Position', [scaleBarX, scaleBarY, scaleLengthPixels, scaleBarThickness], 'FaceColor', 'w', 'EdgeColor','w','LineWidth', 2);
    
    % Add a label for the scale
    scaleLabel = sprintf('%d \\mum', scaleLengthMicrometer);
    text(scaleBarX + 200, scaleBarY - 20, scaleLabel, 'Color', 'w', 'FontSize', 16);
    
    % Ensure that the aspect ratio of the image is not distorted
    daspect([1 1 1]);  % Set the aspect ratio to be equal

    % Add a marker at the position of the maximum change
    rectangle('Position', [maxChangeCol, maxChangeRow, 20, 20], 'EdgeColor', 'r', 'LineWidth', 2);
    hold off;
   
    
    % Display information about the maximum change
    % disp(['Maximum change value: ' num2str(maxChangeValue)]);
    % disp(['Position (Row, Col): (' num2str(maxChangeRow) ', ' num2str(maxChangeCol) ')']);
    disp(['Heatmap with maximum change: ' num2str(maxChangeHeatmap)]);

    %% Plot files
    
    % Create a time vector 
    time = linspace(1,stackDepth*timeIncr,stackDepth); % Adjust this according to your data
    intensity_values = cell2mat(intensity_dataCell);
    intensity_values = [intensity_values.TiffIntensityData];
    numRegions = size(intensity_values, 1);
    
    
    % Set up a colormap for line colors
    colors = colormap(cool(numRegions));
    
    fig7 = figure;
    
    
    for q = 1:numRegions
        % Plot intensity values over time for the current region
        plot(time, intensity_values(q,:), 'Color', colors(q, :), 'LineWidth', 2, ...
            'DisplayName', ['Region ' num2str(q)]);
    
        hold on;
    end
    
    % Add labels and title to the plot
    xlabel('Time [s]');
    ylabel('Intensity [a.u]');
    title('Calcium Intensity Over Time for All Regions');
    grid on;
    
    % Add a legend to differentiate between regions
    legend('show', 'Location', 'Best');
    
    % Hold off to prevent further additions to the plot
    hold off;
    
    disp('Images have been generated.');
    %% Save Files
    
    
    % Save the MIP of heatmaps as a TIFF image
    maxHeatmapProjection_filename = fullfile(output_folder, 'max_heatmap_projection.tif');
    imwrite(maxHeatmapProjection, maxHeatmapProjection_filename);
    
    
%     saveas(fig4, fullfile(output_folder, 'Ca_Clusters.png'));
    saveas(fig6, fullfile(output_folder, 'Ca_flashes.png'));
    saveas(fig6, fullfile(output_folder, 'Ca_flashes.svg')); 
    saveas(fig7, fullfile(output_folder, 'Ca_Plot.png'));
    saveas(fig7, fullfile(output_folder, 'Ca_Plot.svg'));

    % Save the variables to a Matlab file
    fileName1 = strrep(tiff_files(i).name(1:end-4), '.', ''); % remove file extension and any dots in the file name
    fileName1 = [fileName1, '_Ca_Data.mat']; % ads the Ca_Data.mat extension   
    fileName1 = fullfile(output_folder, fileName1); % combine file name with folder name   
    save(fileName1, 'time','pixelsPerMicrometer','intensity_dataCell','regionStatsCell',"maxChangeValue",'clusterResults')
    
    % Add annotations to the saved variables
    info.time = 'Time vector defined by the user given time interval and max image number';
    info.pixelsPerMicrometer = 'Conversion factor for the pixel to micrometer transformation';
    info.intensity_dataCell = ['Cell structure with fields (HeatmapIntensity, DataTiffIntensityData)' ...
        ' corresponding to the analyzed region over either the code generated heatmaps' ...
        'or the original imported tiff stack files'];
    info.regionStatsCell  = ['Cell structure with the fields (Centroid, Circularity, Orientation, Eccentricity, Area) from the regionprops analysis of the identified regions. fields (LabeledRegions, RegionID) corresponding to ' ...
        ' and a unique identifier for each region'];
    info.clusterResults = 'images, areas and total area of the identified clusters';
   
    % Save parameters to text file
    % Open file for writing
    fileID = fopen(fullfile(output_folder, 'parameters.txt'),'w');
    
    % Define parameters and their descriptions
    params = {'ScaleFact', 'filter', 'radius', 'sigmaGrad', 'sigmaHeat', 'nDeviation', 'minArea', 'maxArea', 'numClusters', 'timeIncr', 'pixelsPerMicrometer'};
    descriptions = {
        'Image scale factor. A value of 0.5 would mean the image size is reduced by half in the x and y dimensions.',
        'Type of filter to be used for the image processing.',
        'Radius for either the bandpass filter (if ''fft'' is chosen) or the rolling ball analysis.',
        'Sigma value for gradient smoothing.',
        'Sigma value for heatmap smoothing.',
        'Deviation threshold for calcium flash detection.',
        'Lower bound for the binary mask threshold.',
        'Upper bound for the binary mask threshold.',
        'Desired number of clusters or regions to be identified.',
        'Time increment value.',
        'Conversion factor from pixels to micrometers.'
    };
    values = {ScaleFact, filter, radius, sigmaGrad, sigmaHeat, nDeviation, minArea, maxArea, numClusters, timeIncr, pixelsPerMicrometer};
    
    % Write parameters, their values and descriptions to the file
    for i = 1:length(params)
        if isnumeric(values{i})
            fprintf(fileID, '%% %s: %s\n%s = %g;\n\n', params{i}, descriptions{i}, params{i}, values{i});
        else
            fprintf(fileID, '%% %s: %s\n%s = ''%s'';\n\n', params{i}, descriptions{i}, params{i}, values{i});
        end
    end
    
    % Close the file
    fclose(fileID);


    
    % Save the annotations to the same file
    save(fileName1, 'info', '-append');

    disp('Files have been saved');
    
    end
    % Save the annotations to the same file
    if BatchProcess == 1    
        waitbar(i/num_batch_files,WaitFig);
    end   
end
    delta=toc;
    disp([num2str(delta) ' sec']);
    % %d is a placeholder for integers, %.2f is a placeholder
    % for a floating point number with 2 decimal places, and %% is used to display a percent sign.
    % The \n at the end is used to create a new line after the message. 
    % The variables NumNoFlash, num_batch_files, and the calculated percentage are passed in the order they should replace the placeholders in the string. 
    fprintf('Hurray Finished! %d out of %d (%.2f %%) showed Ca flashes\n',...
        (num_batch_files - NumNoFlash), num_batch_files, ((num_batch_files - NumNoFlash)/num_batch_files*100));
     if BatchProcess == 1
    close(WaitFig);
     end
    close all;
    beep on; beep;
%% Costume Functions

function I = processTiffStack(tiff_stack, sigmaHeat, sigmaGrad, filter_option, radius)
    % Permute and find change in pixel intensity over time
    tiff_stack = permute(tiff_stack, [1, 3, 2]);
    
%     This function takes an image, a filter option (‘fft’, ‘laplacian’, or
%     ‘rolling ball’), and a radius as inputs. It returns the
%     background-subtracted image according to the chosen filter option.
    tiff_stack_BS = background_subtraction(tiff_stack, filter_option, radius, sigmaGrad);
    % Compute the gradient and assign the result to repmuHoldX
    repmuHoldX = rescale(gradient(tiff_stack_BS));
    
    % Permute back
    repmuStackX = permute(repmuHoldX, [1, 3, 2]);
    
    % Create heatmap of flashes
    I = imgaussfilt(repmuStackX, sigmaHeat);
end

% Function to measure intensity over time within regions 
function regionData = measureIntensityOverTime(frame, labeledRegions)
% 
    numRegions = max(labeledRegions(:));
    regionData = zeros(numRegions, 1);
    
    for r = 1:numRegions
        regionPixels = (labeledRegions == r);
        regionData(r) = mean(frame(regionPixels), 'all');
    end
end

% Improved flash detection with better memory handling
function [binaryMask, background] = detectFlashes(frame, params)
    % Calculate background from corners more efficiently
    corner_size = params.corner_size;
    corners = {
        frame(1:corner_size, 1:corner_size),
        frame(1:corner_size, end-corner_size+1:end),
        frame(end-corner_size+1:end, 1:corner_size),
        frame(end-corner_size+1:end, end-corner_size+1:end)
    };
    
    corner_means = cellfun(@mean2, corners);
    background.estimate = median(corner_means);
    background.std = std2(frame);
    
    % Create binary mask with morphological operations
    binaryMask = frame > (background.estimate + params.nDeviation * background.std);
    
    % Apply morphological operations
    se_close = strel('arbitrary', params.nhoodClose);
    se_erode = strel('arbitrary', params.nhoodErod);
    
    binaryMask = imclose(binaryMask, se_close);
    binaryMask = imerode(binaryMask, se_erode);
    binaryMask = bwpropfilt(binaryMask, 'Area', [params.minArea, params.maxArea]);
end
