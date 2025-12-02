% Preamble
clearvars;
close all;

% Set initial directory
inFold = 'E:\\My UCSB\\Streichan Lab\\Images';
dataFolder = uigetdir(inFold, "Select Data folder"); % Ask user for input folder

set(groot, 'DefaultFigureVisible', 'on');

% Get a list of all the .mat data files in the directory
dataFiles = dir(fullfile(dataFolder, '*.mat'));

% Initialize empty arrays to store combined data
combined_mean_frequency = [];
combined_mean_ptp = [];
combined_mean_pa = [];
combined_mean_pw = [];
combined_mean_pw_75 = [];
combined_mean_pw_25 = [];
combined_mean_freq_values = [];
combined_mean_ptp_values = [];
combined_mean_pa_values = [];
combined_mean_pw_values = [];
combined_mean_pw_values_75 = [];
combined_mean_pw_values_25 = [];

% Loop over all the data files and load each one
for i = 1:length(dataFiles)
    data = load(fullfile(dataFolder, dataFiles(i).name));
    
    % Combine the loaded data with the previously loaded data
    combined_mean_frequency = [combined_mean_frequency; data.mean_frequency_all];
    combined_mean_ptp = [combined_mean_ptp; data.mean_ptp_all];
    combined_mean_pa = [combined_mean_pa; data.mean_pa_all];
    combined_mean_pw = [combined_mean_pw; data.mean_pw_all];
    combined_mean_pw_75 = [combined_mean_pw_75; data.mean_pw_75_all];
    combined_mean_pw_25 = [combined_mean_pw_25; data.mean_pw_25_all];
    combined_mean_freq_values = [combined_mean_freq_values; data.mean_freq_values];
    combined_mean_ptp_values = [combined_mean_ptp_values; data.mean_ptp_values];
    combined_mean_pa_values = [combined_mean_pa_values; data.mean_pa_values];
    combined_mean_pw_values = [combined_mean_pw_values; data.mean_pw_values];
    combined_mean_pw_values_75 = [combined_mean_pw_values_75; data.mean_pw_values_75];
    combined_mean_pw_values_25 = [combined_mean_pw_values_25; data.mean_pw_values_25];
end

% Extract relevant parts of the file name
x_labels_parts = cellfun(@(x) strsplit(erase(x, '.mat'), '_'), {dataFiles.name}, 'UniformOutput', false);
x_labels = cellfun(@(x) strcat(x{2}, '_', x{4}), x_labels_parts, 'UniformOutput', false);  % Concatenate relevant parts
%% 

% Define color map
num_runs = length(x_labels);
cmap = lines(num_runs);

% Plot Combined Data with Mean and Individual Points
figure;
sgtitle('Combined Analysis Across Multiple Runs');

% 1. Combined Mean Frequency
subplot(3, 2, 1);
hold on;
for i = 1:size(combined_mean_freq_values, 2)
    scatter(repmat(i, size(combined_mean_freq_values, 1), 1), combined_mean_freq_values(:, i), ...
        'MarkerEdgeColor', cmap(i, :), 'MarkerFaceColor', 'none');  % Individual points
end
scatter(1:num_runs, combined_mean_frequency, 'r', 'filled');  % Mean values
mean_freq_all = mean(combined_mean_frequency, 'omitnan');
plot([0.5, num_runs + 0.5], [mean_freq_all, mean_freq_all], 'r--', 'LineWidth', 1);  % Mean line
title('Mean Frequency');
xticks(1:num_runs);
xticklabels(x_labels);
xlabel('Runs');
ylabel('Frequency [Hz]');
xlim([0.5, num_runs + 0.5]);
hold off;

%% Plot Combined Data with Mean, STD, and Properly Grouped Individual Points
figure;
sgtitle('Combined Analysis Across Multiple Runs');

% Define color map based on the number of runs (length of x_labels)
num_runs = length(x_labels);  % Number of unique runs (groups)
cmap = lines(num_runs);  % Generate a colormap with 'num_runs' distinct colors

% 1. Combined Mean Frequency
subplot(3, 2, 1);
hold on;
% Loop through each run and plot individual data points
for i = 1:size(combined_mean_freq_values, 2)
    scatter(repmat(i, size(combined_mean_freq_values, 1), 1), combined_mean_freq_values(:, i), ...
        'MarkerEdgeColor', cmap(i, :));  % Plot individual points
end
% Plot the mean frequency values (red filled circles)
scatter(1:length(x_labels), combined_mean_frequency, 'r', 'filled');
% Plot the overall mean and std as a dashed line
mean_freq_all = mean(combined_mean_frequency, 'omitnan');
std_freq_all = std(combined_mean_frequency, 'omitnan');
plot([0.5, length(x_labels)+0.5], [mean_freq_all, mean_freq_all], 'r--', 'LineWidth', 1);

title('Mean Frequency');
xticks(1:length(x_labels));
xticklabels(x_labels);  % Set custom x-axis labels
xlabel('Runs');
ylabel('Frequency [Hz]');
xlim([0.5, length(x_labels) + 0.5]);
hold off;

% 2. Combined Mean Peak-to-Peak Time
subplot(3, 2, 2);
hold on;
% Loop through each run and plot individual data points
for i = 1:size(combined_mean_ptp_values, 2)
    scatter(repmat(i, size(combined_mean_ptp_values, 1), 1), combined_mean_ptp_values(:, i), ...
        'MarkerEdgeColor', cmap(i, :));  % Plot individual points
end
% Plot the mean ptp values (green filled circles)
scatter(1:length(x_labels), combined_mean_ptp, 'g', 'filled');
% Plot the overall mean and std as a dashed line
mean_ptp_all = mean(combined_mean_ptp, 'omitnan');
std_ptp_all = std(combined_mean_ptp, 'omitnan');
plot([0.5, length(x_labels)+0.5], [mean_ptp_all, mean_ptp_all], 'g--', 'LineWidth', 1);

title('Mean Peak-to-Peak Time');
xticks(1:length(x_labels));
xticklabels(x_labels);
xlabel('Runs');
ylabel('Peak-to-Peak Time [s]');
xlim([0.5, length(x_labels) + 0.5]);
hold off;

% 3. Combined Mean Peak Amplitude
subplot(3, 2, 3);
hold on;
% Loop through each run and plot individual data points
for i = 1:size(combined_mean_pa_values, 2)
    scatter(repmat(i, size(combined_mean_pa_values, 1), 1), combined_mean_pa_values(:, i), ...
        'MarkerEdgeColor', cmap(i, :));  % Plot individual points
end
% Plot the mean peak amplitude (blue filled circles)
scatter(1:length(x_labels), combined_mean_pa, 'b', 'filled');
% Plot the overall mean and std as a dashed line
mean_pa_all = mean(combined_mean_pa, 'omitnan');
std_pa_all = std(combined_mean_pa, 'omitnan');
plot([0.5, length(x_labels)+0.5], [mean_pa_all, mean_pa_all], 'b--', 'LineWidth', 1);

title('Mean Peak Amplitude');
xticks(1:length(x_labels));
xticklabels(x_labels);
xlabel('Runs');
ylabel('Peak Amplitude [a.u.]');
xlim([0.5, length(x_labels) + 0.5]);
hold off;

% 4. Combined Mean Peak Width at 50%
subplot(3, 2, 4);
hold on;
% Loop through each run and plot individual data points
for i = 1:size(combined_mean_pw_values, 2)
    scatter(repmat(i, size(combined_mean_pw_values, 1), 1), combined_mean_pw_values(:, i), ...
        'MarkerEdgeColor', cmap(i, :));  % Plot individual points
end
% Plot the mean peak width values at 50% (magenta filled circles)
scatter(1:length(x_labels), combined_mean_pw, 'm', 'filled');
% Plot the overall mean and std as a dashed line
mean_pw_all = mean(combined_mean_pw, 'omitnan');
std_pw_all = std(combined_mean_pw, 'omitnan');
plot([0.5, length(x_labels)+0.5], [mean_pw_all, mean_pw_all], 'm--', 'LineWidth', 1);

title('Mean Peak Width @ 50%');
xticks(1:length(x_labels));
xticklabels(x_labels);
xlabel('Runs');
ylabel('Peak Width @ 50% [s]');
xlim([0.5, length(x_labels) + 0.5]);
hold off;

% 5. Combined Mean Peak Width at 75%
subplot(3, 2, 5);
hold on;
% Loop through each run and plot individual data points
for i = 1:size(combined_mean_pw_values_75, 2)
    scatter(repmat(i, size(combined_mean_pw_values_75, 1), 1), combined_mean_pw_values_75(:, i), ...
        'MarkerEdgeColor', cmap(i, :));  % Plot individual points
end
% Plot the mean peak width values at 75% (cyan filled circles)
scatter(1:length(x_labels), combined_mean_pw_75, 'c', 'filled');
% Plot the overall mean and std as a dashed line
mean_pw_75_all = mean(combined_mean_pw_75, 'omitnan');
std_pw_75_all = std(combined_mean_pw_75, 'omitnan');
plot([0.5, length(x_labels)+0.5], [mean_pw_75_all, mean_pw_75_all], 'c--', 'LineWidth', 1);

title('Mean Peak Width @ 75%');
xticks(1:length(x_labels));
xticklabels(x_labels);
xlabel('Runs');
ylabel('Peak Width @ 75% [s]');
xlim([0.5, length(x_labels) + 0.5]);
hold off;

% 6. Combined Mean Peak Width at 25%
subplot(3, 2, 6);
hold on;
% Loop through each run and plot individual data points
for i = 1:size(combined_mean_pw_values_25, 2)
    scatter(repmat(i, size(combined_mean_pw_values_25, 1), 1), combined_mean_pw_values_25(:, i), ...
        'MarkerEdgeColor', cmap(i, :));  % Plot individual points
end
% Plot the mean peak width values at 25% (black filled circles)
scatter(1:length(x_labels), combined_mean_pw_25, 'k', 'filled');
% Plot the overall mean and std as a dashed line
mean_pw_25_all = mean(combined_mean_pw_25, 'omitnan');
std_pw_25_all = std(combined_mean_pw_25, 'omitnan');
plot([0.5, length(x_labels)+0.5], [mean_pw_25_all, mean_pw_25_all], 'k--', 'LineWidth', 1);

title('Mean Peak Width @ 25%');
xticks(1:length(x_labels));
xticklabels(x_labels);
xlabel('Runs');
ylabel('Peak Width @ 25% [s]');
xlim([0.5, length(x_labels) + 0.5]);
hold off;

% Adjust layout for better visibility
tightfig();
