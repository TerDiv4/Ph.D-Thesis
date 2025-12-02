% Preamble
clearvars;
close all;

% Set initial directory
inFold = 'E:\\My UCSB\\Streichan Lab\\Images';

% Load Calcium images
root = uigetdir(inFold, "Select Folder of Calcium images"); % Ask user for input folder
cd(root); % Change directory

% Select the multi-time point Fluorescent TIFF stack image
[ImageFile,ImagePath,~] = uigetfile({'*.tif'}, 'Select the Fluorescent Image stack');
cd(ImagePath); %Change directory

% Load the multi-time point TIFF stack image
image_stack = tiffreadVolume(ImageFile);
df = imageDatastore(ImagePath,'FileExtensions',{'.tif'}); 
[folder, baseFileNameNoExt, ext] = fileparts(df.Files);
% Create a subfolder for bleach-corrected frames
outputFolder = fullfile(root, 'BleachCorrectedFrames');
if ~exist(outputFolder, 'dir')
    mkdir(outputFolder);
end
%% Main 

% Define parameters
threshold = 10;  % Adjust this threshold for intensity change detection

% Initialize variables to store individual frames
individual_frames = cell(0, 1);
time_points = [];

% Loop through the loaded images
num_images = size(image_stack, 3); % Updated to get the number of frames correctly
current_frame = 1;
frame_start = 1;

while current_frame <= num_images
    % Detect intensity drop and raise to separate frames
    while current_frame < num_images
        % Calculate intensity change between consecutive frames
        intensity_change = max(max(image_stack(:, :, current_frame + 1))) - max(max(image_stack(:, :, current_frame)));
        
        % Check if the intensity change exceeds the threshold
        if intensity_change > threshold
            break;
        end
        
        current_frame = current_frame + 1;
    end
    % Calculate the duration for the current frame based on the detected change
    frame_duration = (current_frame - frame_start + 1) * 1;  % Adjust the multiplier as needed
    
    % Label the time point for the current frame
    time_point = (frame_start - 1) * frame_duration;
    
    % Store the individual frame and its time point
    individual_frames{end + 1} = image_stack(frame_start:current_frame);
    time_points = [time_points, time_point];
    
    % Move to the next frame after the waiting period
    frame_start = current_frame + 1;
    current_frame = frame_start;
end

% Apply bleach correction based on exponential fit to each frame
for i = 1:numel(individual_frames)
    frame = individual_frames{i};
    [h, w, ~,num_frames] = size(frame);
    
    % Calculate the average intensity across all pixels in the frame
    avg_intensity = mean(frame(:));
    
      % Calculate the time points for this frame
    t = (0:frame_duration:(num_frames - 1) * frame_duration)';

        % Ensure t and frame(:) have the same number of rows
    if length(t) ~= num_frames
        error('Mismatch in the number of time points and frames.');
    end
    
    
    % Define the exponential fit function
    f = fittype('a*exp(-b*x) + c', 'independent', 'x', 'dependent', 'y');
    
    % Fit the exponential decay curve
    fit_result = fit(t, double(frame(:)) - avg_intensity, f);
    
    % Apply bleach correction to the frame
    corrected_frame = reshape(fit_result(t) + avg_intensity, [h, w, 3, length(t)]);
    
    % Save the bleach-corrected frame as a TIFF stack
    outputFileName = fullfile(outputFolder, ['Frame_', num2str(i, '%04d'), '.tif']);
    for j = 1:size(corrected_frame, 4)
        imwrite(uint16(corrected_frame(:, :, :, j)), outputFileName, 'WriteMode', 'append', 'Compression', 'none');
    end
end
