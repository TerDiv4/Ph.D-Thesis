%% Preamble
clearvars;
close all;

% Set initial directory
inFold = 'E:\\My UCSB\\Streichan Lab\\Images';
dataFolder = uigetdir(inFold, "Select Data folder"); % Ask user for input folder

set(groot, 'DefaultFigureVisible', 'on');

% Get a list of all the .xls files in the directory
dataFiles = dir(fullfile(dataFolder, '*.xls'));
% Extract the folder name without the path
[path, folderName, ~] = fileparts(dataFolder);
path = fullfile(path, folderName);
cd(path);

% Initialize variables
all_normalized_intensity_values = cell(1, length(dataFiles)); % Container for normalized intensity values
all_data_time = cell(1, length(dataFiles)); % Container for time values
peak_locs_cell = cell(1, length(dataFiles)); % Container for peak locations
peak_time_cell = cell(1, length(dataFiles)); % Container for peak times
all_peak_to_peak_time = cell(1, length(dataFiles)); % Container for peak-to-peak time
all_peak_amplitude  = cell(1, length(dataFiles));  % Container for peak amplitude
all_frequency = nan(1, length(dataFiles)); % Frequency values
%% 

% Parameters for findpeaks
min_peak_prominence_threshold = 1; % Adjust as needed   
min_peak_distance = 1; % Adjust as needed   

% Loop through all data files
for i = 1:length(dataFiles)
    % Load the data from the file
    data = readtable(fullfile(dataFolder, dataFiles(i).name));
    
    mean_values = data{:,2}; % Assumes mean_values are in the second column
    data_time = data{:,1}; % Assumes time is in the first column

    % Find minima to calculate baseline intensity
    [~, minima_locs] = findpeaks(mean_values, 'MinPeakDistance', min_peak_distance);
    minima_vals = mean_values(minima_locs);
    baseline_intensity = mean(minima_vals, 'omitnan');

    % Normalize intensity data based on baseline intensity
    normalized_intensity_values = mean_values ./ baseline_intensity;

    % Find significant peaks
    [pks, locs, w, prom] = findpeaks(normalized_intensity_values, data_time, 'MinPeakProminence', min_peak_prominence_threshold);
    
    % Filter out insignificant peaks
    significant_peaks_mask = prom >= min_peak_prominence_threshold;
    pks = pks(significant_peaks_mask);
    peak_time = locs(significant_peaks_mask);
    w = w(significant_peaks_mask);
    peak_amplitude = prom(significant_peaks_mask);

    % Store data for each file
    peak_time_cell{i} = peak_time;
    peak_locs_cell{i} = pks;
    all_normalized_intensity_values{i} = normalized_intensity_values;
    all_data_time{i} = data_time;
    all_peak_amplitude{i} = peak_amplitude;

    % Calculate peak-to-peak time if there are at least two peaks
    if numel(peak_time) >= 2
        all_peak_to_peak_time{i} = diff(peak_time); % Time difference between consecutive peaks
    else
        all_peak_to_peak_time{i} = NaN; % No valid peak-to-peak time
    end

    % Calculate frequency of peaks
    if numel(peak_time) >= 2
        all_frequency(i) = numel(peak_time) / (data_time(end) - data_time(1)); % Peaks per time unit
    else
        all_frequency(i) = NaN; % No valid frequency
    end
end

%% Plotting

cmap = cool(length(dataFiles));  % Generate a colormap for individual runs

% Create a tiled layout with 1 row and 2 columns
t = tiledlayout(1, 2, 'TileSpacing', 'compact', 'Padding', 'compact');

% Plot mean velocity (normalized intensity) over time in the first tile
nexttile
hold on
for i = 1:length(dataFiles)
    % Plot mean velocity (normalized intensity) for each file
    plot(all_data_time{i}, all_normalized_intensity_values{i}, 'Color', cmap(i, :), 'LineWidth', 1.5);

    % Plot previously identified peaks (pks and locs)
    plot(peak_time_cell{i}, peak_locs_cell{i} , 'v', 'MarkerFaceColor', 'r', 'MarkerEdgeColor','k');

    % Label the peaks using the previously identified peak locations and values
    % text(peak_time_cell{i} + 0.02, peak_locs_cell{i} , num2str((1:numel(peak_locs_cell{i}))'), 'FontSize', 10, 'Color', 'k', 'HorizontalAlignment', 'center');
end

% Add title and labels
title(' Mean Velocity with Identified Peaks');
xlabel('Time (s)');
ylabel('Normalized Mean Velocity (m/s)');
% % Add legend to distinguish between different files
% legend(arrayfun(@(x) ['File ', num2str(x)], 1:length(dataFiles), 'UniformOutput', false), 'Location', 'best');
hold off

% Prepare frequency data and handle NaNs
combined_mean_freq_values = all_frequency(:);  % Convert to column vector for easier processing
valid_frequency_mask = ~isnan(combined_mean_freq_values);  % Identify non-NaN values
valid_frequencies = combined_mean_freq_values(valid_frequency_mask);

% Plot individual frequency data points and boxplot in the second tile
nexttile
hold on

% Create a boxplot for the valid frequencies
boxplot(combined_mean_freq_values, 'BoxStyle', 'outline', 'Colors', 'k', 'Notch', 'off', 'Widths', 0.5);

% Generate the x positions for swarmchart
x_positions = ones(size(valid_frequencies)); % This positions the swarmchart at the same x as the boxplot

% Overlay swarmchart with individual data points for each file
for i = 1:length(valid_frequencies)
    % Plot each individual frequency value at position 1 (since the boxplot is at position 1)
    swarmchart(x_positions(i), valid_frequencies(i),100,cmap(i,:),'filled', 'MarkerFaceAlpha',0.5, 'MarkerEdgeColor', cmap(i, :));  
end

% Plot mean frequency line across the boxplot
mean_freq_all = mean(valid_frequencies, 'omitnan');
plot([0.5, 1.5], [mean_freq_all, mean_freq_all], 'r--', 'LineWidth', 1.5); % Line should span the x-range of the boxplot

title('Frequency of Peaks');
% xlabel('Files');
ylabel('Frequency (# Peaks/s)');
xlim([0.5, 1.5]);  % Adjust x-limits to focus on boxplot and points
hold off

%% Save Data
figHandles = findall(0,'Type','figure'); 

% Prompt the user to enter a file name
disp(path)
fileName = input('Please enter the file name: ', 's');
pathSave = uigetdir(cd, "Select Folder to Save Files");  % Ask the user to select save folder


for i = 1:numel(figHandles)
    fileNameFig = strcat(fileName, "_Fig" + i, ".jpg");
    fileNameFig = fullfile(pathSave, fileNameFig);  % Concatenate path and file name
    exportgraphics(figHandles(i), fileNameFig);  % Save figures as .jpg files
end

% Create a name for the .mat data file
fileNameData = fullfile(pathSave, strcat(fileName, '_Data.mat'));  

% Save all relevant variables into the .mat file
save(fileNameData,'all_data_time','all_peak_to_peak_time','all_peak_amplitude','all_frequency','all_normalized_intensity_values');


