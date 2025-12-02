%% Preamble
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
combined_std_frequency = [];
combined_mean_ptp = [];
combined_std_ptp = [];
combined_mean_pa = [];
combined_std_pa = [];
combined_mean_pw = [];
combined_std_pw = [];
combined_mean_pw_75 = [];
combined_std_pw_75 = [];
combined_mean_pw_25 = [];
combined_std_pw_25 = [];
combined_mean_freq_values = [];


% Loop over all the data files and load each one
for i = 1:length(dataFiles)
    % Load the data from the .mat file
    data = load(fullfile(dataFolder, dataFiles(i).name));

    % Combine the loaded data with the previously loaded data
    combined_mean_frequency = [combined_mean_frequency; data.mean_frequency_all];
    combined_std_frequency = [combined_std_frequency; data.std_frequency_all];
    combined_mean_ptp = [combined_mean_ptp; data.mean_ptp_all];
    combined_std_ptp = [combined_std_ptp; data.std_ptp_all];
    combined_mean_pa = [combined_mean_pa; data.mean_pa_all];
    combined_std_pa = [combined_std_pa; data.std_pa_all];
    combined_mean_pw = [combined_mean_pw; data.mean_pw_all];
    combined_std_pw = [combined_std_pw; data.std_pw_all];
    combined_mean_pw_75 = [combined_mean_pw_75; data.mean_pw_75_all];
    combined_std_pw_75 = [combined_std_pw_75; data.std_pw_75_all];
    combined_mean_pw_25 = [combined_mean_pw_25; data.mean_pw_25_all];
    combined_std_pw_25 = [combined_std_pw_25; data.std_pw_25_all];

    % Get the length of current mean_freq_values
    current_length = length(data.mean_freq_values);
    % Resize combined_mean_freq_values to accommodate the new data
    if i == 1
        combined_mean_freq_values = NaN(current_length, length(dataFiles)); % Preallocate with NaN
    end
    % Store data in the appropriate column
    combined_mean_freq_values(1:current_length, i) = data.mean_freq_values;

    if i == 1
        combined_mean_pa_values = NaN(current_length, length(dataFiles)); % Preallocate with NaN
    end
    % Store data in the appropriate column
    combined_mean_pa_values(1:current_length, i) = data.mean_pa_values;
    
    if i == 1
        combined_mean_ptp_values = NaN(current_length, length(dataFiles)); % Preallocate with NaN
    end
    % Store data in the appropriate column
    combined_mean_ptp_values(1:current_length, i) = data.mean_ptp_values;

    if i == 1
        combined_mean_pw_values = NaN(current_length, length(dataFiles)); % Preallocate with NaN
    end
    % Store data in the appropriate column
    combined_mean_pw_values(1:current_length, i) = data.mean_pw_values;

    if i == 1
        combined_mean_pw_values_25 = NaN(current_length, length(dataFiles)); % Preallocate with NaN
    end
    % Store data in the appropriate column
    combined_mean_pw_values_25(1:current_length, i) = data.mean_pw_values_25;

    if i == 1
        combined_mean_pw_values_75 = NaN(current_length, length(dataFiles)); % Preallocate with NaN
    end
    % Store data in the appropriate column
    combined_mean_pw_values_75(1:current_length, i) = data.mean_pw_values_75;

end

% Define a function to extract relevant parts of the file name by splitting on underscores
extract_label = @(filename) strsplit(filename, '_');  % Split by '_'

% Generate x_labels using only parts of the file names (e.g., first two parts)
x_labels_parts = cellfun(@(x) extract_label(erase(x, '.mat')), {dataFiles.name}, 'UniformOutput', false);
x_labels = cellfun(@(x) strcat(x{2}, '_', x{4}), x_labels_parts, 'UniformOutput', false);  % Concatenate first two parts


%% Plot Combined Data with Mean, STD, and Properly Grouped Individual Points
figure;
% sgtitle('Combined Analysis Across Multiple Runs');

% Define color map based on the number of runs (length of x_labels)
num_runs = length(x_labels);  % Number of unique runs (groups)
cmap = cool(num_runs);  % Generate a colormap with 'num_runs' distinct colors

% 1. Combined Mean Frequency
subplot(3, 2, 1);
hold on;
for i = 1:size(combined_mean_freq_values, 2)
    non_nan_values = combined_mean_freq_values(~isnan(combined_mean_freq_values(:, i)), i);
    if ~isempty(non_nan_values)
        swarmchart(repmat(i, size(non_nan_values,1), 1), non_nan_values, 'MarkerEdgeColor', cmap(i, :),'XJitterWidth',0.5);  % Plot individual points
    end
end
boxplot(combined_mean_freq_values,'BoxStyle','outline','Colors','k','Notch','off');
mean_freq_all = mean(combined_mean_frequency, 'omitnan');
std_freq_all = std(combined_mean_frequency, 'omitnan');
plot([0.5, length(x_labels) + 0.5], [mean_freq_all, mean_freq_all], 'r--', 'LineWidth', 1);

title('Mean Frequency');
xticks(1:length(x_labels));
xticklabels(x_labels);  % Set custom x-axis labels
% xlabel('Runs');
ylabel('Frequency [Hz]');
xlim([0.5, length(x_labels) + 0.5]);
hold off;

% 2. Combined Mean Peak-to-Peak Time
subplot(3, 2, 2);
hold on;
for i = 1:size(combined_mean_ptp_values, 2)
    non_nan_values = combined_mean_ptp_values(~isnan(combined_mean_ptp_values(:, i)), i);
    if ~isempty(non_nan_values)
        swarmchart(repmat(i, size(non_nan_values,1), 1), non_nan_values, 'MarkerEdgeColor', cmap(i, :),'XJitterWidth',0.5);  % Plot individual points
    end
end
boxplot(combined_mean_ptp_values,'BoxStyle','outline','Colors','k','Notch','off');
mean_ptp_all = mean(combined_mean_ptp, 'omitnan');
plot([0.5, length(x_labels) + 0.5], [mean_ptp_all, mean_ptp_all], 'r--', 'LineWidth', 1);

title('Mean Peak-to-Peak Time');
xticks(1:length(x_labels));
xticklabels(x_labels);
% xlabel('Runs');
ylabel('Peak-to-Peak Time [s]');
xlim([0.5, length(x_labels) + 0.5]);
hold off;

% 3. Combined Mean Peak Amplitude
subplot(3, 2, 3);
hold on;
for i = 1:size(combined_mean_pa_values, 2)
    non_nan_values = combined_mean_pa_values(~isnan(combined_mean_pa_values(:, i)), i);
    if ~isempty(non_nan_values)
        swarmchart(repmat(i, size(non_nan_values,1), 1), non_nan_values, 'MarkerEdgeColor', cmap(i, :),'XJitterWidth',0.5);  % Plot individual points
    end
end
boxplot(combined_mean_pa_values,'BoxStyle','outline','Colors','k','Notch','off');
mean_pa_all = mean(combined_mean_pa, 'omitnan');
plot([0.5, length(x_labels) + 0.5], [mean_pa_all, mean_pa_all], 'r--', 'LineWidth', 1);

title('Mean Peak Amplitude');
xticks(1:length(x_labels));
xticklabels(x_labels);
% xlabel('Runs');
ylabel('Peak Amplitude [a.u.]');
xlim([0.5, length(x_labels) + 0.5]);
hold off;

% 4. Combined Mean Peak Width at 50%
subplot(3, 2, 4);
hold on;
for i = 1:size(combined_mean_pw_values, 2)
    non_nan_values = combined_mean_pw_values(~isnan(combined_mean_pw_values(:, i)), i);
    if ~isempty(non_nan_values)
        swarmchart(repmat(i, size(non_nan_values,1), 1), non_nan_values, 'MarkerEdgeColor', cmap(i, :),'XJitterWidth',0.5);  % Plot individual points
    end
end
boxplot(combined_mean_pw_values,'BoxStyle','outline','Colors','k','Notch','off');
mean_pw_all = mean(combined_mean_pw, 'omitnan');
plot([0.5, length(x_labels) + 0.5], [mean_pw_all, mean_pw_all], 'r--', 'LineWidth', 1);

title('Mean Peak Width @ 50%');
xticks(1:length(x_labels));
xticklabels(x_labels);
% xlabel('Runs');
ylabel('Peak Width @ 50% [s]');
xlim([0.5, length(x_labels) + 0.5]);
hold off;

% 5. Combined Mean Peak Width at 75%
subplot(3, 2, 5);
hold on;
for i = 1:size(combined_mean_pw_values_75, 2)
    non_nan_values = combined_mean_pw_values_75(~isnan(combined_mean_pw_values_75(:, i)), i);
    if ~isempty(non_nan_values)
        swarmchart(repmat(i, size(non_nan_values,1), 1), non_nan_values, 'MarkerEdgeColor', cmap(i, :),'XJitterWidth',0.5);  % Plot individual points
    end
end
boxplot(combined_mean_pw_values_75,'BoxStyle','outline','Colors','k','Notch','off');
mean_pw_75_all = mean(combined_mean_pw_75, 'omitnan');
plot([0.5, length(x_labels) + 0.5], [mean_pw_75_all, mean_pw_75_all], 'r--', 'LineWidth', 1);

title('Mean Peak Width @ 75%');
xticks(1:length(x_labels));
xticklabels(x_labels);
% xlabel('Runs');
ylabel('Peak Width @ 75% [s]');
xlim([0.5, length(x_labels) + 0.5]);
hold off;

% 6. Combined Mean Peak Width at 25%
subplot(3, 2, 6);
hold on;
for i = 1:size(combined_mean_pw_values_25, 2)
    non_nan_values = combined_mean_pw_values_25(~isnan(combined_mean_pw_values_25(:, i)), i);
    if ~isempty(non_nan_values)
        swarmchart(repmat(i, size(non_nan_values,1), 1), non_nan_values, 'MarkerEdgeColor', cmap(i, :),'XJitterWidth',0.5);  % Plot individual points
    end
end
boxplot(combined_mean_pw_values_25,'BoxStyle','outline','Colors','k','Notch','off');
mean_pw_25_all = mean(combined_mean_pw_25, 'omitnan');
plot([0.5, length(x_labels) + 0.5], [mean_pw_25_all, mean_pw_25_all], 'r--', 'LineWidth', 1);

title('Mean Peak Width @ 25%');
xticks(1:length(x_labels));
xticklabels(x_labels);
% xlabel('Runs');
ylabel('Peak Width @ 25% [s]');
xlim([0.5, length(x_labels) + 0.5]);
hold off;

% Adjust layout for better visibility
% tightfig();
