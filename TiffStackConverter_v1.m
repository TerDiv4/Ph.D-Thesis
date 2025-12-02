%% Preamble
clearvars;
% close all;


% Ask the user for the input directory containing the TIFF stack images
input_dir = uigetdir('','Select the input directory');

% Get a list of all TIFF files in the input directory
tiff_files = dir(fullfile(input_dir, '*.tif'));

% Loop through each TIFF file in the input directory
for i = 1:length(tiff_files)
    % Read the TIFF stack image
    tiff_stack = tiffreadVolume(fullfile(input_dir, tiff_files(i).name));
    
    % Get the dimensions of the TIFF stack image
    [height, width, num_slices] = size(tiff_stack);
    
    % Create separate TIFF stack images for each channel
    channel1_stack = zeros(height, width, num_slices/5, 'uint8');
    channel2_stack = zeros(height, width, num_slices/5, 'uint8');
    channel3_stack = zeros(height, width, num_slices/5, 'uint8');
    channel4_stack = zeros(height, width, num_slices/5, 'uint8');
    channel5_stack = zeros(height, width, num_slices/5, 'uint8');
    
    % Loop through each slice in the TIFF stack image and assign it to the corresponding channel
    for j = 1:num_slices
        % Determine the channel number based on the slice number
        channel_num = mod(j,5);
        if channel_num == 0
            channel_num = 5;
        end
        
        % Assign the slice to the corresponding channel stack
        eval(sprintf('channel%d_stack(:,:,ceil(j/5)) = tiff_stack(:,:,j);', channel_num));
    end
    
    % Save the separate TIFF stack images in the input directory
    tiff_name = [tiff_files(i).name(1:end-4) '_channel%d.tif'];
    for k = 1:5
        % Create a new Tiff object for the current channel
        tiff_file = Tiff(fullfile(input_dir, sprintf(tiff_name, k)), 'w');
        
        % Loop through each slice in the current channel stack and write it to the TIFF file
        for j = 1:size(eval(sprintf('channel%d_stack', k)), 3)
            % Set the TIFF tags for the current slice
            tiff_file.setTag('Photometric', Tiff.Photometric.MinIsBlack);
            tiff_file.setTag('Compression', Tiff.Compression.None);
            tiff_file.setTag('BitsPerSample', 8);
            tiff_file.setTag('SamplesPerPixel', 1);
            tiff_file.setTag('SampleFormat', Tiff.SampleFormat.UInt);
            tiff_file.setTag('ImageLength', height);
            tiff_file.setTag('ImageWidth', width);
            tiff_file.setTag('PlanarConfiguration', Tiff.PlanarConfiguration.Chunky);
            
            % Write the current slice to the TIFF file and create a new directory for the next slice
            tiff_file.write(eval(sprintf('channel%d_stack(:,:,j)', k)));
            tiff_file.writeDirectory();
        end
        
        % Close the current TIFF file
        tiff_file.close();
    end
end