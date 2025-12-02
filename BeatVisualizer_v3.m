%%Matlab script for visualizing Calcium imaging
%
%The script requires individual image files tif or jpg in an seperate
%folder. It outputs an avi video file with (default name out.avi) the intensity values over time as well as a vector map of 
%the intensity value changes over time.
%
%Written by: Markus Merk
%Date: 10 Aug. 2021 

%% Preamble
clearvars;
close all;


%Set initial directroy
inFold = 'E:\\My UCSB\\Streichan Lab\\Images';

%Load Calcium images
root = uigetdir(inFold, "Select Folder of Calcium images"); %Ask user for input folder
cd(root); %Change directory
ds = imageDatastore(root,'FileExtensions',{'.tif','.tiff'});  
% img = readall(ds);
% maxVal = max(max(img{1,1}));
FileNames = vertcat(ds.Files);
FileNameNoExt = cell(size(FileNames));
for i=1:numel(ds.Files)
[folder, baseFileNameNoExt, ext] = fileparts(FileNames{i,1});
FileNameNoExt{i} = baseFileNameNoExt;
end
%Define Parameters
timeIncr = 0.032; % Adjust this value based on your images
% Determine the number of significant decimal places in timeIncr
numDecimalPlaces = numel(regexp(sprintf('%.15f', timeIncr), '[1-9]'));
% Determine the scale (e.g., pixels per micrometer)
pixelsPerMicrometer = 1/3.75;  % Adjust this value based on your images
% Calculate the length of the scale bar in pixels
scaleLengthMicrometer= 100;  % Adjust this value based on your needs
scaleLengthPixels = scaleLengthMicrometer * pixelsPerMicrometer;

% %Load Mask images
% rootMask = uigetdir(inFold, "Select Folder of Segmented images"); %Ask user for input folder
% ds = imageDatastore(rootMask,'FileExtensions',{'.jpg','.tiff'});  
% mask = readall(ds);
%% Main Code



tic;
for i=1:numel(ds.Files)
% Read the TIFF stack image
tiff_stack = tiffreadVolume(ds.Files(i));
firstFrame = tiff_stack(:, :, 1);

% Define time vector


time = linspace(1,size(tiff_stack,3)*timeIncr,size(tiff_stack,3)); % Adjust this according to your data
% [x,y]=size(firstFrame);
% X=1:x;
% Y=1:y;
% [xx,yy]=meshgrid(Y,X);
% sumdz = zeros(size(xx));

% Structuring element neighborhood for imerode function, specified as a matrix of 0s and 1s.
nhood =  [0 1 0; 1 1 1; 0 1 0];   

% Calculate Background and define Region of flashes based on max heatmap
% projection
% Define the size of the corner regions (e.g., 10 pixels away from the corners)
corner_size = 10;

% Extract four ROIs from the currentHeatmap at the corners
top_left_corner = firstFrame(1:corner_size, 1:corner_size);
top_right_corner = firstFrame(1:corner_size, end - corner_size + 1:end);
bottom_left_corner = firstFrame(end - corner_size + 1:end, 1:corner_size);
bottom_right_corner = firstFrame(end - corner_size + 1:end, end - corner_size + 1:end);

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
    


% Assuming tiff_stack and background_estimate are already defined

CorrImage = tiff_stack - background_estimate;
maxCorrImage = max(CorrImage, [], 3);
maxValue = max(maxCorrImage, [], 'all');
pixelIntensity = squeeze(CorrImage);  % Replace x and y with the pixel coordinates

% Using costume fitcurvedemoPlusB to correct for photobleaching
% xdata = time;
% ydata = CorrImage;
% 
% % Fit model
% [estimates, model] = fitcurvedemoPlusB(xdata, ydata);
% 
% % Store estimates and fitted curve for later use
% % estimatesArray(n, :) = estimates;
% [~, FittedCurvePlusB] = model(estimates);
% % FittedCurvesArray(:, n) = FittedCurvePlusB;
% 
% % Correct for bleaching by calculation ratio
% CorrImage = ydata ./ FittedCurvePlusB;

% %% Photobleaching correction based on the Exponential fit model
% % Example code for parallelized photobleaching correction using parfor
% imageStackSize = size(CorrImage);
% % Initialize corrected image stack
% PhBCorrImage = zeros(imageStackSize);
% 
% % Parallelize the loop through all rows
% parfor x = 1:imageStackSize(1)
%     % Extract intensity profiles for all pixels in the row
%     pixelIntensities = squeeze(CorrImage(x, :, :));
% 
%     % Initialize an array to store the corrected intensity profiles
%     correctedPixelIntensities = zeros(size(pixelIntensities));
% 
%     % Loop through all pixels in the row
% % Loop through all pixels in the row
%     for y = 1:imageStackSize(2)
%         % Extract intensity profile for the pixel at (x, y)
%         pixelIntensity = pixelIntensities(y, :);
%         
%         % Reshape the intensity profile to a vector
%         pixelIntensity = reshape(pixelIntensity, 1, []);
% 
%         % Fit an exponential decay model
%         [estimates, model] = fitExponential(time, pixelIntensity);
% 
%         % Apply the correction
%         correctedPixelIntensity = model(estimates,time);
% 
%         % Store the corrected intensity profile
%         correctedPixelIntensities(y, :) = correctedPixelIntensity;
%     end
% 
%     % Assign the corrected profiles back to PhBCorrImage
%     PhBCorrImage(x, :, :) = correctedPixelIntensities;
% end
% CorrImage = PhBCorrImage;
% disp('Photobleaching correction done!');
% %% 



% Calculate Signal-to-Noise Ratio (SNR)
% noiseEstimation = std(double(maxCorrImage(:)));  % You may need to refine this based on your specific data
noiseEstimation = background_std;
SNR = maxValue / noiseEstimation;

% Create the 'jet' colormap
cmap = jet(256);

% Set the black value cutoff based on SNR
blackCutoff = SNR * 2;  % Adjust this factor as needed

% Replace the blue colors with black up to the blackCutoff
cmap(1:round(blackCutoff), 3) = 0;  % Set only the blue channel to zero

% figure;
% % Display the Corrected image (CorrImage) with the modified colormap
% imshow(maxCorrImage, 'Colormap', cmap);
% 
% % Apply the modified colormap to the image
% colormap(gca, cmap);
% clim([0 maxValue]);
% 
% % Additional settings for visualization
% colorbar;  % Show colorbar
% title('Corrected Image with Modified Colormap');

videoFileName = [FileNameNoExt{i} '.avi'];
video1 = VideoWriter(videoFileName, 'Motion JPEG AVI');
open(video1);

hfig = figure('visible', 'off');

% Define the position and thickness of the scale bar
scaleBarX = size(tiff_stack, 1)-scaleLengthMicrometer;  % X-coordinate of the scale bar based on scaleLengthMicrometer
scaleBarY = size(tiff_stack, 2)- (scaleLengthMicrometer/10);  % Y-coordinate of the scale bar based on scaleLengthMicrometer
scaleBarThickness = 5;  % Thickness of the scale bar

for s = 1:size(tiff_stack, 3)    
    

    % Display the image with the modified colormap
    imshow(CorrImage(:,:,s), 'Colormap', cmap);
    colormap(gca, cmap);
    clim([0 maxValue]);
    % Display the scale bar as a rectangle
    rectangle('Position', [scaleBarX, scaleBarY, scaleLengthPixels, scaleBarThickness], 'FaceColor', 'w', 'EdgeColor','w','LineWidth', 2);
    
    % Add a label for the scale
    scaleLabel = sprintf('%d \\mum', scaleLengthMicrometer);
    text(scaleBarX + 200, scaleBarY - 20, scaleLabel, 'Color', 'w', 'FontSize', 16);

     % Add a time label to the top left corner
    timeLabelFormat = sprintf('%%0.%df s', numDecimalPlaces);
    timeLabel = sprintf(timeLabelFormat, time(s));
    % Calculate the position based on FontSize
    fontSize = 20; % Adjust the FontSize as needed
    positionX = 20;
    positionY = 20 + fontSize * 1.5; % Adjust the multiplier as needed
    
    % Adjust the position, font size, and other parameters as needed
    text(positionX, positionY, timeLabel, 'Color', 'w', 'FontSize', fontSize, 'FontWeight', 'bold');

    colorbar;  % Show colorbar
%     title('Corrected Ca-Image');

    % Capture the current frame for the video
    frame = getframe(hfig);
    writeVideo(video1, frame);

    % Clear the figure to avoid creating multiple figures
    clf;
end

% Close the video file
close(video1);

end
delta=toc;
 
close(video1); %close video object

disp([num2str(delta) 'seconds']);
disp('Video processing complete');


function [estimates, model] = fitExponential(time, intensity)
    % Ensure that time and intensity are of data type double
    time = double(time);
    intensity = double(intensity);

    % Fit an exponential decay model
    start_point = [max(intensity), min(intensity), 1];
    model = @(params, t) params(2) + params(1) * exp(-params(3) * t);
    options = optimset('MaxFunEvals', 1e14, 'MaxIter', 1e2);
    
    % Anonymous function for optimization
    objectiveFunction = @(params) sum((model(params, time) - intensity).^2);
    
    % Call fminsearch with the objective function
    estimates = fminsearch(objectiveFunction, start_point, options);
end