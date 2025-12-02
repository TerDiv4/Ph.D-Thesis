% Preamble
clearvars;
close all;

%% 

% Ask the user for the input directory containing the TIFF stack images
input_dir = uigetdir('', 'Select the input directory');

all_files = dir(input_dir);
tiff_files = all_files(contains({all_files.name}, '.tif', 'IgnoreCase', true));

 BatchChoice = choose_binary('Do you want to batch process multiple files?','Yes','No');
 if BatchChoice == 1
     BatchProcess = 1;
 else
    BatchProcess = 0;
 end


  NumNoFlash = 0; % Define no Flash counter

% !!!!IMPORTANT!!!! ADJUST ACCORDING TO YOUR SPECIFIC IMAGE SETTINGS
% Define parameters 
ScaleFact = 1; % image scale factor value of 0.5 means half the size in the dimension x and y
% Define time increaments per frame in s
 timeIncr = 0.03; % Adjust this value based on your images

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
    imshow(firstFrame);
end