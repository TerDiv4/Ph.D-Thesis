%% 

% Preamble
clearvars;
close all;

%% 

% Ask the user for the input directory containing the TIFF stack images
input_dir = uigetdir('', 'Select the input directory');


% Get a list of all TIFF files in the input directory
tiff_files = dir(fullfile(input_dir, '*.tif'));

% Define parameters for the gradient and smoothing
sigmaGrad = 4; % Sigma for gradient smoothing
sigmaHeat = 4; % Sigma for heatmap smoothing
nDeviation = 2; % Deviation threshold for calcium flash detection

% Define number of clusters for the region analysis
numClusters = 5; % Set the desired number of clusters


% Define time increaments per frame in s
timeIncr = 0.0347; % Adjust this value based on your images


% Determine the scale (e.g., pixels per micrometer)
pixelsPerMicrometer = 1/1.1;  % Adjust this value based on your images

% Calculate the length of the scale bar in pixels
scaleLengthMicrometer= 500;  % Adjust this value based on your needs
scaleLengthPixels = scaleLengthMicrometer * pixelsPerMicrometer;

% Define the position and thickness of the scale bar
scaleBarX = stackWidth-500;  % X-coordinate of the scale bar
scaleBarY = stackHeight-50;  % Y-coordinate of the scale bar
scaleBarThickness = 5;  % Thickness of the scale bar



% Initialize the dimensions of the image stack (to be determined)
stackWidth = 0; % Width of the stack
stackDepth = 0; % Depth (number of frames) of the stack

%% Main Code
tic;
% Loop through each TIFF file in the input directory
for i = 1:length(tiff_files)
    
  % Create a new folder for the current TIFF stack
    output_folder = fullfile(input_dir, sprintf('Result_%d', i));
    mkdir(output_folder);
    

    % Read the TIFF stack image
    tiff_stack = tiffreadVolume(fullfile(input_dir, tiff_files(i).name));
    firstFrame = tiff_stack(:, :, 1);
    
    % Update stack dimensions based on the first image
    if i == 1
        [stackHeight, stackWidth, stackDepth] = size(tiff_stack);
        % Initialize the maxHeatmapProjection with the same data type as stack
        
    end

    % Initialize an empty cell array to store heatmaps
    heatmaps = cell(1, stackDepth);

    % Permute and find change in pixel intensity over time
    permuStack = permute(tiff_stack, [1, 3, 2]);
    repmuHoldX = zeros(size(permuStack));
    
    % Rescale, smooth, and compute gradient for each slice
    pmuSlice = rescale(permuStack);
    smoothPS = imgaussfilt(pmuSlice, sigmaGrad);
    Gx = gradient(smoothPS);
    rGx = rescale(Gx);
    
    % Assign the result to repmuHoldX
    repmuHoldX = rGx;
    
    % Permute back
    repmuStackX = permute(repmuHoldX, [1, 3, 2]);
    
    % Create heatmap of flashes
    I = imgaussfilt(repmuStackX, sigmaHeat);
    heatmaps = num2cell(I, [1 2]); % Convert to cell array

 
    % Update the MIP of heatmaps
    maxHeatmapProjection = max(cat(3, heatmaps{:}), [], 3);

    % Display completion message (optional)
    disp(['Heatmaps for ' tiff_files(i).name ' generated.']);
end
delta=toc;
disp([num2str(delta) 'seconds']);

%% Ca2+ Flash analysis


% Initialize variables to keep track of the maximum change
maxChangeValue = 0;  % Maximum change value
maxChangeRow = 0;    % Row index of the maximum change
maxChangeCol = 0;    % Column index of the maximum change
maxChangeHeatmap = 0; % Index of the heatmap with maximum change

% Initialize cell array to store region information for each time point
intensity_data = cell(1, stackDepth);
% Structuring element neighborhood for imerode function, specified as a matrix of 0s and 1s.
    nhoodErod =  [1 0 1; 1 1 1; 1 0 1];
% Structuring element neighborhood for imerode function, specified as a matrix of 0s and 1s.
    nhoodClose =  [0 1 1; 1 1 1; 1 1 0];



% Calculate Background and define Region of flashes based on max heatmap
% projection
% Define the size of the corner regions (e.g., 10 pixels away from the corners)
%     corner_size = 10;
%     
%     % Extract four ROIs from the currentHeatmap at the corners
%     top_left_corner = maxHeatmapProjection(1:corner_size, 1:corner_size);
%     top_right_corner = maxHeatmapProjection(1:corner_size, end - corner_size + 1:end);
%     bottom_left_corner = maxHeatmapProjection(end - corner_size + 1:end, 1:corner_size);
%     bottom_right_corner = maxHeatmapProjection(end - corner_size + 1:end, end - corner_size + 1:end);
%     
%     % Calculate the mean values for each corner region
%     mean_top_left = mean(top_left_corner(:));
%     mean_top_right = mean(top_right_corner(:));
%     mean_bottom_left = mean(bottom_left_corner(:));
%     mean_bottom_right = mean(bottom_right_corner(:));
%     
%     % Create an array of mean values
%     mean_values = [mean_top_left, mean_top_right, mean_bottom_left, mean_bottom_right];
%     
%     % Check if the mean values are similar (within a tolerance)
%     mean_tolerance = 0.1; % Adjust the tolerance as needed
%     if abs(mean_top_left - mean_top_right) < mean_tolerance && ...
%        abs(mean_top_left - mean_bottom_left) < mean_tolerance && ...
%        abs(mean_top_left - mean_bottom_right) < mean_tolerance
%         % The corner ROIs have similar mean values, use it as the background estimate
%         mean_Values = mean([mean_top_left, mean_top_right, mean_bottom_left, mean_bottom_right]);
%         background_estimate = mean(mean_values);
%         background_std = std(mean_values);
%     else
%         % Find the corner ROI with the biggest deviation from the mean
%         [~, max_deviation_idx] = max(abs(mean_values - mean(mean_values)));
%     
%         % Remove the ROI with the biggest deviation
%         mean_values(max_deviation_idx) = [];
%     
%         % Use the mean value of the remaining corner ROI as the background estimate
%         background_estimate = mean(mean_values);
%         background_std = std(mean_values);
% 
%         % Display Warning about background issues
%         disp('Warning: Issue with background ROI detected removed ROI with biggest deviation from the mean');
%     end     



% Initialize cell array to store labeled regions for each time point
labeledRegionsCell = cell(1, numel(heatmaps));
regionStatsCell = cell(1, numel(heatmaps));

% Counter to assign unique identifiers to regions
regionIDCounter = 0;
fig5 = figure;
% Iterate through each heatmap in the cell array
for k = 1:numel(heatmaps)
    % Get the current heatmap
    currentHeatmap = heatmaps{k};
    % currentHeatmap = tiff_stack(:,:,k);

    % Generate a binary mask for regions with a change rate above background
    binaryMask = currentHeatmap > background_estimate + 2 * background_std;
    binaryMask = imclose(binaryMask, nhoodClose);
    binaryMask = imerode(binaryMask, nhoodErod);
    binaryMask = bwpropfilt(binaryMask, 'Area', [2000 10^6]);

    % Identify connected components (regions) in the binary mask
    labeledRegions = bwlabel(binaryMask);
    regionStats = regionprops(labeledRegions, 'Centroid', 'Circularity', 'Orientation', 'Eccentricity', 'Area');

% Assign unique identifiers to each labeled region
for i = 1:numel(regionStats)
    % Get the current region's binary mask
    currentRegionMask = labeledRegions == i;
    
    % Assign the current region a unique identifier
    regionIDCounter = regionIDCounter + 1;
    labeledRegions(currentRegionMask) = regionIDCounter;
    
    % Display the image with the current RegionID
    imshow(label2rgb(labeledRegions, 'jet', 'k'));
    
    % Add RegionID as text to the centroid of the current region
    currentCentroid = regionStats(i).Centroid;
    text(currentCentroid(1), currentCentroid(2), num2str(regionIDCounter), 'Color', 'white', 'FontSize', 12, 'FontWeight', 'bold');
    
    drawnow;
% 
% %     Optionally, you can pause or wait for a key press between clusters
%     pause(1);
%     waitforbuttonpress;

    % Store labeled regions and region stats for this time point
    labeledRegionsCell{k} = struct('LabeledRegions', labeledRegions, 'RegionID', regionIDCounter);
    
end


%     labeledRegionsCell{k} = labeledRegionsStruct;
    regionStatsCell{k} = regionStats;
end



for k = 1:numel(heatmaps)
% Store centroid positions in the cell array
    centroidPositions = vertcat(regionStatsCell{k}.Centroid);
    allCentroidPositionsCell{k} = centroidPositions;
end

% Combine all centroid positions into a single matrix
allCentroidPositions = vertcat(allCentroidPositionsCell{:});
% Combine all labeled regions into one image

combinedLabeledRegions = zeros(size(labeledRegionsCell{1})); % Initialize with zeros

fig3 = figure;
for k = 1:numel(heatmaps)
    if ~isempty(labeledRegionsCell{k})
    combinedLabeledRegions = combinedLabeledRegions + labeledRegionsCell{k}.LabeledRegions ;
    end
    imshow(label2rgb(combinedLabeledRegions, 'jet', 'k'));
    hold on;

    % Check if Centroid is not empty before plotting
    if ~isempty(regionStatsCell{k}) 
        centroid = regionStatsCell{k}.Centroid;
        % Plot dots at centroid positions
        scatter(centroid(:, 1), centroid(:, 2), 50, 'w', 'filled');
    end
    drawnow;
end

% Combine all centroid positions into a single matrix
allCentroidPositionsNew = regionprops(logical(combinedLabeledRegions), "Centroid");
allCentroidPositionsNew = cat(1,allCentroidPositionsNew.Centroid);
plot(allCentroidPositionsNew(:, 1), allCentroidPositionsNew(:, 2),'wx','MarkerSize',15,'LineWidth',3);

hold off;

% Add labels to the plot
xlabel('X-axis');
ylabel('Y-axis');
title('Centroid Positions on Labeled Regions');

%% 

% Perform cluster analysis on all centroids
fig4 = figure;

[idx,C] = kmeans(allCentroidPositions, numClusters);
regionID = (1:numel(idx))';

% Initialize 3D matrix to store labeled regions for each time point
cluster = zeros([size(combinedLabeledRegions), numClusters]);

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
        if ~isempty(labeledRegionsCell{k})
            % Extract RegionID and labeled regions from labeledRegionsCell{k}
            labeledRegionsID = [labeledRegionsCell{k}.RegionID];
            labeledRegions = labeledRegionsCell{k}.LabeledRegions;
            numRegions = unique(labeledRegions);
            numRegions = numRegions(numRegions~=0);
            disp(num2str(numRegions))

            % Check if the RegionID of the frame is within the valid range for the current cluster
            isMember = ismember(numRegions, validRegionIDs);
            if any(isMember)
                % Identify the labeled region associated with the current cluster
                if numel(numRegions)>1
                 clusterRegion = (labeledRegions == numRegions(isMember));
                 imshow(label2rgb(clusterRegion, 'jet', 'k'));   
                else
                 clusterRegion = ismember(labeledRegions, labeledRegionsID(isMember));
                end
                % Add the labeled region of the frame associated with the current cluster
                clusterBinaryImage = clusterBinaryImage | clusterRegion;
            end
        end
    end

    % Store the binary image for the current cluster
    cluster(:,:,clusterIndex) = clusterBinaryImage;

    % Plot dots at centroid positions of the remaining regions
    imshow(label2rgb(cluster(:,:,clusterIndex), 'jet', 'k'));
    hold on;
    plot(C(:,1),C(:,2),'wx','MarkerSize',15,'LineWidth',3);
    scatter(clusterCentroids(:, 1), clusterCentroids(:, 2), 50, 'w', 'filled');
    hold off;
    drawnow;

%     % Optionally, you can pause or wait for a key press between clusters
%     pause(1);
%     waitforbuttonpress;
end

% Loop through each cluster
fig2=figure;

combinedCluster=zeros(size(cluster(:,:,1)));

for clusterIndex = 1:numClusters
    
    combinedCluster = combinedCluster + cluster(:,:,clusterIndex); 
    imshow(label2rgb(combinedCluster, 'jet', 'k'));
    hold on;
    % Plot dots at centroid positions of the remaining regions
    plot(C(clusterIndex,1),C(clusterIndex,2),'wx','MarkerSize',15,'LineWidth',3);

    % Display cluster number at its centroid position
    text(C(clusterIndex, 1), C(clusterIndex, 2), num2str(clusterIndex), ...
            'Color', 'w', 'FontSize', 12, 'HorizontalAlignment', 'center', 'VerticalAlignment', 'middle');
    drawnow;
end

hold off;
title('Clusters with Centroid Labels');




%% % Initialize cell array to store labeled regions for each time point

% Perform k-means clustering to get artificial centroids
[~, C] = kmeans(allCentroidPositions, numClusters);

% Initialize cell array to store labeled regions for each time point
cluster = cell(1, numClusters);

% Initialize each cell in the cluster array as a binary image of zeros
for i = 1:numClusters
    cluster{i} = zeros(size(combinedLabeledRegions));
end

% Loop through each frame
for k = 1:numel(heatmaps)
    % Check if labeledRegionsCell{k} is not empty
    if ~isempty(labeledRegionsCell{k})
        % Extract RegionID and labeled regions from labeledRegionsCell{k}
        labeledRegionsID = [labeledRegionsCell{k}.RegionID];
        labeledRegions = labeledRegionsCell{k}.LabeledRegions;
        numRegions = unique(labeledRegions);
        disp(num2str(numRegions))

        % Loop through each region in the frame
        for regionIndex = 1:numel(labeledRegionsID)
            % Find the centroid of the current region
            regionCentroid = allCentroidPositions(labeledRegionsID(regionIndex), :);

            % Calculate the distance between the region centroid and all cluster centroids
            distances = sqrt(sum((C - regionCentroid).^2, 2));

            % Find the cluster whose centroid is closest to the region centroid
            [~, closestCluster] = min(distances);

            % Create a binary image of the region
            regionBinaryImage = (labeledRegions == labeledRegionsID(regionIndex));

            % Add the region to the corresponding cluster using the sum function
            cluster{closestCluster} = cluster{closestCluster} + double(regionBinaryImage);
        end
    end
end

% Convert the summed image back to binary
for clusterIndex = 1:numClusters
    cluster{clusterIndex} = cluster{clusterIndex} > 0;
end

 
figure;

% Loop through each cluster
for clusterIndex = 1:numClusters
    % Create a subplot for the current cluster
    subplot(ceil(sqrt(numClusters)), ceil(sqrt(numClusters)), clusterIndex);
    
    % Display the binary image of the current cluster
    imshow(label2rgb(cluster{clusterIndex}, 'jet', 'k'), 'InitialMagnification', 'fit');
    
    % Find centroids and regions in the current cluster
    clusterCentroids = allCentroidPositions(clusterCentroids == clusterIndex, :);
    
    % Plot dots at centroid positions of the remaining regions
    hold on;
    scatter(clusterCentroids(:, 1), clusterCentroids(:, 2), 50, 'w', 'filled');
    hold off;
    
    % Optionally, you can add a title to each subplot
    title(['Cluster ', num2str(clusterIndex)]);
end

%% 



% Calculate distances between centroids and filter out unique regions
uniquenessThreshold = 100; % Adjust this threshold
% Initialize uniqueRegionIDs cell array
uniqueRegionIDs = cell(1, numel(heatmaps));
uniqueRegionsCell = cell(1, numel(heatmaps));
% Initialize combined labeled regions
combinedLabeledRegionsNew = zeros(size(labeledRegionsCell{1})); % Initialize with zeros

% Loop through each time point and update combined labeled regions
Fig4 = figure;
for k = 2:numel(heatmaps)
    % Calculate unique regions for the current and previous time points
    centroid1 = [regionStatsCell{k}.Centroid];
    centroid1 = reshape(centroid1, 2, []).';  % Reshape to a two-column matrix
    centroid2 = [regionStatsCell{k-1}.Centroid];
    centroid2 = reshape(centroid2, 2, []).';  % Reshape to a two-column matrix
    euclideanDistances = pdist([centroid1; centroid2]);

    % Store unique region IDs for each time point
    uniqueRegionIDs{k} = find(squareform(euclideanDistances) > uniquenessThreshold);
    
    % Identify unique regions
    uniqueRegionsCell{k} = ismember(labeledRegionsCell{k}, uniqueRegionIDs{k});

    % Update combined labeled regions
    combinedLabeledRegionsNew = labeledRegionsCell{k}.*uniqueRegionsCell{k} + combinedLabeledRegionsNew.*~uniqueRegionsCell{k};
% 
%     % Extract centroid positions for the remaining regions
%     remainingCentroids = regionprops(labeledRegionsCell{k}, 'Centroid');
%     remainingCentroids = cat(1, remainingCentroids(uniqueRegionsCell{k}).Centroid);

    % Display the updated combined labeled regions
    
    imshow(label2rgb(combinedLabeledRegionsNew, 'jet', 'k'));
% 
%     % Plot dots at centroid positions of the remaining regions
%     hold on;
%     scatter(remainingCentroids(:, 1), remainingCentroids(:, 2), 50, 'w', 'filled');
%     scatter(remainingCentroids(:, 1), remainingCentroids(:, 2), 30, 'k', 'filled');
%     hold off;
end





  
figure;
for k = 1:numel(labeledRegionsCell)
    combinedLabeledRegionsNew = combinedLabeledRegionsNew + (labeledRegionsCell{k} > 0);
       % Extract centroid positions for the current time point
    centroidPositions = vertcat(regionStatsCell{k}.Centroid);

    % Store centroid positions in the cell array
    allCentroidPositionsCell{k} = centroidPositions;
end

% Display the combined labeled regions
figure;
imshow(label2rgb(combinedLabeledRegionsNew, 'jet', 'k'));

hold on;
% Get the number of unique centroids
numUniqueCentroids = size(allCentroidPositionsNew, 1);

% Define a colormap for unique colors
dotColors = jet(numUniqueCentroids);

% Plot dots at centroid positions with unique colors
scatter(allCentroidPositionsNew(:, 1), allCentroidPositionsNew(:, 2), 50, dotColors, 'filled');

hold off;

imshow(label2rgb(combinedLabeledRegions, 'jet', 'k', 'shuffle'));



for k = 1:numel(heatmaps)
    % Get the current heatmap
    currentHeatmap = heatmaps{k};
        % Measure intensity values over time for each region
        regionData = measureIntensityOverTime(currentHeatmap, combinedLabeledRegionsNew);

        % Store the region information for this time point
        intensity_data{k} = regionData;
      
    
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
   
fig1 = figure;

        combo = imfuse(combinedLabeledRegions,maxHeatmapProjection,'blend');
        imshow(combo);

      % Display the scale bar as a rectangle
        hold on;
        rectangle('Position', [scaleBarX, scaleBarY, scaleLengthPixels, scaleBarThickness], 'FaceColor', 'k', 'EdgeColor','k','LineWidth', 2);
        hold off;
        
        % Add a label for the scale
        scaleLabel = sprintf('%d \\mum', scaleLengthMicrometer);
        text(scaleBarX + 200, scaleBarY - 20, scaleLabel, 'Color', 'k', 'FontSize', 16);
        
        % Ensure that the aspect ratio of the image is not distorted
        daspect([1 1 1]);  % Set the aspect ratio to be equal

        % Add a marker at the position of the maximum change
        hold on;
        rectangle('Position', [maxChangeCol, maxChangeRow, 20, 20], 'EdgeColor', 'r', 'LineWidth', 2);
        hold off;

% Display information about the maximum change
% disp(['Maximum change value: ' num2str(maxChangeValue)]);
% disp(['Position (Row, Col): (' num2str(maxChangeRow) ', ' num2str(maxChangeCol) ')']);
disp(['Heatmap with maximum change: ' num2str(maxChangeHeatmap)]);
%% Plot files

% Create a time vector 
time = linspace(1,stackDepth*timeIncr,stackDepth); % Adjust this according to your data
intensity_values = cell2mat(intensity_data);
numRegions = size(intensity_values, 1);


% Set up a colormap for line colors
colors = colormap(cool(numRegions));

fig2 = figure;


for l = 1:numRegions
    % Plot intensity values over time for the current region
    plot(time, intensity_values(l,:), 'Color', colors(l, :), 'LineWidth', 2, ...
        'DisplayName', ['Region ' num2str(l)]);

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



saveas(fig1, fullfile(output_folder, 'Ca_flashes.png')); 
saveas(fig2, fullfile(output_folder, 'Ca_Plot.png'));
disp('Files have been saved');

disp('Hurray Finished!');

%% Costume Functions



% Example background estimation function (modify according to your data)
function background = estimateBackground(stack)
    % In this example, we use the mean intensity of the first frame as the background
    background = mean(stack(:, :, 1), 'all');
end

% Example function to measure intensity over time within regions (modify according to your data)
function regionData = measureIntensityOverTime(frame, labeledRegions)
    numRegions = max(labeledRegions(:));
    regionData = zeros(numRegions, 1);
    
    for r = 1:numRegions
        regionPixels = (labeledRegions == r);
        regionData(r) = mean(frame(regionPixels), 'all');
    end
end
