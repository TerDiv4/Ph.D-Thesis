%% Preamble
clearvars;
% close all;


% Ask the user for the input directory containing the TIFF stack images
input_dir = uigetdir('', 'Select the input directory');

% Get a list of all TIFF files in the input directory
tiff_files = dir(fullfile(input_dir, '*.tif'));

% Loop through each TIFF file in the input directory
for i = 1:length(tiff_files)
    % Read the TIFF stack image
    tiff_stack = tiffreadVolume(fullfile(input_dir, tiff_files(i).name));
    
    % Get the dimensions of the TIFF stack image
    [height, width, num_slices] = size(tiff_stack);
    
    % Determine the number of channels based on the size of the third dimension
    num_channels = mod(num_slices / 5);
    
    % Create separate TIFF stack images for each channel
    channel_stacks = cell(1, num_channels);
    
    % Loop through each slice in the TIFF stack image and assign it to the corresponding channel
    for j = 1:num_slices
        % Determine the channel number based on the slice number
        channel_num = mod(j, num_channels);
        if channel_num == 0
            channel_num = num_channels;
        end
        
        % Assign the slice to the corresponding channel stack
        channel_stacks{channel_num}(:,:,ceil(j/num_channels)) = tiff_stack(:,:,j);
    end
    
    % Save the separate TIFF stack images in the input directory
    for k = 1:num_channels
        saveChannelAsTIFF(input_dir, tiff_files(i).name, channel_stacks{k}, k);
    end
end

function saveChannelAsTIFF(input_dir, original_name, channel_stack, channel_num)
    % Construct the output TIFF file name
    tiff_name = sprintf('%s_channel%d.tif', original_name(1:end-4), channel_num);
    
    % Create a new TIFF file for the current channel
    tiff_file = Tiff(fullfile(input_dir, tiff_name), 'w');
    
    % Set the TIFF tags
    tiff_file.setTag('Photometric', Tiff.Photometric.MinIsBlack);
    tiff_file.setTag('Compression', Tiff.Compression.None);
    tiff_file.setTag('BitsPerSample', 8);
    tiff_file.setTag('SamplesPerPixel', 1);
    tiff_file.setTag('SampleFormat', Tiff.SampleFormat.UInt);
    tiff_file.setTag('PlanarConfiguration', Tiff.PlanarConfiguration.Chunky);
    
    % Set the ImageLength and ImageWidth tags based on the dimensions of the channel stack
    tiff_file.setTag('ImageLength', size(channel_stack, 1));
    tiff_file.setTag('ImageWidth', size(channel_stack, 2));
    
    % Write slices to the TIFF file
    for j = 1:size(channel_stack, 3)
        tiff_file.write(channel_stack(:,:,j));
        tiff_file.writeDirectory();
    end
    
    % Close the TIFF file
    tiff_file.close();
end
