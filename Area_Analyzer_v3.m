%% Preamble
clearvars;
close all;

% Set initial directory
inFold = 'E:\\My UCSB\\Streichan Lab\\Images';

% Get the number of time points from the user
prompt = {'Enter the number of time points:'};
dlgtitle = 'Time points';
dims = [1 35];
definput = {'1'};
answerTP = inputdlg(prompt, dlgtitle, dims, definput);
num_time_points = str2double(answerTP{1});

% Get the number of treatment groups from the user
prompt = {'Enter the number of treatment groups:'};
dlgtitle = 'Input';
dims = [1 35];
definput = {'1'};
answerTG = inputdlg(prompt, dlgtitle, dims, definput);
num_groups = str2double(answerTG{1});
group_names = cell(num_groups, 1);

% Area thresholds
minArea = 10^4; 
maxArea = 10^7; 

% Disk-shaped structuring element for imclose
se = strel('disk', 10);

%% Main Code
for i = 1:num_groups
    % Get treatment group name
    prompt = sprintf('Enter the name of treatment group %d:', i);
    group_names{i} = char(inputdlg(prompt, dlgtitle, dims));
     
    for j = 1:num_time_points
        % Get time point name
        prompt = sprintf('Enter the name of the time point %d:', j);
        timePoint_names{j} = char(inputdlg(prompt, dlgtitle, dims));
        
        % Load Mask images
        text = sprintf('Select Folder of Mask images for timepoint: %s', timePoint_names{j});
        root = uigetdir(inFold, text);
        inFold = root;
        cd(root); % Change directory
        
        % Check if folder exists
        if ~isfolder(root)
            errorMessage = sprintf('Error: The following folder does not exist:\n%s', root);
            uiwait(warndlg(errorMessage));
            return;
        end
        
        % Get list of all files in the folder with the desired file name pattern
        filePattern = fullfile(root, '*.tif');
        theFiles = dir(filePattern);

        for k = 1:length(theFiles)
            baseFileName = theFiles(k).name;
            fullFileName = fullfile(root, baseFileName);
            fprintf(1, 'Now reading %s\n', fullFileName);
            
            img = imread(fullFileName);
            binaryImage = imbinarize(img);
            
            % Remove objects touching the border
            binaryImage = imclearborder(binaryImage);
            
            % Find connected components
            binaryImage = imclose(binaryImage, se);
            binaryImage = imfill(binaryImage,"holes");
            binaryImage = logical(binaryImage);
            binaryImage = bwpropfilt(binaryImage, 'Area', [minArea, maxArea]);
            
            % Identify connected components in the binary mask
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
            end
            
            index = (j-1) * length(theFiles) * num_groups + (k-1) * num_groups + i;
            % Store labeled regions and region stats for this time point
            labeledRegionsAll(index).LabeledRegions = labeledRegions;
            labeledRegionsAll(index).RegionID = regionIDCounter;
            regionStatsAll{index} = regionStats;
            group_all{index} = char(group_names{i});
            timePoint_all{index} = char(timePoint_names{j});
        end
    end
end

%% Calculate mean area and standard deviation, then plot
meanAreas = zeros(num_time_points, num_groups);
stdAreas = zeros(num_time_points, num_groups);
allAreas = cell(num_time_points, num_groups);  % Store individual areas

for i = 1:num_groups
    for j = 1:num_time_points
        areas = [];
        for k = 1:length(regionStatsAll)
            if strcmp(group_all{k}, group_names{i}) && strcmp(timePoint_all{k}, timePoint_names{j})
                stats = regionStatsAll{k};
                areas = [areas; [stats.Area]'];
            end
        end
        allAreas{j, i} = areas;  % Store individual areas
        if ~isempty(areas)
            meanAreas(j, i) = mean(areas);
            stdAreas(j, i) = std(areas);
        else
            meanAreas(j, i) = NaN; % Handle cases where no areas are found
            stdAreas(j, i) = NaN;
        end
    end
end

% Define the colors using 'cool' colormap
colors = cool(num_groups);

% Plotting the mean area for each treatment group in subfigures with std error bars and individual points
figure;
for i = 1:num_groups
    subplot(ceil(num_groups/2), 2, i);
    hold on;
    % Plot individual data points in black
    for j = 1:num_time_points
        scatter(repmat(j, size(allAreas{j, i})), allAreas{j, i}, 'k');
    end
    % Plot bar graph with error bars
    bar(1:num_time_points, meanAreas(:, i), 'FaceColor', colors(i, :), 'EdgeColor', 'none', 'BarWidth', 0.6);
    errorbar(1:num_time_points, meanAreas(:, i), stdAreas(:, i), 'k.', 'LineWidth', 1.5);
    title(['Mean Area Over Time for ', group_names{i}]);
    xlabel('Time Point');
    ylabel('Mean Area');
    xticks(1:num_time_points);
    xticklabels(timePoint_names);
    hold off;
end

% % Plotting all treatment groups together in one figure with std error bars and individual points
% figure;
% hold on;
% % Plot individual data points in black
% for i = 1:num_groups
%     for j = 1:num_time_points
%         scatter(repmat(j, size(allAreas{j, i})), allAreas{j, i}, 'k');
%     end
% end
% % Plot bar graph with error bars
% h = gobjects(num_groups, 1);  % Preallocate array for plot handles
% for i = 1:num_groups
%     h(i) = bar(1:num_time_points, meanAreas(:, i), 'FaceColor', 'none', 'EdgeColor', colors(i, :), 'LineWidth', 1.5, 'BarWidth', 0.6);
%     errorbar(1:num_time_points, meanAreas(:, i), stdAreas(:, i), 'Color', colors(i, :), 'LineStyle', 'none', 'LineWidth', 1.5);
% end
% title('Mean Area Over Time for All Treatment Groups');
% xlabel('Time Point');
% ylabel('Mean Area');
% xticks(1:num_time_points);
% xticklabels(timePoint_names);
% legend(h, group_names);  % Only include handles for the mean lines
% hold off;

% Plotting all treatment groups together in one figure with std error bars and individual points
figure;
hold on;
grid on; % Add grid lines

barWidth = 0.5 / num_groups;  % Adjust the width of each bar
groupOffset = linspace(-0.4, 0.4, num_groups);  % Offset for each group
group_spacing = 0.6; % Spacing between groups of bars
h = gobjects(num_groups, 1); % Preallocate array for plot handles

for i = 1:num_groups
    x = 1:num_time_points;
    % Calculate the x-coordinates for bars and error bars
    x = x + groupOffset(i) * (bar_width + group_spacing);
    
    % Plot individual data points in black
    for j = 1:num_time_points
        scatter(repmat(x(j), size(allAreas{j, i})), allAreas{j, i}, 'k');
    end
    
    % Plot bar graph with error bars
    h(i) = bar(x, meanAreas(:, i), barWidth, 'FaceColor', 'none', 'EdgeColor', colors(i, :), 'LineWidth', 1.5);
    errorbar(x, meanAreas(:, i), stdAreas(:, i), 'Color', colors(i, :), 'LineStyle', 'none', 'LineWidth', 1.5);
end

title('Mean Area Over Time for All Treatment Groups');
xlabel('Time Point');
ylabel('Mean Area');
xticks(1:num_time_points);
xticklabels(timePoint_names);

% Adjust legend to represent each treatment group
legend(h, group_names);
hold off;
set(gca, 'XLim', [0.5, num_time_points + 0.5]); % Set x-axis limits to use the whole figure window
%% ANOVA and Post-Hoc Test
% Flatten the data into a single vector
allAreas_flat = [];
group_flat = [];
timePoint_flat = [];

for i = 1:num_groups
    for j = 1:num_time_points
        areas = allAreas{j, i};
        allAreas_flat = [allAreas_flat; areas];
        group_flat = [group_flat; repmat(i, size(areas))]; % Group index
        timePoint_flat = [timePoint_flat; repmat(j, size(areas))]; % Time point index
    end
end

% Convert group and time point indices to categorical
group_cat = categorical(group_flat, 1:num_groups, group_names);
timePoint_cat = categorical(timePoint_flat, 1:num_time_points, timePoint_names);

% Perform the two-way ANOVA using anovan
[p, tbl, stats] = anovan(allAreas_flat, {group_cat, timePoint_cat}, 'model', 'interaction', 'varnames', {'Group', 'TimePoint'});

% Display ANOVA table
disp('ANOVA Table:');
disp(tbl);

sigma = 0.05;
% Perform post-hoc tests if there are significant effects
if any(p < sigma)
    disp('Performing post-hoc tests...');
    figure;
    c = multcompare(stats, 'Dimension', [1 2], 'CType', 'bonferroni'); % Bonferroni correction
    disp('Post-hoc test results:');
    disp(c);
else
    disp('No significant effects found, no post-hoc tests needed.');
end

%% Save Data
figHandles = findall(0,'Type','figure'); 

% Prompt the user to enter a file name
fileName = input('Please enter the file name: ', 's');

for i=1:numel(figHandles)
    fileNameFig = strcat(fileName,"_Fig"+i,".jpg");
    fileNameFig = strcat(inFold,fileNameFig);
    exportgraphics(figHandles(i),fileNameFig);
end
