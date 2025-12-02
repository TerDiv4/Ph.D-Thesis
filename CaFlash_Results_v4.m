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

% Initialize cell arrays for all variables
all_mean_frequency = cell(1, num_files);
all_std_frequency = cell(1, num_files);
all_mean_ptp = cell(1, num_files);
all_std_ptp = cell(1, num_files);
all_mean_pa = cell(1, num_files);
all_std_pa = cell(1, num_files);
all_mean_pw = cell(1, num_files);
all_std_pw = cell(1, num_files);
all_mean_pw_75 = cell(1, num_files);
all_std_pw_75 = cell(1, num_files);
all_mean_pw_25 = cell(1, num_files);
all_std_pw_25 = cell(1, num_files);
all_mean_freq_values = cell(1, num_files);
all_mean_pt_values = cell(1, num_files);
all_mean_pa_values = cell(1, num_files);
all_mean_ptp_values = cell(1, num_files);
all_mean_pw_values = cell(1, num_files);
all_mean_pw_values_25 = cell(1, num_files);
all_mean_pw_values_75 = cell(1, num_files);
all_mean_time_to_max = cell(1, num_files);
all_mean_ttM = cell(1, num_files);
all_std_ttM = cell(1, num_files);
all_uniqueArea = cell(1, num_files);
all_time = cell(1, num_files);
all_averaged_intensity_values = cell(1, num_files);
all_mean_ISI_values = cell(1, num_files); 
all_mean_ISI = cell(1, num_files); 
all_std_ISI = cell(1, num_files); 
all_cv_ISI_values = cell(1, num_files); 
all_mean_cv_ISI = cell(1, num_files); 
all_std_cv_ISI = cell(1, num_files);
all_normalized_peaks = cell(1, num_files);
all_mean_peak = cell(1, num_files);
all_std_peak = cell(1, num_files);
all_common_time = cell(1, num_files);

% Collect data from each file
for i = 1:num_files
    data = load(fullfile(dataFolder, dataFiles(i).name));
    
    % Collect each variable with error checking
    all_mean_frequency{i} = getFieldSafe(data, 'mean_frequency_all');
    all_std_frequency{i} = getFieldSafe(data, 'std_frequency_all');
    all_mean_ptp{i} = getFieldSafe(data, 'mean_ptp_all');
    all_std_ptp{i} = getFieldSafe(data, 'std_ptp_all');
    all_mean_pa{i} = getFieldSafe(data, 'mean_pa_all');
    all_std_pa{i} = getFieldSafe(data, 'std_pa_all');
    all_mean_pw{i} = getFieldSafe(data, 'mean_pw_all');
    all_std_pw{i} = getFieldSafe(data, 'std_pw_all');
    all_mean_pw_75{i} = getFieldSafe(data, 'mean_pw_75_all');
    all_std_pw_75{i} = getFieldSafe(data, 'std_pw_75_all');
    all_mean_pw_25{i} = getFieldSafe(data, 'mean_pw_25_all');
    all_std_pw_25{i} = getFieldSafe(data, 'std_pw_25_all');
    all_mean_freq_values{i} = getFieldSafe(data, 'mean_freq_values');
    all_mean_pa_values{i} = getFieldSafe(data, 'mean_pa_values');
    all_mean_pt_values{i} = getFieldSafe(data, 'mean_pt_values');
    all_mean_ptp_values{i} = getFieldSafe(data, 'mean_ptp_values');
    all_mean_pw_values{i} = getFieldSafe(data, 'mean_peak_widths');
    all_mean_pw_values_25{i} = getFieldSafe(data, 'mean_pw_values_25');
    all_mean_pw_values_75{i} = getFieldSafe(data, 'mean_pw_values_75');
    all_mean_time_to_max{i} = getFieldSafe(data, 'mean_time_to_max');
    all_mean_ttM{i} = getFieldSafe(data, 'mean_ttM_all');
    all_std_ttM{i} = getFieldSafe(data, 'std_ttM_all');
    all_uniqueArea{i} = getFieldSafe(data, 'all_uniqueArea');
    all_time{i} = getFieldSafe(data, 'time');
    all_averaged_intensity_values{i} = getFieldSafe(data, 'averaged_intensity_values');
    all_mean_ISI_values{i} = getFieldSafe(data, 'mean_ISI_values');
    all_mean_ISI{i} = getFieldSafe(data, 'mean_ISI_all');
    all_std_ISI{i} = getFieldSafe(data, 'std_ISI_all');
    all_cv_ISI_values{i} = getFieldSafe(data, 'cv_ISI_values');
    all_mean_cv_ISI{i} = getFieldSafe(data, 'mean_cv_ISI_all');
    all_std_cv_ISI{i} = getFieldSafe(data, 'std_cv_ISI_all');
    all_frequency_ISI = getFieldSafe(data, 'frequency_ISI');
    all_normalized_peaks{i} = getFieldSafe(data, 'all_normalized_peaks');
    all_mean_peak{i} =  getFieldSafe(data, 'mean_peak');
    all_std_peak{i} =  getFieldSafe(data, 'std_peak');
    all_common_time{i} =  getFieldSafe(data, 'common_time_vector');

end

% Process the variables that contain nested cell arrays
% all_mean_freq_values = process_nested_cell(all_mean_freq_values);
all_mean_pt_values = process_nested_cell(all_mean_pt_values);
all_mean_pa_values = process_nested_cell(all_mean_pa_values);
all_mean_ptp_values = process_nested_cell(all_mean_ptp_values);
all_mean_pw_values = process_nested_cell(all_mean_pw_values);
all_mean_pw_values_25 = process_nested_cell(all_mean_pw_values_25);
all_mean_pw_values_75 = process_nested_cell(all_mean_pw_values_75);
all_mean_time_to_max = process_nested_cell(all_mean_time_to_max);
all_mean_ISI_values = process_nested_cell(all_mean_ISI_values);
all_mean_cv_ISI_values = process_nested_cell(all_cv_ISI_values);

% 
% % Function to safely calculate mean of cell contents
% cellmean = @(x) mean(x, 'omitnan');
% % Process the variables that contain cell arrays
% all_mean_pt_values = cellfun(cellmean, all_mean_pt_values, 'UniformOutput', false);
% all_mean_pw_values = cellfun(cellmean, all_mean_pw_values, 'UniformOutput', false);
% all_mean_pw_values_25 = cellfun(cellmean, all_mean_pw_values_25, 'UniformOutput', false);
% all_mean_pw_values_75 = cellfun(cellmean, all_mean_pw_values_75, 'UniformOutput', false);
% all_mean_time_to_max = cellfun(cellmean, all_mean_time_to_max, 'UniformOutput', false);
% % all_mean_ISI_values = cellfun(cellmean, all_mean_ISI_values, 'UniformOutput', false);

% Pad numerical data
combined_mean_frequency = pad_data(all_mean_frequency);
combined_std_frequency = pad_data(all_std_frequency);
combined_mean_ptp = pad_data(all_mean_ptp);
combined_std_ptp = pad_data(all_std_ptp);
combined_mean_pa = pad_data(all_mean_pa);
combined_std_pa = pad_data(all_std_pa);
combined_mean_pw = pad_data(all_mean_pw);
combined_std_pw = pad_data(all_std_pw);
combined_mean_pw_75 = pad_data(all_mean_pw_75);
combined_std_pw_75 = pad_data(all_std_pw_75);
combined_mean_pw_25 = pad_data(all_mean_pw_25);
combined_std_pw_25 = pad_data(all_std_pw_25);
combined_mean_ISI = pad_data(all_mean_ISI);
combined_std_ISI = pad_data(all_std_ISI);
combined_mean_cv_ISI = pad_data(all_mean_cv_ISI);
combined_std_cv_ISI = pad_data(all_std_cv_ISI);
combined_mean_freq_values = pad_data(all_mean_freq_values);
combined_mean_pt_values = pad_data(all_mean_pt_values);
combined_mean_pa_values = pad_data(all_mean_pa_values);
combined_mean_ptp_values = pad_data(all_mean_ptp_values);
combined_mean_pw_values = pad_data(all_mean_pw_values);
combined_mean_pw_values_25 = pad_data(all_mean_pw_values_25);
combined_mean_pw_values_75 = pad_data(all_mean_pw_values_75);
combined_mean_time_to_max = pad_data(all_mean_time_to_max);
combined_mean_ttM = pad_data(all_mean_ttM);
combined_std_ttM = pad_data(all_std_ttM);
combined_unique_area = pad_data(all_uniqueArea);
combined_mean_ISI_values = pad_data(all_mean_ISI_values); 
combined_mean_cv_ISI_values = pad_data(all_mean_cv_ISI_values); 
combined_all_frequency_ISI = pad_data(all_frequency_ISI);
combined_mean_peak = pad_data(all_mean_peak);
combined_std_peak = pad_data(all_std_peak);
combined_common_time = pad_data(all_common_time);

% For cell array variables, you might want to keep them as cell arrays
% or concatenate them differently depending on your needs
combined_averaged_intensity_values = all_averaged_intensity_values;



%% 

% Define a function to extract relevant parts of the file name by splitting on underscores
extract_label = @(filename) strsplit(filename, '_');  % Split by '_'

% Generate x_labels using file name parts (adjust extract_label as needed)
x_labels_parts = cellfun(@(x) extract_label(erase(x, '.mat')), {dataFiles.name}, 'UniformOutput', false);
% x_labels = cellfun(@(x) strcat(x{1}, '_', x{2}, '_', x{3}), x_labels_parts, 'UniformOutput', false);
 x_labels = cellfun(@(x) strcat(x{1}, '_', x{5}), x_labels_parts, 'UniformOutput', false);
% Rotate x-axis labels to prevent overlap
set(groot, 'DefaultAxesXTickLabelRotation', 45);

%% Plot Combined Data with Group-Specific Means
figure;
t = tiledlayout(3, 3, 'TileSpacing', 'compact', 'Padding', 'compact');
cmap = cool(length(x_labels)); % Colormap for groups

% --- Define Output Filename ---
output_filename = 'statistical_analysis_results.txt'; % Choose your filename

% Define metrics and their properties for each subplot
metrics = {
    struct('data', combined_mean_freq_values, 'mean', combined_mean_frequency, ...
           'std', combined_std_frequency, 'title', 'Mean Frequency', 'ylabel', 'Frequency [Hz]'), ...
    struct('data', combined_mean_ptp_values, 'mean', combined_mean_ptp, ...
           'std', combined_std_ptp, 'title', 'Mean Peak-to-Peak Time', 'ylabel', 'Time [s]'), ...
    struct('data', combined_mean_pa_values, 'mean', combined_mean_pa, ...
           'std', combined_std_pa, 'title', 'Mean Peak Amplitude', 'ylabel', 'Amplitude [a.u.]'), ...
    struct('data', combined_mean_pw_values, 'mean', combined_mean_pw, ...
           'std', combined_std_pw, 'title', 'Peak Width @ 50%', 'ylabel', 'Time [s]'), ...
    struct('data', combined_mean_pw_values_75, 'mean', combined_mean_pw_75, ...
           'std', combined_std_pw_75, 'title', 'Peak Width @ 75%', 'ylabel', 'Time [s]'), ...
    struct('data', combined_mean_pw_values_25, 'mean', combined_mean_pw_25, ...
           'std', combined_std_pw_25, 'title', 'Peak Width @ 25%', 'ylabel', 'Time [s]'), ...
    struct('data', combined_mean_ISI_values, 'mean', combined_mean_ISI, ...
           'std', combined_std_ISI, 'title', 'Mean ISI', 'ylabel', 'Time [s]'), ...
    struct('data', combined_mean_cv_ISI_values, 'mean', combined_mean_cv_ISI, ...
           'std', combined_std_cv_ISI, 'title', 'Mean cv ISI', 'ylabel', ' [a.u.]'), ...
    struct('data', combined_mean_time_to_max, 'mean', combined_mean_ttM, ...
           'std', combined_std_ttM, 'title', 'Mean Time-to-Max', 'ylabel', 'Time [s]')
};

% --- Open File for Writing ---
fileID = fopen(output_filename, 'w'); % 'w' means write (overwrite if exists)
if fileID == -1
    error('Cannot open file: %s', output_filename);
end
fprintf('Opened file %s for writing statistical results.\n', output_filename);

% --- Write Header to File and Command Window ---
header_line = '==================================================\n';
title_line = 'Statistical Analysis Results (Alpha = 0.05)\n';
fprintf(header_line);       % To Command Window
fprintf(title_line);        % To Command Window
fprintf(header_line);       % To Command Window
fprintf('\n');              % To Command Window

fprintf(fileID, header_line); % To File
fprintf(fileID, title_line);  % To File
fprintf(fileID, header_line); % To File
fprintf(fileID, '\n\n');      % To File


% --- Wrap main processing in try/catch to ensure file closure ---
try
    % Plot each metric in a subplot
    for i = 1:numel(metrics)
        nexttile;
        hold on;

        % --- Prepare Data for Plotting and Stats ---
        raw_data = metrics{i}.data;
        num_groups_raw = size(raw_data, 2);
        % Find columns (groups) that are NOT entirely NaN
        valid_cols_idx = find(~all(isnan(raw_data), 1));
        data_for_stats = raw_data(:, valid_cols_idx);
        labels_for_stats = x_labels(valid_cols_idx); % Labels corresponding to data used in stats
        num_groups_valid = size(data_for_stats, 2);

        % --- Statistical Analysis and Output ---
        metric_title_line = sprintf('--- Results for: %s ---\n', metrics{i}.title);
        fprintf(metric_title_line);       % To Command Window
        fprintf(fileID, metric_title_line); % To File

        if num_groups_valid > 1 % Only perform ANOVA if there's more than one valid group
            % 1. ANOVA
            [p_anova, tbl, stats] = anova1(data_for_stats, [], 'off'); % Use data from valid groups
            anova_result_line = sprintf('Overall ANOVA p-value: %.4f\n', p_anova);
            fprintf(anova_result_line);       % To Command Window
            fprintf(fileID, anova_result_line); % To File

            % 2. Post-Hoc Test (Tukey's HSD) if ANOVA is significant
            if p_anova < 0.05
                try % Add try-catch for multcompare as well
                    [c, m] = multcompare(stats, 'ctype', 'tukey-kramer', 'display', 'off'); % Suppress figure
                    % Filter for significant pairs (p < 0.05)
                    significant_pairs_data = c(c(:, 6) < 0.05, :);
                    if isempty(significant_pairs_data)
                        no_pairwise_line = '  ANOVA significant, but no pairwise differences found with Tukey HSD (p < 0.05).\n';
                        fprintf(no_pairwise_line);        % To Command Window
                        fprintf(fileID, no_pairwise_line);  % To File
                    else
                        pairwise_header_line = '  Significant Pairwise Differences (Tukey HSD, p < 0.05):\n';
                        fprintf(pairwise_header_line);        % To Command Window
                        fprintf(fileID, pairwise_header_line);  % To File
                        for k = 1:size(significant_pairs_data, 1)
                            group1_idx = significant_pairs_data(k, 1); % Index within data_for_stats/labels_for_stats
                            group2_idx = significant_pairs_data(k, 2); % Index within data_for_stats/labels_for_stats
                            p_pair = significant_pairs_data(k, 6);
                            % Get means from stats structure (more reliable than recalculating)
                            mean1 = stats.means(group1_idx);
                            mean2 = stats.means(group2_idx);
                            % Calculate SD from the data used in ANOVA
                            std1 = nanstd(data_for_stats(:, group1_idx));
                            std2 = nanstd(data_for_stats(:, group2_idx));
                            % Get corresponding labels
                            label1 = labels_for_stats{group1_idx};
                            label2 = labels_for_stats{group2_idx};
                            pairwise_detail_line = sprintf('    - %s (Mean=%.3f, SD=%.3f) vs %s (Mean=%.3f, SD=%.3f): p = %.4f\n', ...
                                    label1, mean1, std1, label2, mean2, std2, p_pair);
                            fprintf(pairwise_detail_line);        % To Command Window
                            fprintf(fileID, pairwise_detail_line);  % To File
                        end
                    end
                catch ME_mc
                     mc_error_line = sprintf('  ERROR during post-hoc test for %s: %s\n', metrics{i}.title, ME_mc.message);
                     fprintf(mc_error_line);       % To Command Window
                     fprintf(fileID, mc_error_line); % To File
                end
            else
                 anova_not_sig_line = '  ANOVA not significant (p >= 0.05), skipping pairwise comparisons.\n';
                 fprintf(anova_not_sig_line);        % To Command Window
                 fprintf(fileID, anova_not_sig_line);  % To File
            end
        elseif num_groups_valid == 1
             one_group_line = '  Only one valid group present, skipping statistical comparison.\n';
             fprintf(one_group_line);        % To Command Window
             fprintf(fileID, one_group_line);  % To File
             % Optionally print Mean/SD for the single group
             mean_single = nanmean(data_for_stats);
             std_single = nanstd(data_for_stats);
             single_group_stats_line = sprintf('    - %s: Mean=%.3f, SD=%.3f\n', labels_for_stats{1}, mean_single, std_single);
             fprintf(single_group_stats_line);       % To Command Window
             fprintf(fileID, single_group_stats_line); % To File
        else % num_groups_valid == 0
             no_data_line = '  No valid data groups found for analysis.\n';
             fprintf(no_data_line);        % To Command Window
             fprintf(fileID, no_data_line);  % To File
        end
        fprintf('\n');          % To Command Window
        fprintf(fileID, '\n');    % To File (Add a blank line for readability in the file too)

        % --- Plotting (remains unchanged) ---
        % Plot swarm points for current metric
        for j = 1:size(metrics{i}.data, 2)
            non_nan_data = metrics{i}.data(~isnan(metrics{i}.data(:, j)), j);
            if ~isempty(non_nan_data)
                swarmchart(repmat(j, numel(non_nan_data), 1), non_nan_data, 35, cmap(j,:), ...
                          'filled', 'MarkerFaceAlpha', 0.5, 'MarkerEdgeColor', cmap(j,:), 'XJitterWidth', 0.5);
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
        hold off;
    end

    % --- Close the file after the loop finishes successfully ---
    fclose(fileID);
    fprintf('Successfully wrote statistical results to %s\n', output_filename);

catch ME
    % --- In case of error, close the file and rethrow the error ---
    fprintf('An error occurred during processing.\n');
    if fileID ~= -1 % Check if file was successfully opened before trying to close
        fclose(fileID);
        fprintf('File %s closed due to error.\n', output_filename);
    end
    rethrow(ME); % Display the error that occurred
end


% Add overall title and adjust layout
title(t, 'Combined Analysis Across Experimental Runs', 'FontWeight', 'bold');
% Adjust figure size for better visibility
set(gcf, 'Position', [100 100 1200 800]);


%%  Plot Time Series of Mean Peak Amplitude for Each Data File
% figure;
% hold on;
% % Create consistent colormap
% cmap = cool(length(all_mean_pa_values)); % Different color for each file
% 
% % Find the minimum length among all data sets
% min_length = min(cellfun(@length, all_mean_pa_values));
% 
% % Plot each file's time series
% for i = 1:length(all_mean_pa_values)
%     % Get current data and time points
%     current_data = all_mean_pa_values{i};
%     num_points = length(current_data);
% 
%     % Use index as x-axis
%     index_points = 1:min_length; % Use index based on min_length
% 
%     % Truncate data to match the minimum length
%     if num_points >= min_length
%         % Truncate data if it's longer than or equal to min_length
%         truncated_data = current_data(1:min_length);
%     else
%         %if data is shorter than min_length, only plot the available data.
%         truncated_data = current_data;
%         index_points = 1:num_points;
%     end
% 
%     % Plot with unique color and display name
%     plot(index_points, truncated_data, 'o-', ...
%         'Color', cmap(i,:), ...
%         'MarkerFaceColor', cmap(i,:), ...
%         'MarkerSize', 6, ...
%         'LineWidth', 1.5, ...
%         'DisplayName', x_labels{i});
%     hold on
% end
% 
% 
% % Add labels and formatting
% xlabel('Data Point Index (Aligned to Shortest Length)');
% ylabel('Peak Amplitude [a.u.]');
% title('Mean Peak Amplitude Over Data Point Index (Truncated to Shortest Length)');
% grid on;
% legend('Location', 'bestoutside');
% set(gca, 'FontSize', 12);
% % Adjust figure size
% set(gcf, 'Position', [100 100 800 600]);
%%  Plot Time Series of Mean Peak Amplitude for Each Data File normalized
% figure;
% hold on;
% 
% % Create consistent colormap
% cmap = lines(length(all_mean_pa_values)); % Different color for each file
% 
% % Find maximum length to normalize time
% max_length = max(cellfun(@length, all_mean_pa_values));
% 
% % Plot each file's time series
% for i = 1:length(all_mean_pa_values)
%     % Get current data and time points
%     current_data = all_mean_pa_values{i};
%     num_points = length(current_data);
% 
%     % Create normalized time axis (0 to 1)
%     if num_points > 1
%         time_points = linspace(0, 1, num_points);
%     else
%         time_points = 0.5; % Center single points
%     end
% 
%     % Plot with unique color and display name
%     plot(time_points, current_data, 'o-', ...
%         'Color', cmap(i,:), ...
%         'MarkerFaceColor', cmap(i,:), ...
%         'MarkerSize', 6, ...
%         'LineWidth', 1.5, ...
%         'DisplayName', x_labels{i});
% end
% 
% % Add labels and formatting
% xlabel('Normalized Time (0 to 1)');
% ylabel('Peak Amplitude [a.u.]');
% title('Mean Peak Amplitude Over Time Across Data Files');
% grid on;
% legend('Location', 'bestoutside');
% set(gca, 'FontSize', 12);
% 
% % Adjust figure size
% set(gcf, 'Position', [100 100 800 600]);
 %% Statistics Prep
% % Initialize variables to store combined data
% figure;
% time_points_combined = [];
% group_combined = [];
% values_combined = [];
% 
% % Determine the maximum length among the arrays
% max_length = max(cellfun(@length, all_mean_pa_values));
% 
% % Loop through each file's data
% for i = 1:length(all_mean_pa_values)
%     % Extract the current data from the cell array
%     % current_data = all_uniqueArea{i};
%     % current_data = all_mean_freq_values{i};
%     % current_data = all_mean_pa_values{i};
%     current_data = all_mean_ptp_values{i};
%     % current_data = all_cv_ISI_values{i};
% 
%     % Ensure current_data is a row vector
%     if iscolumn(current_data)
%         current_data = current_data';
%     end
% 
%     % Pad the data with NaN to make it equal to the maximum length
%     if length(current_data) < max_length
%         current_data = [current_data, NaN(1, max_length - length(current_data))];
%     end
%     % 
%     % % Generate normalized time points
%     % num_points = length(current_data(~isnan(current_data))); % Exclude NaNs for time scaling
%     % if num_points > 1
%     %     time_points = linspace(0, 1, num_points);
%     % else
%     %     time_points = 0.5; % Handle single data points
%     % end
%     % Pad time_points to match max_length
%     % time_points = [time_points, NaN(1, max_length - length(time_points))];
% 
%     % Assign time points as column numbers (1, 2, 3, ..., max_length)
%     time_points = 1:max_length;
% 
%     % Combine data for ANOVA
%     time_points_combined = [time_points_combined; time_points]; % Rows per group
%     group_combined = [group_combined; i * ones(1, max_length)]; % File identifier
%     values_combined = [values_combined; current_data]; % Peak amplitude values
% end
% valid_rows = ~all(isnan(values_combined), 2); 
% valid_columns = ~all(isnan(values_combined), 1); 
% % Filter rows and columns separately
% filtered_values = values_combined(valid_rows, valid_columns);
% filtered_time_points = time_points_combined(valid_rows, valid_columns);
% filtered_group = group_combined(valid_rows, valid_columns);
% 
% % Construct ANOVA table
% anova_table = table(filtered_time_points(:), filtered_group(:), filtered_values(:), ...
%     'VariableNames', {'Time', 'Group', 'Values'});
% 
% % Perform two-way ANOVA
% disp('Performing Two-Way ANOVA...');
% [p, table, stats] = anovan(values_combined(:), ...
%     {time_points_combined(:), group_combined(:)}, ...
%     'model', 'interaction', ...
%     'varnames', {'Time', 'Group'});
% 
% % Display ANOVA results
% disp('ANOVA Results:');
% % disp(table);
% 
% % Post-hoc analysis for multiple comparisons
% disp('Performing Multiple Comparisons...');
% results = multcompare(stats, 'Dimension', 1); % Compare across time points
% disp(results);
% 

%% Figure with 4 subplots of amplitude, frequency, peak-to-peak and area with mean and standard deviation
figure;
cmap = cool(length(all_mean_pa_values));

min_length = min(cellfun(@length, all_mean_pa_values));
% Subplot 1: Mean Peak Amplitude with mean±std
subplot(2, 2, 1);
% Plot individual lines
for i = 1:length(all_mean_pa_values)
    current_data = all_mean_pa_values{i};
    num_points = length(current_data);
    
    index_points = 1:min_length;

        % Truncate data to match the minimum length
    if num_points >= min_length
        % Truncate data if it's longer than or equal to min_length
        truncated_data = current_data(1:min_length);
    else
        %if data is shorter than min_length, only plot the available data.
        truncated_data = current_data;
        index_points = 1:num_points;
    end
    
    h = plot(index_points, truncated_data, 'o-', ...
        'Color', [cmap(i,:) 0.3], ... % semi-transparent
        'MarkerFaceColor', cmap(i,:), ...
        'MarkerSize', 3, ...
        'LineWidth', 1, ...
        'DisplayName', x_labels{i});
    hold on;
end
% Calculate and plot mean±std
[mean_pa, std_pa, index_time_pa] = calculate_stats_truncate(all_mean_pa_values);
plot(index_time_pa, mean_pa, 'k-', 'LineWidth', 2, 'DisplayName', 'Mean');
fill([index_time_pa, fliplr(index_time_pa)], ...
     [mean_pa + std_pa, fliplr(mean_pa - std_pa)], ...
     'k', 'FaceAlpha', 0.2, 'EdgeColor', 'none', 'DisplayName', 'Mean±STD');
xlabel('Data Point Index');
ylabel('Peak Amplitude [\DeltaF/F0]');
title('Mean Peak Amplitude');
grid on;
set(gca, 'FontSize', 10);

% Subplot 2: Mean Frequency Values with mean±std
subplot(2, 2, 2);
% Plot individual lines
for i = 1:length(all_mean_freq_values)
    current_data = all_mean_freq_values{i};
    num_points = length(current_data);
    
    index_points = 1:min_length;

        % Truncate data to match the minimum length
    if num_points >= min_length
        % Truncate data if it's longer than or equal to min_length
        truncated_data = current_data(1:min_length);
    else
        %if data is shorter than min_length, only plot the available data.
        truncated_data = current_data;
        index_points = 1:num_points;
    end
    
    h = plot(index_points, truncated_data, 'o-', ...
        'Color', [cmap(i,:) 0.3], ... % semi-transparent
        'MarkerFaceColor', cmap(i,:), ...
        'MarkerSize', 3, ...
        'LineWidth', 1, ...
        'DisplayName', x_labels{i});
    hold on;
end
% Calculate and plot mean±std
[mean_freq, std_freq, index_time_freq] = calculate_stats_truncate(all_mean_freq_values);
plot(index_time_freq, mean_freq, 'k-', 'LineWidth', 2, 'DisplayName', 'Mean');
fill([index_time_freq, fliplr(index_time_freq)], ...
     [mean_freq + std_freq, fliplr(mean_freq - std_freq)], ...
     'k', 'FaceAlpha', 0.2, 'EdgeColor', 'none', 'DisplayName', 'Mean±STD');
xlabel('Data Point Index');
ylabel('Frequency [Hz]');
xlim([1 4])
title('Mean Frequency');
grid on;
set(gca, 'FontSize', 10);

% Subplot 3: Mean Peak-to-Peak Values with mean±std
subplot(2, 2, 3);
% Plot individual lines
for i = 1:length(all_mean_ptp_values)
    current_data = all_mean_ptp_values{i};
    num_points = length(current_data);
    
    index_points = 1:min_length;

        % Truncate data to match the minimum length
    if num_points >= min_length
        % Truncate data if it's longer than or equal to min_length
        truncated_data = current_data(1:min_length);
    else
        %if data is shorter than min_length, only plot the available data.
        truncated_data = current_data;
        index_points = 1:num_points;
    end
    
    h = plot(index_points, truncated_data, 'o-', ...
        'Color', [cmap(i,:) 0.3], ... % semi-transparent
        'MarkerFaceColor', cmap(i,:), ...
        'MarkerSize', 3, ...
        'LineWidth', 1, ...
        'DisplayName', x_labels{i});
    hold on;
end
% Calculate and plot mean±std
[mean_ptp, std_ptp, index_time_ptp] = calculate_stats_truncate(all_mean_ptp_values);
plot(index_time_ptp, mean_ptp, 'k-', 'LineWidth', 2, 'DisplayName', 'Mean');
fill([index_time_ptp, fliplr(index_time_ptp)], ...
     [mean_ptp + std_ptp, fliplr(mean_ptp - std_ptp)], ...
     'k', 'FaceAlpha', 0.2, 'EdgeColor', 'none', 'DisplayName', 'Mean±STD');
xlabel('Data Point Index');
ylabel('Peak-to-Peak [s]');
title('Mean Peak-to-Peak Values');
grid on;
set(gca, 'FontSize', 10);

% Subplot 4: Unique Areas
subplot(2, 2, 4);
% Check if all_uniqueArea is a cell array of time series or a single value per file
if iscell(all_uniqueArea)
    % Plot individual lines
    for i = 1:length(all_uniqueArea)
        current_data = all_uniqueArea{i};
        num_points = length(current_data);
    index_points = 1:min_length;

        % Truncate data to match the minimum length
    if num_points >= min_length
        % Truncate data if it's longer than or equal to min_length
        truncated_data = current_data(1:min_length);
    else
        %if data is shorter than min_length, only plot the available data.
        truncated_data = current_data;
        index_points = 1:num_points;
    end
    
    h = plot(index_points, truncated_data, 'o-', ...
        'Color', [cmap(i,:) 0.3], ... % semi-transparent
        'MarkerFaceColor', cmap(i,:), ...
        'MarkerSize', 3, ...
        'LineWidth', 1, ...
        'DisplayName', x_labels{i});
    hold on;
    end
    
    % Calculate and plot mean±std
    [mean_area, std_area, index_time_area] = calculate_stats_truncate(all_uniqueArea);
    plot(index_time_area, mean_area, 'k-', 'LineWidth', 2, 'DisplayName', 'Mean');
    fill([index_time_area, fliplr(index_time_area)], ...
         [mean_area + std_area, fliplr(mean_area - std_area)], ...
         'k', 'FaceAlpha', 0.2, 'EdgeColor', 'none', 'DisplayName', 'Mean±STD');
    
    xlabel('Data Point Index');
else
    % Plot as bar chart if it's a vector of single values
    bar(1:length(all_uniqueArea), all_uniqueArea);
    hold on;
    % Calculate mean and std
    mean_area = mean(all_uniqueArea);
    std_area = std(all_uniqueArea);
    % Add error bars
    errorbar(1:length(all_uniqueArea), all_uniqueArea, std_area, 'k.', 'LineWidth', 1.5);
    % Add horizontal line for mean
    plot([0.5, length(all_uniqueArea)+0.5], [mean_area, mean_area], 'r-', 'LineWidth', 2, 'DisplayName', 'Mean');
    
    set(gca, 'XTick', 1:length(x_labels), 'XTickLabel', x_labels);
    xtickangle(45);
    xlabel('Data Files');
    
    % Add text with mean and std
    text(length(all_uniqueArea)/2, max(all_uniqueArea)*0.9, ...
         sprintf('Mean: %.2f ± %.2f', mean_area, std_area), ...
         'HorizontalAlignment', 'center', 'BackgroundColor', [1 1 1 0.7]);
end
ylabel('Area [\mum²]');
title('Unique Areas');
grid on;
set(gca, 'FontSize', 10);
% Add a single legend for all subplots at the bottom of the figure
hL = legend('show');
newPosition = [0.5, 0.02, 0, 0];
newUnits = 'normalized';
set(hL, 'Position', newPosition, 'Units', newUnits);
set(hL, 'Orientation', 'horizontal');
% Adjust figure size and add overall title
set(gcf, 'Position', [100 100 1000 800]);
sgtitle('Measurement Analysis with Mean ± STD', 'FontSize', 14, 'FontWeight', 'bold');
% Adjust subplot spacing
set(gcf, 'Units', 'normalized');
set(gcf, 'defaultAxesColorOrder', [0 0 0; 0 0 0]);
set(gcf, 'defaultAxesColorOrder', [0 0 0; 0 0 0]);

%% Figure with 4 subplots of cv_ISI, peak width 25%, 75% and time to Max with mean and standard deviation
figure;
cmap = cool(length(all_mean_cv_ISI_values));

% Subplot 1: Mean CV ISI Values with mean±std
subplot(2, 2, 1);
min_length_cv = min(cellfun(@length, all_mean_cv_ISI_values));
% Plot individual lines
for i = 1:length(all_mean_cv_ISI_values)
    current_data = all_mean_cv_ISI_values{i};
    num_points = length(current_data);
    
    index_points = 1:min_length_cv;
    if num_points >= min_length_cv
        truncated_data = current_data(1:min_length_cv);
    else
        truncated_data = current_data;
        index_points = 1:num_points;
    end
    
    plot(index_points, truncated_data, 'o-', ...
         'Color', [cmap(i,:) 0.3], ...
         'MarkerFaceColor', cmap(i,:), ...
         'MarkerSize', 3, ...
         'LineWidth', 1, ...
         'DisplayName', x_labels{i});
    hold on;
end
% Calculate and plot mean±std for CV ISI Values
matrix_cv = NaN(length(all_mean_cv_ISI_values), min_length_cv);
for i = 1:length(all_mean_cv_ISI_values)
    if length(all_mean_cv_ISI_values{i}) >= min_length_cv
        matrix_cv(i, :) = all_mean_cv_ISI_values{i}(1:min_length_cv);
    else
        matrix_cv(i, 1:length(all_mean_cv_ISI_values{i})) = all_mean_cv_ISI_values{i};
    end
end
mean_cv = nanmean(matrix_cv, 1);
std_cv = nanstd(matrix_cv, 0, 1);
index_time_cv = 1:min_length_cv;
plot(index_time_cv, mean_cv, 'k-', 'LineWidth', 2, 'DisplayName', 'Mean');
fill([index_time_cv, fliplr(index_time_cv)], ...
     [mean_cv + std_cv, fliplr(mean_cv - std_cv)], ...
     'k', 'FaceAlpha', 0.2, 'EdgeColor', 'none', 'DisplayName', 'Mean±STD');
xlabel('Data Point Index');
xlim([1 4])
ylabel('CV ISI');
title('Mean CV ISI Values');
grid on;
set(gca, 'FontSize', 10);

% Subplot 2: Mean PW Values (25th Percentile) with mean±std
subplot(2, 2, 2);
min_length_pw25 = min(cellfun(@length, all_mean_pw_values_25));
% Plot individual lines
for i = 1:length(all_mean_pw_values_25)
    current_data = all_mean_pw_values_25{i};
    num_points = length(current_data);
    
    index_points = 1:min_length_pw25;
    if num_points >= min_length_pw25
        truncated_data = current_data(1:min_length_pw25);
    else
        truncated_data = current_data;
        index_points = 1:num_points;
    end
    
    plot(index_points, truncated_data, 'o-', ...
         'Color', [cmap(i,:) 0.3], ...
         'MarkerFaceColor', cmap(i,:), ...
         'MarkerSize', 3, ...
         'LineWidth', 1, ...
         'DisplayName', x_labels{i});
    hold on;
end
% Calculate and plot mean±std for PW (25th Percentile) Values
matrix_pw25 = NaN(length(all_mean_pw_values_25), min_length_pw25);
for i = 1:length(all_mean_pw_values_25)
    if length(all_mean_pw_values_25{i}) >= min_length_pw25
        matrix_pw25(i, :) = all_mean_pw_values_25{i}(1:min_length_pw25);
    else
        matrix_pw25(i, 1:length(all_mean_pw_values_25{i})) = all_mean_pw_values_25{i};
    end
end
mean_pw25 = nanmean(matrix_pw25, 1);
std_pw25 = nanstd(matrix_pw25, 0, 1);
index_time_pw25 = 1:min_length_pw25;
plot(index_time_pw25, mean_pw25, 'k-', 'LineWidth', 2, 'DisplayName', 'Mean');
fill([index_time_pw25, fliplr(index_time_pw25)], ...
     [mean_pw25 + std_pw25, fliplr(mean_pw25 - std_pw25)], ...
     'k', 'FaceAlpha', 0.2, 'EdgeColor', 'none', 'DisplayName', 'Mean±STD');
xlabel('Data Point Index');
ylabel('PW (25th Percentile)');
title('Mean PW Values - 25th Percentile');
grid on;
set(gca, 'FontSize', 10);

% Subplot 3: Mean PW Values (75th Percentile) with mean±std
subplot(2, 2, 3);
min_length_pw75 = min(cellfun(@length, all_mean_pw_values_75));
% Plot individual lines
for i = 1:length(all_mean_pw_values_75)
    current_data = all_mean_pw_values_75{i};
    num_points = length(current_data);
    
    index_points = 1:min_length_pw75;
    if num_points >= min_length_pw75
        truncated_data = current_data(1:min_length_pw75);
    else
        truncated_data = current_data;
        index_points = 1:num_points;
    end
    
    plot(index_points, truncated_data, 'o-', ...
         'Color', [cmap(i,:) 0.3], ...
         'MarkerFaceColor', cmap(i,:), ...
         'MarkerSize', 3, ...
         'LineWidth', 1, ...
         'DisplayName', x_labels{i});
    hold on;
end
% Calculate and plot mean±std for PW (75th Percentile) Values
matrix_pw75 = NaN(length(all_mean_pw_values_75), min_length_pw75);
for i = 1:length(all_mean_pw_values_75)
    if length(all_mean_pw_values_75{i}) >= min_length_pw75
        matrix_pw75(i, :) = all_mean_pw_values_75{i}(1:min_length_pw75);
    else
        matrix_pw75(i, 1:length(all_mean_pw_values_75{i})) = all_mean_pw_values_75{i};
    end
end
mean_pw75 = nanmean(matrix_pw75, 1);
std_pw75 = nanstd(matrix_pw75, 0, 1);
index_time_pw75 = 1:min_length_pw75;
plot(index_time_pw75, mean_pw75, 'k-', 'LineWidth', 2, 'DisplayName', 'Mean');
fill([index_time_pw75, fliplr(index_time_pw75)], ...
     [mean_pw75 + std_pw75, fliplr(mean_pw75 - std_pw75)], ...
     'k', 'FaceAlpha', 0.2, 'EdgeColor', 'none', 'DisplayName', 'Mean±STD');
xlabel('Data Point Index');
ylabel('PW (75th Percentile)');
title('Mean PW Values - 75th Percentile');
grid on;
set(gca, 'FontSize', 10);

% Subplot 4: Mean Time to Max with mean±std
subplot(2, 2, 4);
min_length_ttm = min(cellfun(@length, all_mean_time_to_max));
% Plot individual lines
for i = 1:length(all_mean_time_to_max)
    current_data = all_mean_time_to_max{i};
    num_points = length(current_data);
    
    index_points = 1:min_length_ttm;
    if num_points >= min_length_ttm
        truncated_data = current_data(1:min_length_ttm);
    else
        truncated_data = current_data;
        index_points = 1:num_points;
    end
    
    plot(index_points, truncated_data, 'o-', ...
         'Color', [cmap(i,:) 0.3], ...
         'MarkerFaceColor', cmap(i,:), ...
         'MarkerSize', 3, ...
         'LineWidth', 1, ...
         'DisplayName', x_labels{i});
    hold on;
end
% Calculate and plot mean±std for Time to Max Values
matrix_ttm = NaN(length(all_mean_time_to_max), min_length_ttm);
for i = 1:length(all_mean_time_to_max)
    if length(all_mean_time_to_max{i}) >= min_length_ttm
        matrix_ttm(i, :) = all_mean_time_to_max{i}(1:min_length_ttm);
    else
        matrix_ttm(i, 1:length(all_mean_time_to_max{i})) = all_mean_time_to_max{i};
    end
end
mean_ttm = nanmean(matrix_ttm, 1);
std_ttm = nanstd(matrix_ttm, 0, 1);
index_time_ttm = 1:min_length_ttm;
plot(index_time_ttm, mean_ttm, 'k-', 'LineWidth', 2, 'DisplayName', 'Mean');
fill([index_time_ttm, fliplr(index_time_ttm)], ...
     [mean_ttm + std_ttm, fliplr(mean_ttm - std_ttm)], ...
     'k', 'FaceAlpha', 0.2, 'EdgeColor', 'none', 'DisplayName', 'Mean±STD');
xlabel('Data Point Index');
ylabel('Time to Max');
title('Mean Time to Max');
grid on;
set(gca, 'FontSize', 10);

% Add a single legend for all subplots at the bottom of the figure
hL = legend('show');
newPosition = [0.5, 0.02, 0, 0];
newUnits = 'normalized';
set(hL, 'Position', newPosition, 'Units', newUnits);
set(hL, 'Orientation', 'horizontal');
% Adjust figure size and add overall title
set(gcf, 'Position', [100 100 1000 800]);
sgtitle('Measurement Analysis with Mean ± STD', 'FontSize', 14, 'FontWeight', 'bold');
% Adjust subplot spacing
set(gcf, 'Units', 'normalized');
set(gcf, 'defaultAxesColorOrder', [0 0 0; 0 0 0]);
%% Figure with 4 subplots of amplitude, frequency, peak-to-peak and area with mean and standard deviation Normalized
% figure;
% cmap = cool(length(all_mean_pa_values));
% 
% 
% % Subplot 1: Mean Peak Amplitude with mean±std
% subplot(2, 2, 1);
% % Plot individual lines
% for i = 1:length(all_mean_pa_values)
%     current_data = all_mean_pa_values{i};
%     num_points = length(current_data);
% 
%     if num_points > 1
%         time_points = linspace(0, 1, num_points);
%     else
%         time_points = 0.5;
%     end
% 
%     h = plot(time_points, current_data, 'o-', ...
%         'Color', [cmap(i,:) 0.3], ... % semi-transparent
%         'MarkerFaceColor', cmap(i,:), ...
%         'MarkerSize', 3, ...
%         'LineWidth', 1, ...
%         'DisplayName', x_labels{i});
%     hold on;
% end
% 
% % Calculate and plot mean±std
% [mean_pa, std_pa, norm_time_pa] = calculate_stats(all_mean_pa_values);
% plot(norm_time_pa, mean_pa, 'k-', 'LineWidth', 2, 'DisplayName', 'Mean');
% fill([norm_time_pa, fliplr(norm_time_pa)], ...
%      [mean_pa + std_pa, fliplr(mean_pa - std_pa)], ...
%      'k', 'FaceAlpha', 0.2, 'EdgeColor', 'none', 'DisplayName', 'Mean±STD');
% 
% xlabel('Normalized Time (0 to 1)');
% ylabel('Peak Amplitude [\DeltaF/F0]');
% title('Mean Peak Amplitude');
% grid on;
% set(gca, 'FontSize', 10);
% 
% % Subplot 2: Mean Frequency Values with mean±std
% subplot(2, 2, 2);
% % Plot individual lines
% for i = 1:length(all_mean_freq_values)
%     current_data = all_mean_freq_values{i};
%     num_points = length(current_data);
% 
%     if num_points > 1
%         time_points = linspace(0, 1, num_points);
%     else
%         time_points = 0.5;
%     end
% 
%     plot(time_points, current_data, 'o-', ...
%         'Color', [cmap(i,:) 0.3], ... % semi-transparent
%         'MarkerFaceColor', cmap(i,:), ...
%         'MarkerSize', 3, ...
%         'LineWidth', 1, ...
%         'DisplayName', x_labels{i});
%     hold on;
% end
% 
% % Calculate and plot mean±std
% [mean_freq, std_freq, norm_time_freq] = calculate_stats(all_mean_freq_values);
% plot(norm_time_freq, mean_freq, 'k-', 'LineWidth', 2, 'DisplayName', 'Mean');
% fill([norm_time_freq, fliplr(norm_time_freq)], ...
%      [mean_freq + std_freq, fliplr(mean_freq - std_freq)], ...
%      'k', 'FaceAlpha', 0.2, 'EdgeColor', 'none', 'DisplayName', 'Mean±STD');
% 
% xlabel('Normalized Time (0 to 1)');
% ylabel('Frequency [Hz]');
% title('Mean Frequency');
% grid on;
% set(gca, 'FontSize', 10);
% 
% % Subplot 3: Mean Peak-to-Peak Values with mean±std
% subplot(2, 2, 3);
% % Plot individual lines
% for i = 1:length(all_mean_ptp_values)
%     current_data = all_mean_ptp_values{i};
%     num_points = length(current_data);
% 
%     if num_points > 1
%         time_points = linspace(0, 1, num_points);
%     else
%         time_points = 0.5;
%     end
% 
%     plot(time_points, current_data, 'o-', ...
%         'Color', [cmap(i,:) 0.3], ... % semi-transparent
%         'MarkerFaceColor', cmap(i,:), ...
%         'MarkerSize', 3, ...
%         'LineWidth', 1, ...
%         'DisplayName', x_labels{i});
%     hold on;
% end
% 
% % Calculate and plot mean±std
% [mean_ptp, std_ptp, norm_time_ptp] = calculate_stats(all_mean_ptp_values);
% plot(norm_time_ptp, mean_ptp, 'k-', 'LineWidth', 2, 'DisplayName', 'Mean');
% fill([norm_time_ptp, fliplr(norm_time_ptp)], ...
%      [mean_ptp + std_ptp, fliplr(mean_ptp - std_ptp)], ...
%      'k', 'FaceAlpha', 0.2, 'EdgeColor', 'none', 'DisplayName', 'Mean±STD');
% 
% xlabel('Normalized Time (0 to 1)');
% ylabel('Peak-to-Peak [s]');
% title('Mean Peak-to-Peak Values');
% grid on;
% set(gca, 'FontSize', 10);
% 
% % Subplot 4: Unique Areas
% subplot(2, 2, 4);
% % Check if all_uniqueArea is a cell array of time series or a single value per file
% if iscell(all_uniqueArea)
%     % Plot individual lines
%     for i = 1:length(all_uniqueArea)
%         current_data = all_uniqueArea{i};
%         num_points = length(current_data);
% 
%         if num_points > 1
%             time_points = linspace(0, 1, num_points);
%         else
%             time_points = 0.5;
%         end
% 
%         plot(time_points, current_data, 'o-', ...
%             'Color', [cmap(i,:) 0.3], ... % semi-transparent
%             'MarkerFaceColor', cmap(i,:), ...
%             'MarkerSize', 3, ...
%             'LineWidth', 1, ...
%             'DisplayName', x_labels{i});
%         hold on;
%     end
% 
%     % Calculate and plot mean±std
%     [mean_area, std_area, norm_time_area] = calculate_stats(all_uniqueArea);
%     plot(norm_time_area, mean_area, 'k-', 'LineWidth', 2, 'DisplayName', 'Mean');
%     fill([norm_time_area, fliplr(norm_time_area)], ...
%          [mean_area + std_area, fliplr(mean_area - std_area)], ...
%          'k', 'FaceAlpha', 0.2, 'EdgeColor', 'none', 'DisplayName', 'Mean±STD');
% 
%     xlabel('Normalized Time (0 to 1)');
% else
%     % Plot as bar chart if it's a vector of single values
%     bar(1:length(all_uniqueArea), all_uniqueArea);
%     hold on;
%     % Calculate mean and std
%     mean_area = mean(all_uniqueArea);
%     std_area = std(all_uniqueArea);
%     % Add error bars
%     errorbar(1:length(all_uniqueArea), all_uniqueArea, std_area, 'k.', 'LineWidth', 1.5);
%     % Add horizontal line for mean
%     plot([0.5, length(all_uniqueArea)+0.5], [mean_area, mean_area], 'r-', 'LineWidth', 2, 'DisplayName', 'Mean');
% 
%     set(gca, 'XTick', 1:length(x_labels), 'XTickLabel', x_labels);
%     xtickangle(45);
%     xlabel('Data Files');
% 
%     % Add text with mean and std
%     text(length(all_uniqueArea)/2, max(all_uniqueArea)*0.9, ...
%          sprintf('Mean: %.2f ± %.2f', mean_area, std_area), ...
%          'HorizontalAlignment', 'center', 'BackgroundColor', [1 1 1 0.7]);
% end
% 
% ylabel('Area [\mum²]');
% title('Unique Areas');
% grid on;
% set(gca, 'FontSize', 10);
% 
% % Add a single legend for all subplots at the bottom of the figure
% hL = legend('show');
% newPosition = [0.5, 0.02, 0, 0];
% newUnits = 'normalized';
% set(hL, 'Position', newPosition, 'Units', newUnits);
% set(hL, 'Orientation', 'horizontal');
% 
% % Adjust figure size and add overall title
% set(gcf, 'Position', [100 100 1000 800]);
% sgtitle('Measurement Analysis with Mean ± STD', 'FontSize', 14, 'FontWeight', 'bold');
% 
% % Adjust subplot spacing
% set(gcf, 'Units', 'normalized');
% set(gcf, 'defaultAxesColorOrder', [0 0 0; 0 0 0]);
%% Figure with 4 subplots of cv_ISI, peak width 25%, 75% and time to Max with mean and standard deviation normalized
% figure;
% % Subplot 1: Mean CV ISI Values with mean±std
% cmap = cool(length(all_mean_cv_ISI_values));
% subplot(2, 2, 1);
% % Plot individual lines
% for i = 1:length(all_mean_cv_ISI_values)
%     current_data = all_mean_cv_ISI_values{i};
%     num_points = length(current_data);
% 
%     if num_points > 1
%         time_points = linspace(0, 1, num_points);
%     else
%         time_points = 0.5;
%     end
% 
%     plot(time_points, current_data, 'o-', ...
%          'Color', [cmap(i,:) 0.3], ... % semi-transparent
%          'MarkerFaceColor', cmap(i,:), ...
%          'MarkerSize', 3, ...
%          'LineWidth', 1, ...
%          'DisplayName', x_labels{i});
%     hold on;
% end
% % Calculate and plot mean±std for CV ISI Values
% [mean_cv, std_cv, norm_time_cv] = calculate_stats(all_mean_cv_ISI_values);
% plot(norm_time_cv, mean_cv, 'k-', 'LineWidth', 2, 'DisplayName', 'Mean');
% fill([norm_time_cv, fliplr(norm_time_cv)], ...
%      [mean_cv + std_cv, fliplr(mean_cv - std_cv)], ...
%      'k', 'FaceAlpha', 0.2, 'EdgeColor', 'none', 'DisplayName', 'Mean±STD');
% 
% xlabel('Normalized Time (0 to 1)');
% % xlim([0 0.3])
% ylabel('CV ISI');
% title('Mean CV ISI Values');
% grid on;
% set(gca, 'FontSize', 10);
% 
% % Subplot 2: Mean PW Values (25th Percentile) with mean±std
% cmap = cool(length(all_mean_pw_values_25));
% subplot(2, 2, 2);
% % Plot individual lines
% for i = 1:length(all_mean_pw_values_25)
%     current_data = all_mean_pw_values_25{i};
%     num_points = length(current_data);
% 
%     if num_points > 1
%         time_points = linspace(0, 1, num_points);
%     else
%         time_points = 0.5;
%     end
% 
%     plot(time_points, current_data, 'o-', ...
%          'Color', [cmap(i,:) 0.3], ...
%          'MarkerFaceColor', cmap(i,:), ...
%          'MarkerSize', 3, ...
%          'LineWidth', 1, ...
%          'DisplayName', x_labels{i});
%     hold on;
% end
% % Calculate and plot mean±std for PW (25th Percentile) Values
% [mean_pw25, std_pw25, norm_time_pw25] = calculate_stats(all_mean_pw_values_25);
% plot(norm_time_pw25, mean_pw25, 'k-', 'LineWidth', 2, 'DisplayName', 'Mean');
% fill([norm_time_pw25, fliplr(norm_time_pw25)], ...
%      [mean_pw25 + std_pw25, fliplr(mean_pw25 - std_pw25)], ...
%      'k', 'FaceAlpha', 0.2, 'EdgeColor', 'none', 'DisplayName', 'Mean±STD');
% 
% xlabel('Normalized Time (0 to 1)');
% ylabel('PW (25th Percentile)');
% title('Mean PW Values - 25th Percentile');
% grid on;
% set(gca, 'FontSize', 10);
% 
% % Subplot 3: Mean PW Values (75th Percentile) with mean±std
% cmap = cool(length(all_mean_pw_values_75));
% subplot(2, 2, 3);
% % Plot individual lines
% for i = 1:length(all_mean_pw_values_75)
%     current_data = all_mean_pw_values_75{i};
%     num_points = length(current_data);
% 
%     if num_points > 1
%         time_points = linspace(0, 1, num_points);
%     else
%         time_points = 0.5;
%     end
% 
%     plot(time_points, current_data, 'o-', ...
%          'Color', [cmap(i,:) 0.3], ...
%          'MarkerFaceColor', cmap(i,:), ...
%          'MarkerSize', 3, ...
%          'LineWidth', 1, ...
%          'DisplayName', x_labels{i});
%     hold on;
% end
% % Calculate and plot mean±std for PW (75th Percentile) Values
% [mean_pw75, std_pw75, norm_time_pw75] = calculate_stats(all_mean_pw_values_75);
% plot(norm_time_pw75, mean_pw75, 'k-', 'LineWidth', 2, 'DisplayName', 'Mean');
% fill([norm_time_pw75, fliplr(norm_time_pw75)], ...
%      [mean_pw75 + std_pw75, fliplr(mean_pw75 - std_pw75)], ...
%      'k', 'FaceAlpha', 0.2, 'EdgeColor', 'none', 'DisplayName', 'Mean±STD');
% 
% xlabel('Normalized Time (0 to 1)');
% ylabel('PW (75th Percentile)');
% title('Mean PW Values - 75th Percentile');
% grid on;
% set(gca, 'FontSize', 10);
% 
% % Subplot 4: Mean Time to Max with mean±std
% cmap = cool(length(all_mean_time_to_max));
% subplot(2, 2, 4);
% % Plot individual lines
% for i = 1:length(all_mean_time_to_max)
%     current_data = all_mean_time_to_max{i};
%     num_points = length(current_data);
% 
%     if num_points > 1
%         time_points = linspace(0, 1, num_points);
%     else
%         time_points = 0.5;
%     end
% 
%     plot(time_points, current_data, 'o-', ...
%          'Color', [cmap(i,:) 0.3], ...
%          'MarkerFaceColor', cmap(i,:), ...
%          'MarkerSize', 3, ...
%          'LineWidth', 1, ...
%          'DisplayName', x_labels{i});
%     hold on;
% end
% % Calculate and plot mean±std for Time to Max Values
% [mean_ttm, std_ttm, norm_time_ttm] = calculate_stats(all_mean_time_to_max);
% plot(norm_time_ttm, mean_ttm, 'k-', 'LineWidth', 2, 'DisplayName', 'Mean');
% fill([norm_time_ttm, fliplr(norm_time_ttm)], ...
%      [mean_ttm + std_ttm, fliplr(mean_ttm - std_ttm)], ...
%      'k', 'FaceAlpha', 0.2, 'EdgeColor', 'none', 'DisplayName', 'Mean±STD');
% 
% xlabel('Normalized Time (0 to 1)');
% ylabel('Time to Max');
% title('Mean Time to Max');
% grid on;
% set(gca, 'FontSize', 10);
% 
% % Add a single legend for all subplots at the bottom of the figure
% hL = legend('show');
% newPosition = [0.5, 0.02, 0, 0];
% newUnits = 'normalized';
% set(hL, 'Position', newPosition, 'Units', newUnits);
% set(hL, 'Orientation', 'horizontal');
% 
% % Adjust figure size and add overall title
% set(gcf, 'Position', [100 100 1000 800]);
% sgtitle('Measurement Analysis with Mean ± STD', 'FontSize', 14, 'FontWeight', 'bold');
% 
% % Adjust subplot spacing
% set(gcf, 'Units', 'normalized');
% set(gcf, 'defaultAxesColorOrder', [0 0 0; 0 0 0]);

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
    % Get the amplitude values for the current run
    amp_values = combined_mean_pa_values(:,run_idx);
    
    % Find the organoid with the highest frequency
    % [~, best_organoid_idx] = max(freq_values);


    % Find the organoid with the highest amplitude
    [~, best_organoid_idx] = max(amp_values);
    
    % Get the intensity signal for the organoid with the highest frequency
    best_organoid_signal = combined_averaged_intensity_values{run_idx}{best_organoid_idx}(:); % Ensure it's a column vector
    
    % Get the time values for this run
    time_values = all_time{run_idx};
    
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
ylabel('Calcium Intensity (\DeltaF/F0)');
% xlim([0 6])
title('Highest Frequency Organoid Signal Per Run (Aligned by First Peak)');
% legend(x_labels, 'Location','northeast');
hold off;
%% Plot normalized First Peaks plus MEAN and STD 
% Initialize a new figure
figure;

hold on; % Keep all plots on the same figure
% Define the colormap
colormap_cool = cool(length(dataFiles));

% Plot the mean peak with shaded error bars, using the colormap
for i = 1:length(dataFiles)
    shadedErrorBar(combined_common_time(:, i), combined_mean_peak(:, i), combined_std_peak(:, i), {'-','Color', colormap_cool(i,:), 'LineWidth', 2}, 1);
end

set(gca, 'FontSize', 10);
set(gcf, 'Renderer', 'painters')

xlabel('Time relative to first peak [s]');
ylabel('Normalized Intensity');
title('Overlay of Mean ± STD of Normalized First Peaks for All Datafiles (Aligned)');
grid on;
% legend; % Add legend
% xlim([-0.2, 0.2]); % Set x-axis limits based on minimum and maximum time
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

for i = 1:numel(figHandles)
    fileNameFig = strcat(fileName, "_Fig" + i, ".svg");
    fileNameFig = fullfile(pathSave, fileNameFig);  % Concatenate path and file name
    saveas(figHandles(i), fileNameFig);  % Save figures as .svg files
end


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



