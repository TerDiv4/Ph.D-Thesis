%% 

% Preamble
clearvars;
close all;

%% 

% Ask the user for the input directory containing the TIFF stack images
input_dir = uigetdir('', 'Select the input directory');


% Get a list of all TIFF files in the input directory
tiff_files = dir(fullfile(input_dir, '*.tif'));

% Define parameters 
ScaleFact = 1; % image scale factor value of 0.5 means half the size in the dimension x and y
filter = 'laplacian'; % filter option ('fft' , 'laplacian', or "rolling ball")
radius = 50; %  Radius for either bandpass filter (fft) or radius for the rolling ball analysis (default 50)
sigmaGrad = 3; % Sigma for gradient smoothing (default 3)
sigmaHeat = 4; % Sigma for heatmap smoothing (default 4)
nDeviation = 2; % Deviation threshold for calcium flash detection (default 2)
minArea = 2000; % Lower bound for binary mask threshold (default 2000)
maxArea = 10^6; % Upper bound for binary mask threshold (default 10^6)
numClusters = 10; % Set the desired number of clusters/regions to be identified (default 5)

 BatchChoice = choose_binary('Do you want to batch process multiple files?','Yes','No');
 if BatchChoice == 1
     BatchProcess = 1;
 else
    BatchProcess = 0;
 end

 NumNoFlash = 0; % Define no Flash counter

% !!!!IMPORTANT!!!! ADJUST ACCORDING TO YOUR SPECIFIC IMAGE SETTINGS
 % Define time increaments per frame in s
timeIncr = 0.0282; % Adjust this value based on your images
% Determine the scale (e.g., pixels per micrometer)
pixelsPerMicrometer = 1/1.1;  % Adjust this value based on your images

% Calculate the length of the scale bar in pixels
scaleLengthMicrometer= 500;  % Adjust this value based on your needs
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
    % Initialize an empty cell array to store heatmaps
    heatmaps = cell(1, stackDepth);
    % use costume function to analyse tiff stack
    resultImage = processTiffStack(tiff_stack, sigmaHeat, sigmaGrad, filter, radius);
    heatmaps = num2cell(resultImage, [1 2]); % Convert to cell array
    
    
    % Update the MIP of heatmaps
    maxHeatmapProjection = max(cat(3, heatmaps{:}), [], 3);
    
    % Display completion message (optional)
    disp(['Heatmaps for ' tiff_files(i).name ' generated.']);
    
    
    %% Ca2+ Flash analysis
    
    
    % Initialize variables to keep track of the maximum change
    maxChangeValue = 0;  % Maximum change value
    maxChangeRow = 0;    % Row index of the maximum change
    maxChangeCol = 0;    % Column index of the maximum change
    maxChangeHeatmap = 0; % Index of the heatmap with maximum change
    
    % Structuring element neighborhood for imerode function, specified as a matrix of 0s and 1s.
        nhoodErod =  [1 0 1; 1 1 1; 1 0 1];
    % Structuring element neighborhood for imclose function, specified as a matrix of 0s and 1s.
        nhoodClose =  [0 1 1; 1 1 1; 1 1 0];
    
    % Calculate Background and define Region of flashes based on max heatmap
    % projection
    % Define the size of the corner regions (e.g., 10 pixels away from the corners)
    corner_size = 10;
    
    % Extract four ROIs from the currentHeatmap at the corners
    top_left_corner = maxHeatmapProjection(1:corner_size, 1:corner_size);
    top_right_corner = maxHeatmapProjection(1:corner_size, end - corner_size + 1:end);
    bottom_left_corner = maxHeatmapProjection(end - corner_size + 1:end, 1:corner_size);
    bottom_right_corner = maxHeatmapProjection(end - corner_size + 1:end, end - corner_size + 1:end);
    
    % Define corner regions
    corner_regions = [top_left_corner(:); top_right_corner(:); bottom_left_corner(:); bottom_right_corner(:)];
    
    % Compute background standard deviation
    background_std = std(corner_regions);
    
    % Check if the mean values are similar (within a tolerance)
    mean_tolerance = 0.1; % Adjust the tolerance as needed
    if abs(mean_top_left - mean_top_right) < mean_tolerance && ...
       abs(mean_top_left - mean_bottom_left) < mean_tolerance && ...
       abs(mean_top_left - mean_bottom_right) < mean_tolerance
        % The corner ROIs have similar mean values, use it as the background estimate
        background_estimate = mean(mean_values);
    else
        % Find the corner ROI with the biggest deviation from the mean
        [~, max_deviation_idx] = max(abs(mean_values - mean(mean_values)));
    
        % Remove the ROI with the biggest deviation
        mean_values(max_deviation_idx) = [];
    
        % Use the mean value of the remaining corner ROI as the background estimate
        background_estimate = mean(mean_values);
    
        % Display Warning about background issues
        disp('Warning: Issue with background ROI detected; removed ROI with the biggest deviation from the mean');
    end  
    
    
    
    % Initialize cell array to store labeled regions for each time point
    labeledRegionsCell = cell(1, numel(heatmaps));
    regionStatsCell = cell(1, numel(heatmaps));
    
    % Counter to assign unique identifiers to regions
    regionIDCounter = 0;
    
    % fig1 = figure;
    
    % Iterate through each heatmap in the cell array and identify calcium
    % flashes based on previous background estimate
    for k = 1:numel(heatmaps)
        % Get the current heatmap
        currentHeatmap = heatmaps{k};
        % currentHeatmap = tiff_stack(:,:,k);
    
        % Generate a binary mask for regions with a change rate above
        % background and removing unwanted objects
        binaryMask = currentHeatmap > background_estimate + nDeviation * background_std;
        binaryMask = imclose(binaryMask, nhoodClose);
        binaryMask = imerode(binaryMask, nhoodErod);
        binaryMask = bwpropfilt(binaryMask, 'Area', [minArea maxArea]);
    
        % Identify connected components (regions) in the binary mask
        labeledRegions = bwlabel(binaryMask);
        regionStats = regionprops(labeledRegions, 'Centroid', 'Circularity', 'Orientation', 'Eccentricity', 'Area');
    
    % Assign unique identifiers to each labeled region
    for l = 1:numel(regionStats)
        % Get the current region's binary mask
        currentRegionMask = labeledRegions == l;
        
        % Assign the current region a unique identifier
        regionIDCounter = regionIDCounter + 1;
        labeledRegions(currentRegionMask) = regionIDCounter;
        
    %     % Display the image with the current RegionID
    %     imshow(label2rgb(labeledRegions, 'jet', 'k'));
    %     
    %     Add RegionID as text to the centroid of the current region
    %     currentCentroid = regionStats(i).Centroid;
    %     text(currentCentroid(1), currentCentroid(2), num2str(regionIDCounter), 'Color', 'white', 'FontSize', 12, 'FontWeight', 'bold');
    %     
    %     drawnow;
    % 
    % %     Optionally, you can pause or wait for a key press between clusters
    %     pause(1);
    %     waitforbuttonpress;
    
        % Store labeled regions and region stats for this time point
        labeledRegionsCell{k} = struct('LabeledRegions', labeledRegions, 'RegionID', regionIDCounter);
        
    end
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
    combinedLabeledRegions = zeros([stackHeight*ScaleFact, stackWidth*ScaleFact]); % Initialize with zeros

   for k = 1:numel(heatmaps)
        if ~isempty(labeledRegionsCell{k})
        combinedLabeledRegions = combinedLabeledRegions + labeledRegionsCell{k}.LabeledRegions ;
        end
   end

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


    % fig2 = figure;
 
    %     imshow(label2rgb(combinedLabeledRegions, 'jet', 'k'));
    %     hold on;
    % 
    %     % Check if Centroid is not empty before plotting
    %     if ~isempty(regionStatsCell{k}) 
    %         centroid = regionStatsCell{k}.Centroid;
    %         % Plot dots at centroid positions
    %         scatter(centroid(:, 1), centroid(:, 2), 50, 'w', 'filled');
    %     end
    %     drawnow;
    
    
    % hold off;
    % 
    % % Add labels to the plot
    % xlabel('X-axis');
    % ylabel('Y-axis');
    % title('Centroid Positions on Labeled Regions');
    
    %% cluster analysis on all centroids
    
    % Perform cluster analysis on all centroids
%     fig3 = figure;
    
    % Specify the number of replicates for k-means
    numReplicates = 10;
    
    % Initialize variables to store the results of multiple runs
    bestIdx = [];
    bestC = [];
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
            if ~isempty(labeledRegionsCell{k})
                % Extract RegionID and labeled regions from labeledRegionsCell{k}
                labeledRegionsID = [labeledRegionsCell{k}.RegionID];
                labeledRegions = labeledRegionsCell{k}.LabeledRegions;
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
    
        % Store the binary image for the current cluster
        cluster{clusterIndex} = clusterBinaryImage;
    
    
    
    
    end
      
    
%     fig4 = figure;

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
    
%     % Display the combined RGB image
%     imshow(uint8(combinedCluster));
%     hold on
%     % Plot dots at centroid positions of the remaining regions
%     plot(C(:,1),C(:,2),'wx','MarkerSize',15,'LineWidth',3);
%     
%     for clusterIndex = 1:numClusters
%         % Display cluster number at its centroid position
%         text(C(clusterIndex, 1), C(clusterIndex, 2), num2str(clusterIndex), ...
%                 'Color', 'w', 'FontSize', 20,'FontWeight','bold', 'HorizontalAlignment', 'left', 'VerticalAlignment', 'middle');
%     end
%     
%     hold off;
%     title('Clusters with Centroid Labels');   
    
    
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
    intensity_values = [intensity_values.HeatmapIntensityData];
    numRegions = size(intensity_values, 1);
    
    
    % Set up a colormap for line colors
    colors = colormap(cool(numRegions));
    
    fig7 = figure;
    
    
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
    
    
%     saveas(fig4, fullfile(output_folder, 'Ca_Clusters.png'));
    saveas(fig6, fullfile(output_folder, 'Ca_flashes.png')); 
    saveas(fig7, fullfile(output_folder, 'Ca_Plot.png'));

    % Save the variables to a Matlab file
    fileName1 = strrep(tiff_files(i).name(1:end-4), '.', ''); % remove file extension and any dots in the file name
    fileName1 = [fileName1, '_Ca_Data.mat']; % ads the Ca_Data.mat extension   
    fileName1 = fullfile(output_folder, fileName1); % combine file name with folder name   
    save(fileName1, 'time','pixelsPerMicrometer','intensity_dataCell','regionStatsCell',"maxChangeValue",'numClusters')
    
    % Add annotations to the saved variables
    info.time = 'Time vector defined by the user given time interval and max image number';
    info.pixelsPerMicrometer = 'Conversion factor for the pixel to micrometer transformation';
    info.intensity_dataCell = ['Cell structure with fields (HeatmapIntensity, DataTiffIntensityData)' ...
        ' corresponding to the analyzed region over either the code generated heatmaps' ...
        'or the original imported tiff stack files'];
    info.regionStatsCell  = ['Cell structure with the fields (Centroid, Circularity, Orientation, Eccentricity, Area) from the regionprops analysis of the identified regions. fields (LabeledRegions, RegionID) corresponding to ' ...
        ' and a unique identifier for each region'];
    info.numCluster = 'number of user defined cluster/regions to be found';
   
    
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
    disp([num2str(delta) 'seconds']);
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

