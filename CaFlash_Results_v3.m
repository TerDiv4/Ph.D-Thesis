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
num_files = length(dataFiles);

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
all_mean_freq_values = cell(1, num_files);
all_mean_pa_values = cell(1, num_files);
all_mean_ptp_values = cell(1, num_files);
all_mean_pw_values = cell(1, num_files);
all_mean_pw_values_25 = cell(1, num_files);
all_mean_pw_values_75 = cell(1, num_files);
all_time = cell(1, num_files);

% Initialize empty cell arrays for all_num_clusters and averaged_intensity_values
combined_all_num_clusters = {};
combined_averaged_intensity_values = {};

combined_time = {};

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
    

    % Combine mean_freq_values data with preallocated size
    current_length = length(data.mean_freq_values);
    if i == 1
        combined_mean_freq_values = NaN(current_length, length(dataFiles)); % Preallocate with NaN
    end
    combined_mean_freq_values(1:current_length, i) = data.mean_freq_values;

    % Combine other metrics
    if i == 1
        combined_mean_pa_values = NaN(current_length, length(dataFiles));
        combined_mean_ptp_values = NaN(current_length, length(dataFiles));
        combined_mean_pw_values = NaN(current_length, length(dataFiles));
        combined_mean_pw_values_25 = NaN(current_length, length(dataFiles));
        combined_mean_pw_values_75 = NaN(current_length, length(dataFiles));
    end
    combined_mean_pa_values(1:current_length, i) = data.mean_pa_values;
    combined_mean_ptp_values(1:current_length, i) = data.mean_ptp_values;
    combined_mean_pw_values(1:current_length, i) = data.mean_pw_values;
    combined_mean_pw_values_25(1:current_length, i) = data.mean_pw_values_25;
    combined_mean_pw_values_75(1:current_length, i) = data.mean_pw_values_75;

    % Combine cell arrays (all_num_clusters and averaged_intensity_values)
    combined_all_num_clusters{i} = data.all_num_clusters;  % Store each cell array
    combined_averaged_intensity_values{i} = data.averaged_intensity_values;  % Store each cell array

    combined_time{i} = data.time;
end

% Define a function to extract relevant parts of the file name by splitting on underscores
extract_label = @(filename) strsplit(filename, '_');  % Split by '_'

% Generate x_labels using only parts of the file names (e.g., first two parts)
x_labels_parts = cellfun(@(x) extract_label(erase(x, '.mat')), {dataFiles.name}, 'UniformOutput', false);
x_labels = cellfun(@(x) strcat(x{2}, '_', x{4}), x_labels_parts, 'UniformOutput', false);  % Concatenate parts of the file name


%% Plot Combined Data with Mean, STD, and Properly Grouped Individual Points
figure;
% sgtitle('Combined Analysis Across Multiple Runs');

% Define color map based on the number of runs (length of x_labels)
num_runs = length(x_labels);  % Number of unique runs (groups)
cmap = cool(num_runs);  % Generate a colormap with 'num_runs' distinct colors

t = tiledlayout(2, 3, 'TileSpacing', 'compact', 'Padding', 'compact');

% 1. Combined Mean Frequency
% subplot(3, 2, 1);
nexttile;
hold on;
for i = 1:size(combined_mean_freq_values, 2)
    non_nan_values = combined_mean_freq_values(~isnan(combined_mean_freq_values(:, i)), i);
    if ~isempty(non_nan_values)
        swarmchart(repmat(i, size(non_nan_values,1), 1), non_nan_values, 35,cmap(i,:),'filled', 'MarkerFaceAlpha',0.5, 'MarkerEdgeColor', cmap(i, :), 'XJitterWidth', 0.5);  % Plot individual points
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
% subplot(3, 2, 2);
nexttile;
hold on;
for i = 1:size(combined_mean_ptp_values, 2)
    non_nan_values = combined_mean_ptp_values(~isnan(combined_mean_ptp_values(:, i)), i);
    if ~isempty(non_nan_values)
        swarmchart(repmat(i, size(non_nan_values,1), 1), non_nan_values, 35,cmap(i,:),'filled', 'MarkerFaceAlpha',0.5, 'MarkerEdgeColor', cmap(i, :), 'XJitterWidth', 0.5);  % Plot individual points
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
% subplot(3, 2, 3);
nexttile;
hold on;
for i = 1:size(combined_mean_pa_values, 2)
    non_nan_values = combined_mean_pa_values(~isnan(combined_mean_pa_values(:, i)), i);
    if ~isempty(non_nan_values)
        swarmchart(repmat(i, size(non_nan_values,1), 1), non_nan_values, 35,cmap(i,:),'filled', 'MarkerFaceAlpha',0.5, 'MarkerEdgeColor', cmap(i, :), 'XJitterWidth', 0.5);  % Plot individual points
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
% subplot(3, 2, 4);
nexttile;
hold on;
for i = 1:size(combined_mean_pw_values, 2)
    non_nan_values = combined_mean_pw_values(~isnan(combined_mean_pw_values(:, i)), i);
    if ~isempty(non_nan_values)
        swarmchart(repmat(i, size(non_nan_values,1), 1), non_nan_values, 35,cmap(i,:),'filled', 'MarkerFaceAlpha',0.5, 'MarkerEdgeColor', cmap(i, :), 'XJitterWidth', 0.5);  % Plot individual points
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
% subplot(3, 2, 5);
nexttile;
hold on;
for i = 1:size(combined_mean_pw_values_75, 2)
    non_nan_values = combined_mean_pw_values_75(~isnan(combined_mean_pw_values_75(:, i)), i);
    if ~isempty(non_nan_values)
        swarmchart(repmat(i, size(non_nan_values,1), 1), non_nan_values,35,cmap(i,:),'filled', 'MarkerFaceAlpha',0.5, 'MarkerEdgeColor', cmap(i, :), 'XJitterWidth', 0.5);  % Plot individual points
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
% subplot(3, 2, 6);
nexttile;
hold on;
for i = 1:size(combined_mean_pw_values_25, 2)
    non_nan_values = combined_mean_pw_values_25(~isnan(combined_mean_pw_values_25(:, i)), i);
    if ~isempty(non_nan_values)
        swarmchart(repmat(i, size(non_nan_values,1), 1), non_nan_values, 35,cmap(i,:),'filled', 'MarkerFaceAlpha',0.5, 'MarkerEdgeColor', cmap(i, :), 'XJitterWidth', 0.5);  % Plot individual points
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
%% 2D Plot of all RUNS overlayed
% Initialize a new figure
figure;
hold on; % Keep all plots on the same figure

% Loop through each run
for run_idx = 1:length(dataFiles)
    % Get the number of organoids in the current run
    num_organoids = length(combined_averaged_intensity_values{run_idx});
    
    % Get the frequency values for the current run
    freq_values = combined_mean_freq_values(:, run_idx);
    
    % Find the organoid with the highest frequency
    [~, best_organoid_idx] = max(freq_values);
    
    % Get the intensity signal for the organoid with the highest frequency
    best_organoid_signal = combined_averaged_intensity_values{run_idx}{best_organoid_idx}(:); % Ensure it's a column vector
    
    % Get the time values for this run
    time_values = combined_time{run_idx};
    
    % Find the peak in the signal (use 'findpeaks' to locate the first peak)
    [pks, locs] = findpeaks(best_organoid_signal);
    
    if isempty(locs)
        % If no peaks are found, skip this run
        disp(['No peaks found in run ' num2str(run_idx)]);
        continue;
    end
    
    % Use the location of the first peak to shift the signal and the time
    first_peak_idx = locs(1);
    shifted_time = time_values - time_values(first_peak_idx); % Align time so that the first peak is at t=0
    shifted_signal = best_organoid_signal; % Keep the signal unchanged but start plotting at the first peak
    
    % Only keep time values >= 0 and trim both time and signal to the shortest run
    shifted_time = shifted_time(shifted_time >= 0);


    % Ensure that shifted_time and shifted_signal have the same length
    min_length = min(length(shifted_time), length(shifted_signal));
    shifted_time = shifted_time(1:min_length); % Trim to the shortest length
    shifted_signal = shifted_signal(1:min_length); % Trim to the shortest length
    
    % Plot the shifted signal
    plot(shifted_time, shifted_signal, 'LineWidth', 2, 'DisplayName', ['Run ' num2str(run_idx)],'Color',cmap(run_idx,:));
    
end

% Set plot labels and title
xlabel('Time (s)');
ylabel('Calcium Intensity (F/F0)');
xlim([0 6])
title('Highest Frequency Organoid Signal Per Run (Aligned by First Peak)');
% legend(x_labels, 'Location','northeast');
hold off;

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

