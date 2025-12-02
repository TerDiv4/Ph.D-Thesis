%% Preamble
clearvars;
close all;

% Set initial directory
inFold = 'E:\\My UCSB\\Streichan Lab\\Images'; % Change this to your default directory
dataFolder = uigetdir(inFold, "Select Folder with .mat Files"); % Ask user for input folder

if ~dataFolder
    disp('No folder selected. Exiting.');
    return;
end

set(groot, 'DefaultFigureVisible', 'on');

% Extract the folder name without the path
[~, folderName, ~] = fileparts(dataFolder);
disp(['Analyzing data from folder: ', folderName]);
% Get a list of all the .mat data files in the directory
dataFiles = dir(fullfile(dataFolder, '*.mat'));
num_files = length(dataFiles);

if num_files == 0
    disp('No .mat files found in the selected folder. Exiting.');
    return;
end

% Initialize cell arrays for the variables of interest
all_data_time = cell(1, num_files);
all_frequency = cell(1, num_files);
all_normalized_intensity_values = cell(1, num_files);
all_peak_amplitude = cell(1, num_files);
all_peak_locs = cell(1, num_files);
all_peak_time = cell(1, num_files);
all_peak_to_peak_time = cell(1, num_files);

% Collect data from each file
for i = 1:num_files
    filePath = fullfile(dataFolder, dataFiles(i).name);
    disp(['Loading file: ', dataFiles(i).name]);
    try
        data = load(filePath);

        % Extract stored variables using the provided getFieldSafe function
        all_data_time{i} = getFieldSafe(data, 'all_data_time');
        all_frequency{i} = getFieldSafe(data, 'all_frequency');
        all_normalized_intensity_values{i} = getFieldSafe(data, 'all_normalized_intensity_values');
        all_peak_amplitude{i} = getFieldSafe(data, 'all_peak_amplitude');
        all_peak_locs{i} = getFieldSafe(data, 'all_peak_locs');
        all_peak_time{i} = getFieldSafe(data, 'all_peak_time');
        all_peak_to_peak_time{i} = getFieldSafe(data, 'all_peak_to_peak_time');

    catch ME
        warning(['Error loading or extracting data from file: ', dataFiles(i).name, ' - ', ME.message]);
        % If a file fails to load, store empty cells to maintain indexing
        all_data_time{i} = [];
        all_frequency{i} = [];
        all_normalized_intensity_values{i} = [];
        all_peak_amplitude{i} = [];
        all_peak_locs{i} = [];
        all_peak_time{i} = [];
        all_peak_to_peak_time{i} = [];
    end
end

% Process nested cell arrays if needed
all_normalized_intensity_values_processed = process_nested_cell(all_normalized_intensity_values);
all_peak_amplitude_processed = process_nested_cell(all_peak_to_peak_time);
all_peak_locs_processed = process_nested_cell(all_peak_locs);
all_peak_time_processed = process_nested_cell(all_peak_time);
all_data_time_processed = process_nested_cell(all_data_time);
all_peak_to_peak_time_processed = process_nested_cell(all_peak_to_peak_time);

% Pad the extracted variables using the provided pad_data function
padded_frequency = pad_data(all_frequency);
padded_peak_amplitude = pad_data(all_peak_amplitude_processed);
padded_peak_to_peak_time = pad_data(all_peak_to_peak_time_processed);

% For cell arrays of values (like intensity), we'll keep them as cell arrays
all_intensity_values_cell = all_normalized_intensity_values_processed;
% all_peak_amplitude_cell = all_peak_amplitude_processed;
% all_peak_locs_cell = all_peak_locs_processed;
% all_peak_time_cell = all_peak_time_processed;
% all_data_time_cell = all_data_time_processed;
% all_peak_to_peak_time_cell = all_peak_to_peak_time_processed;

%% Plotting the results

% Define a function to extract relevant parts of the file name by splitting on underscores
extract_label = @(filename) strsplit(filename, '_');  % Split by '_'
% Generate x_labels using file name parts (adjust extract_label as needed)
if ~isempty(dataFiles)
    x_labels_parts = cellfun(@(x) extract_label(erase(x, '.mat')), {dataFiles.name}, 'UniformOutput', false);
    % x_labels = cellfun(@(x) strcat(x{1}, '_', x{2}, '_', x{3}), x_labels_parts, 'UniformOutput', false);
    x_labels = cellfun(@(x) strcat(x{1}, '_', x{2}), x_labels_parts, 'UniformOutput', false);
else
    x_labels = {};
end
% Rotate x-axis labels to prevent overlap
set(groot, 'DefaultAxesXTickLabelRotation', 45);

% --- Plotting Mean Frequency ---
if ~isempty(padded_frequency)
    figure;
    subplot(3, 1, 1);
    boxplot(padded_frequency, 'Labels', x_labels);
    title('Mean Frequency Across Timepoints');
    ylabel('Frequency [Hz]');
    xlabel('Timepoint');
    grid on;
else
    warning('No valid frequency data to plot.');
end

% --- Plotting Mean Peak Amplitude ---
if ~isempty(padded_peak_amplitude)
    subplot(3, 1, 2);
    boxplot(padded_peak_amplitude, 'Labels', x_labels);
    title('Mean Peak Amplitude Across Timepoints');
    ylabel('Amplitude [a.u.]');
    xlabel('Timepoint');
    grid on;
else
    warning('No valid peak amplitude data to plot.');
end

% --- Plotting Mean Peak-to-Peak Time ---
if ~isempty(padded_peak_to_peak_time)
    subplot(3, 1, 3);
    boxplot(padded_peak_to_peak_time, 'Labels', x_labels);
    title('Mean Peak-to-Peak Time Across Timepoints');
    ylabel('Time [s]');
    xlabel('Timepoint');
    grid on;
else
    warning('No valid peak-to-peak time data to plot.');
end
%% % --- Adjusted Code for Plotting with Group-Specific Metrics and Tiled Layout ---
figure;
t = tiledlayout(3, 1, 'TileSpacing', 'compact', 'Padding', 'compact'); % Adjust layout as needed
cmap = cool(length(x_labels)); % Colormap for groups

% Define metrics and their properties for each subplot
metrics = {
    struct('data', padded_frequency, 'title', 'Mean Frequency Across Timepoints', ...
           'ylabel', 'Frequency [Hz]'), ...
    struct('data', padded_peak_amplitude, 'title', 'Mean Peak Amplitude Across Timepoints', ...
           'ylabel', 'Amplitude [a.u.]'), ...
    struct('data', padded_peak_to_peak_time, 'title', 'Mean Peak-to-Peak Time Across Timepoints', ...
           'ylabel', 'Time [s]')
};

% Plot each metric in a subplot
for i = 1:numel(metrics)
    nexttile; % Create a new tile for each metric
    hold on;

    if ~isempty(metrics{i}.data)
        % Plot swarm points for current metric
        for j = 1:size(metrics{i}.data, 2)
            non_nan_data = metrics{i}.data(~isnan(metrics{i}.data(:, j)), j);
            if ~isempty(non_nan_data)
                swarmchart(repmat(j, numel(non_nan_data), 1), non_nan_data, 35, cmap(j,:), ...
                          'filled', 'MarkerFaceAlpha', 0.5, 'MarkerEdgeColor', cmap(j,:), ...
                          'XJitterWidth', 0.5);
            end
        end

        % Plot boxplot (without outliers since we have swarmchart)
        boxplot(metrics{i}.data, 'BoxStyle', 'outline', 'Colors', 'k', 'Notch', 'off', 'Symbol', '');

        % Formatting
        title(metrics{i}.title);
        xticks(1:length(x_labels));
        xticklabels(x_labels);
        ylabel(metrics{i}.ylabel);
        xlim([0.5, length(x_labels) + 0.5]);
        grid on;
    else
        warning(['No valid data to plot for ', metrics{i}.title]);
    end

    hold off;
end

% Add overall title and adjust layout
title(t, 'Combined Analysis Across Timepoints', 'FontWeight', 'bold');

% Adjust figure size for better visibility
set(gcf, 'Position', [100 100 1200 800]);



%% % --- Plotting with Group-Specific Metrics, Tiled Layout, and Stats Output ---
figure;
t = tiledlayout(3, 1, 'TileSpacing', 'compact', 'Padding', 'compact'); % Adjust layout as needed
cmap = cool(length(x_labels)); % Colormap for groups - ENSURE x_labels IS DEFINED

% Define metrics and their properties for each subplot
metrics = {
    struct('data', padded_frequency, 'title', 'Mean Frequency Across Timepoints', ...
           'ylabel', 'Frequency [Hz]'), ...
    struct('data', padded_peak_amplitude, 'title', 'Mean Peak Amplitude Across Timepoints', ...
           'ylabel', 'Amplitude [a.u.]'), ...
    struct('data', padded_peak_to_peak_time, 'title', 'Mean Peak-to-Peak Time Across Timepoints', ...
           'ylabel', 'Time [s]')
};

% --- Add Separator in Command Window ---
fprintf('==================================================\n');
fprintf('Statistical Analysis Results (Alpha = 0.05)\n');
fprintf('==================================================\n\n');

% Plot each metric in a subplot and perform analysis
for i = 1:numel(metrics)
    nexttile; % Create a new tile for each metric
    hold on;

    % --- Prepare Data for Plotting and Stats ---
    % Check if data field exists and is not empty before proceeding
    if isfield(metrics{i}, 'data') && ~isempty(metrics{i}.data)
        raw_data = metrics{i}.data;
        num_groups_raw = size(raw_data, 2);

        % Find columns (groups) that are NOT entirely NaN
        valid_cols_idx = find(~all(isnan(raw_data), 1));
        data_for_stats = raw_data(:, valid_cols_idx);
        % Ensure x_labels exists and has enough elements
        if exist('x_labels', 'var') && length(x_labels) >= max(valid_cols_idx)
             labels_for_stats = x_labels(valid_cols_idx); % Labels corresponding to data used in stats
        else
             fprintf('Warning: x_labels not defined or insufficient for metric "%s". Using default labels.\n', metrics{i}.title);
             % Create default labels if x_labels is missing/invalid
             labels_for_stats = arrayfun(@(x) sprintf('Group %d', x), 1:length(valid_cols_idx), 'UniformOutput', false);
             if ~exist('x_labels', 'var') || isempty(x_labels)
                 x_labels = arrayfun(@(x) sprintf('Group %d', x), 1:num_groups_raw, 'UniformOutput', false); % Default for plotting too
             end
        end
        num_groups_valid = size(data_for_stats, 2);

        % --- Statistical Analysis and Command Window Output ---
        fprintf('--- Results for: %s ---\n', metrics{i}.title);
        if num_groups_valid > 1 % Only perform ANOVA if there's more than one valid group
            % 1. ANOVA
            [p_anova, tbl, stats] = anova1(data_for_stats, [], 'off'); % Use data from valid groups
            fprintf('Overall ANOVA p-value: %.4f\n', p_anova);
            % 2. Post-Hoc Test (Tukey's HSD) if ANOVA is significant
            if p_anova < 0.05
                try % Add try-catch for multcompare as well
                    [c, m] = multcompare(stats, 'ctype', 'tukey-kramer', 'display', 'off'); % Suppress figure
                    % Filter for significant pairs (p < 0.05)
                    significant_pairs_data = c(c(:, 6) < 0.05, :);
                    if isempty(significant_pairs_data)
                        fprintf('  ANOVA significant, but no pairwise differences found with Tukey HSD (p < 0.05).\n');
                    else
                        fprintf('  Significant Pairwise Differences (Tukey HSD, p < 0.05):\n');
                        for k = 1:size(significant_pairs_data, 1)
                            group1_idx = significant_pairs_data(k, 1); % Index within data_for_stats/labels_for_stats
                            group2_idx = significant_pairs_data(k, 2); % Index within data_for_stats/labels_for_stats
                            p_pair = double(significant_pairs_data(k, 6));
                            % Get means from stats structure (more reliable than recalculating)
                            mean1 = stats.means(group1_idx);
                            mean2 = stats.means(group2_idx);
                            % Calculate SD from the data used in ANOVA
                            std1 = nanstd(data_for_stats(:, group1_idx));
                            std2 = nanstd(data_for_stats(:, group2_idx));
                            % Get corresponding labels
                            label1 = labels_for_stats{group1_idx};
                            label2 = labels_for_stats{group2_idx};
                            fprintf('    - %s (Mean=%.3f, SD=%.3f) vs %s (Mean=%.3f, SD=%.3f): p = %.6f\n', ...
                                    label1, mean1, std1, label2, mean2, std2, p_pair);
                        end
                    end
                catch ME_mc
                     fprintf('  ERROR during post-hoc test for %s: %s\n', metrics{i}.title, ME_mc.message);
                end
            else
                 fprintf('  ANOVA not significant (p >= 0.05), skipping pairwise comparisons.\n');
            end
        elseif num_groups_valid == 1
             fprintf('  Only one valid group present, skipping statistical comparison.\n');
             % Optionally print Mean/SD for the single group
             mean_single = nanmean(data_for_stats);
             std_single = nanstd(data_for_stats);
             fprintf('    - %s: Mean=%.3f, SD=%.3f\n', labels_for_stats{1}, mean_single, std_single);
        else % num_groups_valid == 0
             fprintf('  No valid data groups found for analysis.\n');
        end
        fprintf('\n'); % Add a blank line for readability

        % --- Plotting ---
        % Plot swarm points for current metric
        for j = 1:size(raw_data, 2) % Use raw_data size for indexing original columns
            non_nan_data = raw_data(~isnan(raw_data(:, j)), j);
            if ~isempty(non_nan_data)
                swarmchart(repmat(j, numel(non_nan_data), 1), non_nan_data, 35, cmap(j,:), ...
                          'filled', 'MarkerFaceAlpha', 0.5, 'MarkerEdgeColor', cmap(j,:), ...
                          'XJitterWidth', 0.5);
            end
        end
        % Plot boxplot (using original data - boxplot handles grouping)
        try
            boxplot(raw_data, 'BoxStyle', 'outline', 'Colors', 'k', 'Notch', 'off', 'Symbol', '');
        catch ME_plotbox
            fprintf('Warning: Could not plot boxplot for %s: %s\n', metrics{i}.title, ME_plotbox.message);
        end

        % --- Formatting ---
        title(metrics{i}.title);
        xticks(1:length(x_labels));
        xticklabels(x_labels); % Use original x_labels for consistency
        ylabel(metrics{i}.ylabel);
        xlim([0.5, length(x_labels) + 0.5]);
        grid on;

    else % Handle case where metrics{i}.data is empty or missing
        warning(['No valid data found to plot or analyze for ', metrics{i}.title]);
        % Optionally add placeholder text to the empty tile
        text(0.5, 0.5, 'No Data', 'HorizontalAlignment', 'center', 'FontSize', 12);
        xticks([]); yticks([]); % Remove ticks from empty plot
        title(metrics{i}.title); % Still add title
    end
    hold off;
end

% Add overall title and adjust layout
title(t, 'Combined Analysis Across Timepoints', 'FontWeight', 'bold');
% Adjust figure size for better visibility
set(gcf, 'Position', [100 100 1200 800]);

%% 

sgtitle('Analysis of Electrophysiological Properties Across Timepoints');

% --- Example of plotting individual intensity values (optional) ---
if ~isempty(all_intensity_values_cell)
    figure;
    num_plots = length(all_intensity_values_cell);
    for i = 1:num_plots
        subplot(num_plots, 1, i);
        if iscell(all_intensity_values_cell{i}) && ~isempty(all_intensity_values_cell{i})
            % Assuming each cell contains a numeric vector
            if iscell(all_intensity_values_cell{i}{1}) % Handle potential nested cells
                plot(all_intensity_values_cell{i}{1}{1});
            else
                plot(all_intensity_values_cell{i}{1}); % Plot the first vector in the cell
            end
            % title(['Normalized Intensity - ', x_labels{i}]);
            ylabel('Intensity [a.u.]');
            if i == num_plots
                xlabel('Time / Data Points');
            end
        elseif isnumeric(all_intensity_values_cell{i}) && ~isempty(all_intensity_values_cell{i})
            plot(all_intensity_values_cell{i});
            % title(['Normalized Intensity - ', x_labels{i}]);
            ylabel('Intensity [a.u.]');
            if i == num_plots
                xlabel('Time / Data Points');
            end
        else
            plot(NaN); % Plot nothing if data is missing or not in expected format
            title(['Normalized Intensity - ', x_labels{i}, ' (No Data)']);
        end
        grid on;
    end
    sgtitle('Normalized Intensity Values Across Timepoints');
end

disp('Analysis and plotting complete.');


%% Costume Functions

% Helper function to safely get field or return empty if not present
function value = getFieldSafe(dataStruct, fieldName)
    if isfield(dataStruct, fieldName)
        value = dataStruct.(fieldName);
    else
        value = [];
        warning('Field %s not found in data file', fieldName);
    end
end

function padded_data = pad_data(cell_data)
    if ~iscell(cell_data)
        error('Input must be a cell array.');
    end
    
    % Remove empty cells
    cell_data = cell_data(~cellfun(@isempty, cell_data));
    
    if isempty(cell_data)
        padded_data = [];
        return;
    end
    
    % Convert all to column vectors
    cell_data = cellfun(@(x) x(:), cell_data, 'UniformOutput', false);
    
    % Get max length across all cells
    max_len = max(cellfun(@length, cell_data));
    
    % Pad each cell with NaNs to match max_len
    padded_data = cell2mat(...
        cellfun(@(y) [y; nan(max_len-length(y), 1)], ...
        cell_data, 'UniformOutput', false));
end

function processed = process_nested_cell(cell_array)
    % Preallocate the output as a cell array of the same size as the input.
    processed = cell(size(cell_array));
    
    % Loop over each outer cell (each "row")
    for i = 1:numel(cell_array)
        % Check if the current outer cell is itself a cell array.
        if iscell(cell_array{i})
            innerCount = numel(cell_array{i});
            % Preallocate a numeric array for this row's entries.
            row_results = nan(1, innerCount);
            for j = 1:innerCount
                temp_values = [];
                element = cell_array{i}{j};
                
                % If the (i,j) element is directly numeric, extract its values.
                if isnumeric(element)
                    temp_values = element(:);
                
                % If the (i,j) element is a cell array, loop through each sub-entry.
                elseif iscell(element)
                    for k = 1:numel(element)
                        current = element{k};
                        if isnumeric(current)
                            temp_values = [temp_values; current(:)];
                        end
                    end
                end
                
                % Replace the (i,j) entry with the mean if multiple values exist.
                if isempty(temp_values)
                    row_results(j) = NaN;  % No numeric data found.
                else
                    if numel(temp_values) > 1
                        row_results(j) = mean(temp_values, 'omitnan');
                    else
                        row_results(j) = temp_values;
                    end
                end
            end
            % Store the processed row (as a double array) in the i-th outer cell.
            processed{i} = row_results;
            
        % If the outer element is directly numeric, assume each element is already 
        % a single value and convert it to a row vector.
        elseif isnumeric(cell_array{i})
            processed{i} = cell_array{i}(:).';
        else
            processed{i} = NaN;
        end
    end
end

% Function to calculate mean and std across all data files at each time point
function [mean_data, std_data, norm_time] = calculate_stats(data_cell)
    % Find maximum length to normalize time
    max_length = max(cellfun(@length, data_cell));
    
    % Preallocate arrays for interpolated data
    all_interpolated = nan(length(data_cell), max_length);
    
    % Interpolate each dataset to the same number of points
    for i = 1:length(data_cell)
        current_data = data_cell{i};
        num_points = length(current_data);
        
        if num_points > 1
            orig_time = linspace(0, 1, num_points);
            interp_time = linspace(0, 1, max_length);
            all_interpolated(i,:) = interp1(orig_time, current_data, interp_time);
        else
            % Handle single point case
            all_interpolated(i, round(max_length/2)) = current_data;
        end
    end
    
    % Calculate mean and std at each time point
    mean_data = nanmean(all_interpolated, 1);
    std_data = nanstd(all_interpolated, 0, 1);
    norm_time = linspace(0, 1, max_length);
end

% Function to calculate mean and std across all data files at each data point index
function [mean_data, std_data, index_points] = calculate_stats_truncate(data_cell)
    % Find minimum length to truncate data
    min_length = min(cellfun(@length, data_cell));
    
    % Preallocate arrays for truncated data
    all_truncated = nan(length(data_cell), min_length);
    
    % Truncate each dataset to the same number of points
    for i = 1:length(data_cell)
        current_data = data_cell{i};
        num_points = length(current_data);
        
        if num_points >= min_length
            all_truncated(i,:) = current_data(1:min_length);
        else
            all_truncated(i, 1:num_points) = current_data; %if shorter than min_length, store what data is available.
        end
    end
    
    % Calculate mean and std at each index point
    mean_data = nanmean(all_truncated, 1);
    std_data = nanstd(all_truncated, 0, 1);
    index_points = 1:min_length;
end



