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

% Define time increaments per frame in s
timeIncr = 0.0347; % Adjust this value based on your images


% Determine the scale (e.g., pixels per micrometer)
pixelsPerMicrometer = 1/1.1;  % Adjust this value based on your images


% Initialize the dimensions of the image stack (to be determined)
stackWidth = 0; % Width of the stack
stackDepth = 0; % Depth (number of frames) of the stack

%% Main Code
tic;
% Loop through each TIFF file in the input directory
for i = 1:length(tiff_files)
    
  % Create a new folder for the current TIFF stack
    output_folder = fullfile(input_dir, sprintf('Result_Tiff%d', i));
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

% Calculate the length of the scale bar in pixels
scaleLengthMicrometer= 500;  % Adjust this value based on your needs
scaleLengthPixels = scaleLengthMicrometer * pixelsPerMicrometer;

% Define the position and thickness of the scale bar
scaleBarX = stackWidth-500;  % X-coordinate of the scale bar
scaleBarY = stackHeight-50;  % Y-coordinate of the scale bar
scaleBarThickness = 5;  % Thickness of the scale bar


% Calculate Background and define Region of flashes based on max heatmap
% projection
% Define the size of the corner regions (e.g., 10 pixels away from the corners)
    corner_size = 10;
    
    % Extract four ROIs from the currentHeatmap at the corners
    top_left_corner = maxHeatmapProjection(1:corner_size, 1:corner_size);
    top_right_corner = maxHeatmapProjection(1:corner_size, end - corner_size + 1:end);
    bottom_left_corner = maxHeatmapProjection(end - corner_size + 1:end, 1:corner_size);
    bottom_right_corner = maxHeatmapProjection(end - corner_size + 1:end, end - corner_size + 1:end);
    
    % Calculate the mean values for each corner region
    mean_top_left = mean(top_left_corner(:));
    mean_top_right = mean(top_right_corner(:));
    mean_bottom_left = mean(bottom_left_corner(:));
    mean_bottom_right = mean(bottom_right_corner(:));
    
    % Create an array of mean values
    mean_values = [mean_top_left, mean_top_right, mean_bottom_left, mean_bottom_right];
    
    % Check if the mean values are similar (within a tolerance)
    mean_tolerance = 0.1; % Adjust the tolerance as needed
    if abs(mean_top_left - mean_top_right) < mean_tolerance && ...
       abs(mean_top_left - mean_bottom_left) < mean_tolerance && ...
       abs(mean_top_left - mean_bottom_right) < mean_tolerance
        % The corner ROIs have similar mean values, use it as the background estimate
        mean_Values = mean([mean_top_left, mean_top_right, mean_bottom_left, mean_bottom_right]);
        background_estimate = mean(mean_values);
        background_std = std(mean_values);
    else
        % Find the corner ROI with the biggest deviation from the mean
        [~, max_deviation_idx] = max(abs(mean_values - mean(mean_values)));
    
        % Remove the ROI with the biggest deviation
        mean_values(max_deviation_idx) = [];
    
        % Use the mean value of the remaining corner ROI as the background estimate
        background_estimate = mean(mean_values);
        background_std = std(mean_values);

        % Display Warning about background issues
        disp('Warning: Issue with background ROI detected removed ROI with biggest deviation from the mean');
    end
    
        % Generate a binary mask for regions with a change rate above background
        binaryMask = maxHeatmapProjection > background_estimate + 2 * background_std; 
        binaryMask = imclose(binaryMask,nhoodClose);
        binaryMask = imerode(binaryMask,nhoodErod);
%         Mask = watershed(binaryMask);
%         binaryMask(Mask == 0) = 0;
        binaryMask = bwpropfilt(binaryMask,'Area',[2000 10^6]); % Extract flashes between 1000-10^6 pixels with highest area

        % Identify connected components (regions) in the binary mask
        labeledRegions = bwlabel(binaryMask);

        % regionprops is used to extract the centroid coordinates of each labeled region.
        stats = regionprops(labeledRegions, "Centroid","Circularity","Orientation","Eccentricity","Area");

        % Compute the center of the region for each time point
        center(t,:) = props.Centroid;
        area(t,:) = props.Area;
        circularity(t,:) = props.Circularity;
        orientation(t,:) = props.Orientation;
        eccentricity(t,:) = props.Eccentricity;

        % Label regions with unique colors and add text labels to each region using insertText
        regionLabels = cellfun(@(x) ['Region ' num2str(x)], num2cell(1:length(stats)), 'UniformOutput', false);
        labeledImage = insertText(label2rgb(labeledRegions,'cool','w'), ...
            cat(1, stats.Centroid), regionLabels, 'FontSize', 35,'TextColor', 'black', 'BoxOpacity', 0);

% Iterate through each heatmap in the cell array
for k = 1:numel(heatmaps)
    % Get the current heatmap
    currentHeatmap = heatmaps{k};
%     currentHeatmap = tiff_stack(:,:,k);
        % Measure intensity values over time for each region
        regionData = measureIntensityOverTime(currentHeatmap, labeledRegions);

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

        combo = imfuse(labeledImage,maxHeatmapProjection,'blend');
        imshow(combo);

      % Display the scale bar as a rectangle
        hold on;
        rectangle('Position', [scaleBarX, scaleBarY, scaleLengthPixels, scaleBarThickness], 'FaceColor', 'k', 'EdgeColor','k','LineWidth', 2);
        hold off;
        
        % Add a label for the scale
        scaleLabel = sprintf('%d \\mum', scaleLengthMicrometer);
        text(scaleBarX + 180, scaleBarY - 20, scaleLabel, 'Color', 'k', 'FontSize', 16);
        
        % Ensure that the aspect ratio of the image is not distorted
        daspect([1 1 1]);  % Set the aspect ratio to be equal

        % Add a marker at the position of the maximum change
        hold on;
        rectangle('Position', [maxChangeCol, maxChangeRow, 40, 40], 'EdgeColor', 'r', 'LineWidth', 2);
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
