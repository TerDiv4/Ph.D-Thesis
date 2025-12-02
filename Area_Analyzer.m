%% Preamble
clearvars;
close all;


%Set initial directroy
inFold = 'E:\\My UCSB\\Streichan Lab\\Images';

% Get the number of time points from the user
prompt = {'Enter the number of time points:'};
dlgtitle = 'Time points';
dims = [1 35];
definput = {'1'};
answerTP = inputdlg(prompt,dlgtitle,dims,definput);
num_time_points = str2double(answerTP{1});



% Prompt the user to input the number and names of treatment groups
prompt = {'Enter the number of treatment groups:'};
dlgtitle = 'Input';
dims = [1 35];
definput = {'1'};
answerTG = inputdlg(prompt, dlgtitle, dims, definput);
num_groups = str2double(answerTG{1});
group_names = cell(num_groups,1);



% Specify the area threshold
minArea = 10^4; 
maxArea = 10^7; 
% disk-shaped structuring element with pixel value 10 for imclose
se = strel('disk',10);

%% Main code
for i = 1:num_groups    % Loop over each treatment group

    prompt = sprintf('Enter the name of treatment group %d:', i);
    group_names{i} = char(inputdlg(prompt, dlgtitle, dims));
     
    for j = 1:num_time_points   % Loop over each time point and replicate
        
        
        %Load Mask images
        root = uigetdir(inFold, "Select Folder of Mask images for timepoint:"+); %Ask user for input folder
        cd(root); %Change directory
        
        % Check to make sure that folder actually exists.  Warn user if it doesn't.
        if ~isfolder(root)
          errorMessage = sprintf('Error: The following folder does not exist:\n%s', root);
          uiwait(warndlg(errorMessage));
          return;
        end
        
        % Get a list of all files in the folder with the desired file name pattern.
        filePattern = fullfile(root, '*.tif'); % Change to whatever pattern you need.
        theFiles = dir(filePattern);


        for k = 1 : length(theFiles)
          baseFileName = theFiles(k).name;
          fullFileName = fullfile(root, baseFileName);
          fprintf(1, 'Now reading %s\n', fullFileName);
          
          img = imread(fullFileName);
          binaryImage = imbinarize(img);
          
          % Remove objects touching the border
          binaryImage = imclearborder(binaryImage);
          
          % Find connected components
          binaryImage = imclose(binaryImage,se);
          binaryImage = bwpropfilt(binaryImage, 'Area', [minArea maxArea]);
            
          % Identify connected components (regions) in the binary mask
          labeledRegions = bwlabel(binaryImage);
          regionStats = regionprops(labeledRegions, 'Centroid', 'Circularity', 'Orientation', 'Eccentricity', 'Area'); 
        
          regionIDCounter = 0;
        
            % Assign unique identifiers to each labeled region
            for l = 1:numel(regionStats)
                % Get the current region's binary mask
                currentRegionMask = labeledRegions == l;
                
                % Assign the current region a unique identifier
                regionIDCounter = regionIDCounter + 1;
                labeledRegions(currentRegionMask) = regionIDCounter;
                
                % Display the image with the current RegionID
                imshow(label2rgb(labeledRegions, 'jet', 'k'));
        
                % Add RegionID as text to the centroid of the current region
                currentCentroid = regionStats(l).Centroid;
                text(currentCentroid(1), currentCentroid(2), num2str(regionIDCounter), 'Color', 'white', 'FontSize', 12, 'FontWeight', 'bold');
        
                drawnow;
        
            %     Optionally, you can pause or wait for a key press between clusters
                pause(1);
                waitforbuttonpress;
            
                % Store labeled regions and region stats for this time point
                labeledRegionsCell{k} = struct('LabeledRegions', labeledRegions, 'RegionID', regionIDCounter);
                
            end
                regionStatsCell{k} = regionStats;
        end
    end
end