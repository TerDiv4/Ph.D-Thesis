%% Preamble
clearvars;
close all;

% Set initial directory
inFold = 'E:\\My UCSB\\Streichan Lab\\Images';
dataFolder = uigetdir(inFold, "Select Data folder"); % Ask user for input folder
set(groot, 'DefaultFigureVisible', 'on');

% Extract the folder name without the path
[path, folderName, ~] = fileparts(dataFolder);
path = strcat(path,'\',folderName);
cd(path);

% Get a list of all the .mat data files in the directory
dataFiles = dir(fullfile(dataFolder, '*.mat'));

% Initialize empty arrays to store combined data
numFiles = length(dataFiles);

% First, load one file to get dimensions
data = load(fullfile(dataFolder, dataFiles(1).name));
numTimePoints = length(data.timePoints);
[~, numColumns] = size(data.IntmeanTPCor);

% Initialize arrays with correct dimensions
combined_IntmeanTPCor = NaN(numTimePoints, numColumns, numFiles);
combined_GradIntmeanTP = NaN(numTimePoints, numColumns, numFiles);
combined_Intstd = NaN(numTimePoints, numColumns, numFiles);
combined_intensity_mean = cell(numFiles, 1);
combined_maxGradIntmeanTP = NaN(numFiles, 1);
combined_mean_GradIntmeanTP = NaN(numTimePoints, numFiles);
combined_std_GradIntmeanTP = NaN(numTimePoints, numFiles);
combined_mean_Intstd = NaN(numTimePoints, numFiles);
combined_std_Intstd = NaN(numTimePoints, numFiles);
combined_mean_IntmeanTP = NaN(numTimePoints, numFiles);
combined_std_IntmeanTP = NaN(numTimePoints, numFiles);
combined_mean_area = NaN(numTimePoints, numFiles);
combined_std_area = NaN(numTimePoints, numFiles);
combined_mean_circularity = NaN(numTimePoints, numFiles);
combined_std_circularity = NaN(numTimePoints, numFiles);
combined_mean_circularity_Int = NaN(numTimePoints, numFiles);
combined_std_circularity_Int = NaN(numTimePoints, numFiles);
combined_mean_eccentricity_Int = NaN(numTimePoints, numFiles);
combined_std_eccentricity_Int = NaN(numTimePoints, numFiles);
combined_mean_orientation = NaN(numTimePoints, numFiles);
combined_std_orientation = NaN(numTimePoints, numFiles);
combined_mean_orientation_Int = NaN(numTimePoints, numFiles);
combined_std_orientation_Int = NaN(numTimePoints, numFiles);
combined_timePoints = NaN(numTimePoints, numFiles);

% Loop over all the data files and load each one
for i = 1:numFiles
    % Load the data from the .mat file
    data = load(fullfile(dataFolder, dataFiles(i).name));
    
    % Store matrices with correct dimensions (3D arrays with files as 3rd dimension)
    combined_IntmeanTPCor(:, :, i) = data.IntmeanTPCor;
    combined_GradIntmeanTP(:, :, i) = data.GradIntmeanTP;
    combined_Intstd(:, :, i) = data.Intstd;
    
    % Store cell array for intensity_mean
    combined_intensity_mean{i} = data.intensity_mean;
    
    % Store scalar
    combined_maxGradIntmeanTP(i) = data.maxGradIntmeanTP;
    
    % Store vectors
    combined_mean_GradIntmeanTP(:, i) = data.mean_GradIntmeanTP;
    combined_std_GradIntmeanTP(:, i) = data.std_GradIntmeanTP;
    combined_mean_Intstd(:, i) = data.mean_Inststd;
    combined_std_Intstd(:, i) = data.std_Inststd;
    combined_mean_IntmeanTP(:, i) = data.mean_IntmeanTP;
    combined_std_IntmeanTP(:, i) = data.std_IntmeanTP;
    combined_mean_area(:, i) = data.mean_area;
    combined_std_area(:, i) = data.std_area;
    combined_mean_circularity(:, i) = data.mean_circularity;
    combined_std_circularity(:, i) = data.std_circularity;
    combined_mean_circularity_Int(:, i) = data.mean_circularity_Int;
    combined_std_circularity_Int(:, i) = data.std_circularity_Int;
    combined_mean_eccentricity_Int(:, i) = data.mean_eccentricity_Int;
    combined_std_eccentricity_Int(:, i) = data.std_eccentricity_Int;
    combined_mean_orientation(:, i) = data.mean_orientation;
    combined_std_orientation(:, i) = data.std_orientation;
    combined_mean_orientation_Int(:, i) = data.mean_orientation_Int;
    combined_std_orientation_Int(:, i) = data.std_orientation_Int;
    
    % Store time points
    combined_timePoints(:, i) = data.timePoints';  % Transpose to make column vector
end

% Calculate means and standard deviations across all files
% For mean_IntmeanTP and std_IntmeanTP, compute the average across files
avg_mean_IntmeanTP = nanmean(combined_mean_IntmeanTP, 2);
avg_std_IntmeanTP = nanmean(combined_std_IntmeanTP, 2);

% For IntmeanTPCor, average across files for each column
avg_IntmeanTPCor = nanmean(combined_IntmeanTPCor, 3);
std_IntmeanTPCor = nanstd(combined_IntmeanTPCor, 0, 3);

% Mean of maxGradIntmeanTP
mean_maxGradIntmeanTP = nanmean(combined_maxGradIntmeanTP);

% Use the timePoints from the first file
timePoints = combined_timePoints(:, 1);

% Define a function to extract relevant parts of the file name by splitting on underscores
extract_label = @(filename) strsplit(filename, '_');  % Split by '_'

% Generate x_labels using only parts of the file names
x_labels_parts = cellfun(@(x) extract_label(erase(x, '.mat')), {dataFiles.name}, 'UniformOutput', false);
x_labels = cellfun(@(x) strcat(x{2}, '_', x{4}), x_labels_parts, 'UniformOutput', false);  % Concatenate parts
%% 

% Set the xMin and xMax limits for plotting
xMinlimit = 1;
xMaxlimit = length(timePoints);
%% 

% Create the figure
cmap = colormap(cool(numFiles));
fig = figure('Position', [100, 100, 1000, 800]);

% For each column in IntmeanTPCor, create a subplot
for col = 1:numColumns
    subplot(4, 3, col);
    
    % Calculate curves for shading
    curve1 = avg_IntmeanTPCor(xMinlimit:xMaxlimit, col) + std_IntmeanTPCor(xMinlimit:xMaxlimit, col);
    curve2 = avg_IntmeanTPCor(xMinlimit:xMaxlimit, col) - std_IntmeanTPCor(xMinlimit:xMaxlimit, col);
    xAxis = timePoints(xMinlimit:xMaxlimit);
    
    hold on
    
    % Create shaded area for std dev
    try
        shade(xAxis, curve1, '--k', xAxis, curve2, '--k', 'FillType', [1 2;2 1], 'FillAlpha', 0.3, 'FillColor', 'k');
    catch
        % Alternative if shade function is unavailable
        x2 = [xAxis; flipud(xAxis)];
        inBetween = [curve1; flipud(curve2)];
        fill(x2, inBetween, 'k', 'FaceAlpha', 0.3);
    end
    
    % Plot mean line
    plot(xAxis, avg_IntmeanTPCor(xMinlimit:xMaxlimit, col), '-k', 'LineWidth', 2);
    
    % Plot individual curves
    for i = 1:numFiles
        plot(xAxis, combined_IntmeanTPCor(xMinlimit:xMaxlimit, col, i), 'Color', cmap(i,:))
    end
    
    % Add vertical line at maxGradient
    xline(mean_maxGradIntmeanTP, '--r', 'LineWidth', 1);
    
    % Add labels
    xlabel('Time [h]');
    ylabel('Intensity [a.u.]');
    title(['Region ' num2str(col)]);
    hold off
end

% Create additional figure for mean_IntmeanTP
fig2 = figure('Position', [150, 150, 800, 400]);
hold on

% Calculate curves for shading
curve1 = avg_mean_IntmeanTP(xMinlimit:xMaxlimit) + avg_std_IntmeanTP(xMinlimit:xMaxlimit);
curve2 = avg_mean_IntmeanTP(xMinlimit:xMaxlimit) - avg_std_IntmeanTP(xMinlimit:xMaxlimit);
xAxis = timePoints(xMinlimit:xMaxlimit);

% Create shaded area for std dev
try
    shade(xAxis, curve1, '--k', xAxis, curve2, '--k', 'FillType', [1 2;2 1], 'FillAlpha', 0.3, 'FillColor', 'k');
catch
    % Alternative if shade function is unavailable
    x2 = [xAxis; flipud(xAxis)];
    inBetween = [curve1; flipud(curve2)];
    fill(x2, inBetween, 'k', 'FaceAlpha', 0.3);
end

% Plot mean line
plot(xAxis, avg_mean_IntmeanTP(xMinlimit:xMaxlimit), '-k', 'LineWidth', 2);

% Plot maxGradient marker
plot(mean_maxGradIntmeanTP, max(curve1)+2, 'vr', 'LineWidth', 2, 'MarkerSize', 10);

% Plot individual curves
for i = 1:numFiles
    plot(xAxis, combined_mean_IntmeanTP(xMinlimit:xMaxlimit, i), 'Color', cmap(i,:))
end

% Add vertical line at maxGradient
xline(mean_maxGradIntmeanTP, '--r', 'LineWidth', 1);

% Add labels
xlabel('Time [h]');
ylabel('Mean Intensity [a.u.]');
title('Average Intensity over Time');

% Add legend with file names
legend([{'Mean', 'Max Gradient'}, x_labels], 'Location', 'eastoutside');
hold off

% Save the figures
saveas(fig, 'Combined_Regions_Analysis.png');
saveas(fig, 'Combined_Regions_Analysis.fig');
saveas(fig2, 'Combined_Mean_Analysis.png');
saveas(fig2, 'Combined_Mean_Analysis.fig');

% Save the combined data
save('Combined_Data.mat', 'avg_mean_IntmeanTP', 'avg_std_IntmeanTP', 'timePoints', 'mean_maxGradIntmeanTP', 'x_labels');
