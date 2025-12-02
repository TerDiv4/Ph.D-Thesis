% Preamble
clearvars;
close all;
%%
% Ask the user for the input directory containing the TIFF stack images
input_dir = uigetdir('', 'Select the input directory');
all_files = dir(input_dir);
tiff_files = all_files(contains({all_files.name}, '.tif', 'IgnoreCase', true));
BatchChoice = choose_binary('Do you want to batch process multiple files?','Yes','No'); % Assuming choose_binary is a custom function you have
if BatchChoice == 1
    BatchProcess = 1;
else
    BatchProcess = 0;
end
NumNoFlash = 0; % Define no Flash counter
% !!!!IMPORTANT!!!! ADJUST ACCORDING TO YOUR SPECIFIC IMAGE SETTINGS
% Define parameters
ScaleFact = 1; % image scale factor value of 0.5 means half the size in the dimension x and y
% Define time increments per frame in s
timeIncr = 0.03; % Adjust this value based on your images
% Determine the scale (e.g., pixels per micrometer)
pixelsPerMicrometer = 1/1.1;  % Adjust this value based on your images
% Calculate the length of the scale bar in pixels
scaleLengthMicrometer = 100;  % Adjust this value based on your needs
scaleLengthPixels = scaleLengthMicrometer * pixelsPerMicrometer * ScaleFact;
% Initialize the dimensions of the image stack (to be determined)
stackWidth = 0; % Width of the stack
stackDepth = 0; % Depth (number of frames) of the stack
%% Analysis Parameters (New Section for User Adjustment)
% These parameters will be critical for your specific data
smoothing_window_size = 1; % Size of the moving average window for smoothing the time series (e.g., 3-7 frames)
peak_detection_threshold_std = 1; % Threshold for peak detection, e.g., 1.5 times the standard deviation of the derivative (Note: not directly used by findpeaks here)
min_peak_prominence = 0.01; % Minimum peak prominence for `findpeaks` (adjust based on your data's signal-to-noise)
min_peak_distance = 1; % Minimum distance between peaks in frames (e.g., to avoid detecting multiple points within one rhythmic beat)
%% Main Code
if BatchProcess == 0
    num_batch_files = 1;
    set(groot, 'DefaultFigureVisible', 'on'); % Ensure figure visibility is on for single processing
else
    set(groot, 'DefaultFigureVisible', 'off'); % turns figure visibility off for current Matlab session
    WaitFig = waitbar(0,'Please wait...'); % creates a waitbar window
    num_batch_files = numel(tiff_files); % variable for number of files to be processed
end
tic;

% Initialize a cell array to store results for each file (if batch processing)
all_organoid_results = cell(num_batch_files, 1);
% Initialize an array to store average AUCs for the boxplot
average_aucs_for_boxplot = zeros(num_batch_files, 1);


% Loop through each TIFF file in the input directory
for i = 1:num_batch_files

    % Create a new folder for the current TIFF stack
    output_folder_name = sprintf('Result_%d', i);
    output_folder = fullfile(input_dir, output_folder_name);

    if exist(output_folder,"dir")
        % If the directory exists, ensure we are in it or handle as needed
        % For now, just navigate if it exists
        cd(output_folder);
    else
        mkdir(output_folder);
        cd(output_folder);
    end

    % Read the TIFF stack image
    % Make sure tiffreadVolume is accessible (either part of MATLAB or on your path)
    if BatchProcess == 0
         % If not batch processing, allow user to select a single file
         [file_name, file_path] = uigetfile('*.tif', 'Select a TIFF stack image');
         if isequal(file_name,0)
             disp('User canceled file selection.');
             return;
         end
         full_tiff_path = fullfile(file_path, file_name);
         current_file_name = file_name;
    else
        full_tiff_path = fullfile(input_dir, tiff_files(i).name);
        current_file_name = tiff_files(i).name;
    end

    fprintf('Processing: %s\n', current_file_name);
    tiff_stack = tiffreadVolume(full_tiff_path);

    [stackHeight, stackWidth, stackDepth] = size(tiff_stack);

    % Define the new size
    new_size = [round(stackHeight*ScaleFact), round(stackWidth*ScaleFact), stackDepth]; % Use round for integer dimensions
    % Resize the 3D image
    tiff_stack_resized = imresize3(tiff_stack, new_size);

    % Display first frame (only if not batch processing or if you want to see it for every file)
    if BatchProcess == 0
        figure;
        imshow(tiff_stack_resized(:, :, 1), []); % Use [] for auto-scaling intensity
        title(sprintf('First Frame of %s (Resized)', current_file_name));
    end

    %% --- Analysis of Rhythmic Intensity Data ---

    % 1. Extract and Process Time-Series Data
    % Average intensity across x and y for each frame
    % The output will be a 1 x 1 x stackDepth array, reshape to 1D vector
    intensity_trace = squeeze(mean(mean(tiff_stack_resized, 1), 2));
    time_vector = (0:stackDepth-1) * timeIncr; % Time axis for plotting

    % Smooth the intensity trace to reduce noise
    smoothed_intensity_trace = movmean(intensity_trace, smoothing_window_size);

    % 2. Peak Detection
    % Using findpeaks for robust peak detection.
    % It's often better than just derivative zero-crossings for noisy biological data.
    % We are looking for peaks where the intensity goes up and comes back down.
    % 'MinPeakProminence' helps to ignore small fluctuations.
    % 'MinPeakDistance' helps to identify distinct beats.
    [peak_values, peak_locations] = findpeaks(smoothed_intensity_trace, 'MinPeakProminence', min_peak_prominence, 'MinPeakDistance', min_peak_distance);

    % If no peaks are found, skip this file or handle appropriately
    if isempty(peak_locations)
        warning('No significant peaks found in %s. Skipping area calculation.', current_file_name);
        organoid_results.FileName = current_file_name;
        organoid_results.NumPeaks = 0;
        organoid_results.PeakTimes = [];
        organoid_results.PeakAmplitudes = [];
        organoid_results.AUC_values = [];
        organoid_results.AverageAUC = NaN; % Set to NaN if no peaks
        average_aucs_for_boxplot(i) = NaN; % Store NaN for this file
        all_organoid_results{i} = organoid_results;
        cd(input_dir); % Go back to the input directory for the next iteration
        if BatchProcess == 1
            waitbar(i/num_batch_files, WaitFig, sprintf('Processing file %d of %d', i, num_batch_files));
        end
        continue; % Move to the next file
    end

    % 3. Baseline Detection
    % A simple approach for baseline for each peak is to find the local minimum before and after the peak.
    % More advanced methods might be needed for complex baseline drift.
    baseline_values = zeros(size(peak_locations));
    auc_values = zeros(size(peak_locations));

    for p = 1:length(peak_locations)
        current_peak_idx = peak_locations(p);

        % Find the start of the peak (trough before current peak)
        if p == 1
            % For the first peak, search from the beginning of the trace up to the peak
            [~, start_idx] = min(smoothed_intensity_trace(1:current_peak_idx));
        else
            % For subsequent peaks, search between the previous peak and the current peak
            prev_peak_idx = peak_locations(p-1);
            [~, local_min_idx_relative] = min(smoothed_intensity_trace(prev_peak_idx:current_peak_idx));
            start_idx = prev_peak_idx + local_min_idx_relative - 1;
        end

        % Find the end of the peak (trough after current peak)
        if p == length(peak_locations)
            % For the last peak, search from the peak to the end of the trace
            [~, end_idx_relative] = min(smoothed_intensity_trace(current_peak_idx:end));
            end_idx = current_peak_idx + end_idx_relative - 1;
        else
            % For other peaks, search between the current peak and the next peak
            next_peak_idx = peak_locations(p+1);
            [~, local_min_idx_relative] = min(smoothed_intensity_trace(current_peak_idx:next_peak_idx));
            end_idx = current_peak_idx + local_min_idx_relative - 1;
        end

        % Ensure start_idx < end_idx
        if start_idx >= end_idx
            % This can happen if peaks are very close or noise. Try a fallback.
            start_idx = max(1, current_peak_idx - round(min_peak_distance/2));
            end_idx = min(stackDepth, current_peak_idx + round(min_peak_distance/2));
        end

        % Define the baseline for this peak region as the minimum intensity in the start-end range
        baseline_values(p) = min(smoothed_intensity_trace(start_idx:end_idx));

        % 4. Integration for Area Under the Peak
        % Integrate the area between the smoothed intensity trace and the baseline
        % within the determined peak region.
        % Ensure the indices are valid for integration
        integration_indices = start_idx:end_idx;
        if isempty(integration_indices) || length(integration_indices) < 2
            auc_values(p) = 0; % Or NaN, depending on how you want to handle invalid peaks
        else
            % Subtract the baseline from the trace before integration
            trace_above_baseline = smoothed_intensity_trace(integration_indices) - baseline_values(p);
            % Ensure no negative values after baseline subtraction (due to noise/baseline estimation errors)
            trace_above_baseline(trace_above_baseline < 0) = 0;
            auc_values(p) = trapz(time_vector(integration_indices), trace_above_baseline);
        end
    end

    % Store results for the current organoid
    organoid_results.FileName = current_file_name;
    organoid_results.NumPeaks = length(peak_locations);
    organoid_results.PeakTimes = time_vector(peak_locations);
    organoid_results.PeakAmplitudes = peak_values;
    organoid_results.AUC_values = auc_values;
    organoid_results.AverageAUC = mean(auc_values); % Calculate average AUC for the current file
    average_aucs_for_boxplot(i) = organoid_results.AverageAUC; % Store for boxplot

    all_organoid_results{i} = organoid_results;


%% --- Visualization for the Current File ---
    % This part remains as a single figure per file
    figure;
    plot(time_vector, intensity_trace, 'b', 'DisplayName', 'Raw Intensity');
    hold on;
    plot(time_vector, smoothed_intensity_trace, 'r', 'LineWidth', 1.5, 'DisplayName', 'Smoothed Intensity');
    plot(time_vector(peak_locations), peak_values, 'ro', 'MarkerFaceColor', 'r', 'DisplayName', 'Detected Peaks');

    % Plot baseline for each peak region
    for p = 1:length(peak_locations)
         current_peak_idx = peak_locations(p);
         % Re-determine start_idx and end_idx for plotting
         % It's good practice to ensure these indices are defined correctly for *this* loop.
         % Using new names to distinguish from the previous loop's indices for clarity.
         if p == 1
             [~, plot_start_idx] = min(smoothed_intensity_trace(1:current_peak_idx));
         else
             prev_peak_idx = peak_locations(p-1);
             [~, local_min_idx_relative] = min(smoothed_intensity_trace(prev_peak_idx:current_peak_idx));
             plot_start_idx = prev_peak_idx + local_min_idx_relative - 1;
         end
         if p == length(peak_locations)
             [~, end_idx_relative] = min(smoothed_intensity_trace(current_peak_idx:end));
             plot_end_idx = current_peak_idx + end_idx_relative - 1;
         else
             next_peak_idx = peak_locations(p+1);
             [~, local_min_idx_relative] = min(smoothed_intensity_trace(current_peak_idx:next_peak_idx));
             plot_end_idx = current_peak_idx + local_min_idx_relative - 1;
         end

         % Ensure plot_start_idx < plot_end_idx, mirroring the logic for AUC calculation
         if plot_start_idx >= plot_end_idx
             % Fallback for plotting, similar to AUC calculation
             plot_start_idx = max(1, current_peak_idx - round(min_peak_distance/2));
             plot_end_idx = min(stackDepth, current_peak_idx + round(min_peak_distance/2));
         end

         integration_indices_for_plot = plot_start_idx:plot_end_idx;

         % Add a check before plotting to ensure valid indices
         if isempty(integration_indices_for_plot) || length(integration_indices_for_plot) < 2
             warning('Plotting: Invalid integration range for peak %d in %s. Skipping area fill for this peak.', p, current_file_name);
             continue; % Skip to next peak if range is invalid for plotting
         end

         % Plot the baseline segment
         plot(time_vector(integration_indices_for_plot), repmat(baseline_values(p), 1, length(integration_indices_for_plot)), 'g--', 'LineWidth', 1, 'DisplayName', 'Baseline');

         % Fill the area under the curve
         % Create x and y coordinates for the polygon to fill
         x_fill = [time_vector(integration_indices_for_plot), fliplr(time_vector(integration_indices_for_plot))];
         y_fill = [smoothed_intensity_trace(integration_indices_for_plot)', fliplr(repmat(baseline_values(p), 1, length(integration_indices_for_plot)))];
         fill(x_fill, y_fill, [0.8 0.9 1], 'FaceAlpha', 0.8, 'EdgeColor', 'none', 'DisplayName', sprintf('AUC %.2f', auc_values(p))); % Light blue fill
    end

    xlabel('Time (s)');
    ylabel('Average Intensity');
    title(sprintf('Intensity Trace and Peak Analysis for %s', current_file_name), 'Interpreter', 'none');
    % legend('show');
    grid on;
    hold off;
    % Save the figure
    saveas(gcf, fullfile(output_folder, sprintf('%s_PeakAnalysis.fig', current_file_name)));
    saveas(gcf, fullfile(output_folder, sprintf('%s_PeakAnalysis.png', current_file_name)));
    close(gcf); % Close figure to prevent too many open windows during batch processing

% Go back to the input directory for the next iteration
cd(input_dir);

if BatchProcess == 1
    waitbar(i/num_batch_files, WaitFig, sprintf('Processing file %d of %d', i, num_batch_files));
end
end

if BatchProcess == 1
    close(WaitFig); % Close the waitbar
    set(groot, 'DefaultFigureVisible', 'on'); % turns figure visibility back on
end

toc; % End timer

% Generate summary box plot if batch processing was performed
if BatchProcess == 1 && ~isempty(average_aucs_for_boxplot)
    % Filter out NaN values, which occur if a file had no peaks
    valid_aucs = average_aucs_for_boxplot(~isnan(average_aucs_for_boxplot));

    if ~isempty(valid_aucs)
        figure;
        boxplot(valid_aucs);
        title('Distribution of Average Peak Area (AUC) per Organoid', 'FontSize', 12);
        ylabel('Average Area Under Curve (Intensity*s)', 'FontSize', 10);
        xticklabels({'All Files'}); % A single box for all average AUCs
        grid on;

        % Optionally, add individual data points on top of the box plot
        hold on;
        scatter(ones(size(valid_aucs)), valid_aucs, 'filled', 'k');
        hold off;

        % Save the summary box plot
        saveas(gcf, fullfile(input_dir, 'Summary_AverageAUC_BoxPlot.fig'));
        saveas(gcf, fullfile(input_dir, 'Summary_AverageAUC_BoxPlot.png'));
        fprintf('\nSummary box plot saved to: %s\n', fullfile(input_dir, 'Summary_AverageAUC_BoxPlot.png'));
        close(gcf);
    else
        warning('No valid average AUCs to plot for the boxplot.');
    end
end

% Summarize and Save All Results (if batch processing)
if BatchProcess == 1 && ~isempty(all_organoid_results)
    fprintf('\n--- Batch Processing Summary ---\n');
    % Convert cell array of structs to a table for easier viewing/saving
    results_table = struct2table(vertcat(all_organoid_results{:}));
    disp(results_table);

    % Save the results table
    output_summary_file = fullfile(input_dir, 'BatchProcessingSummary.mat');
    save(output_summary_file, 'results_table');
    fprintf('Batch processing summary saved to: %s\n', output_summary_file);

    % Optionally, save to CSV as well
    writetable(results_table, fullfile(input_dir, 'BatchProcessingSummary.csv'));
    fprintf('Batch processing summary also saved to: %s\n', fullfile(input_dir, 'BatchProcessingSummary.csv'));
end
%% Batch Analysis
% Ask the user if they want to perform comparative analysis
compare_choice = choose_binary('Do you want to compare results from multiple files in a single folder?', 'Yes', 'No');
if compare_choice == 1
    disp('Please select the folder containing all the .mat summary files for comparison.');
    % User selects a single folder
    selected_folder = uigetdir(input_dir, 'Select folder with BatchProcessingSummary.mat files');
    if isequal(selected_folder, 0)
        disp('No folder selected for comparative analysis. Skipping.');
    else
        % Get a list of all BatchProcessingSummary.mat files in the selected folder
        summary_files = dir(fullfile(selected_folder, 'BatchProcessingSummary_*.mat')); % Assuming a consistent naming convention like BatchProcessingSummary_TimePointX.mat
        
        % If your summary files are simply named 'BatchProcessingSummary.mat' and are in
        % subfolders of the selected_folder, you'd need to adjust this.
        % For example, to find all 'BatchProcessingSummary.mat' in any subfolder:
        % summary_files = dir(fullfile(selected_folder, '**', 'BatchProcessingSummary.mat'));
        if isempty(summary_files)
            warning('No BatchProcessingSummary.mat files found in the selected folder: %s. Please ensure your files are named correctly (e.g., BatchProcessingSummary_ConditionX.mat) or adjust the search pattern.', selected_folder);
            disp('Skipping comparative analysis.');
        else
            all_comparison_data = struct('FileName', {}, 'AverageAUCs', {});
            file_labels = {};
            
            set(groot, 'DefaultFigureVisible', 'on'); % Ensure figure is visible for the comparison plot
            for f_idx = 1:length(summary_files)
                current_file_path = fullfile(summary_files(f_idx).folder, summary_files(f_idx).name);
                [~, file_name_only, ~] = fileparts(summary_files(f_idx).name); % Get name without extension
                
                fprintf('Loading data from: %s\n', current_file_path);
                loaded_data = load(current_file_path, 'results_table');
                % Extract AverageAUCs from the loaded table
                current_avg_aucs = loaded_data.results_table.AverageAUC;
                % Filter out NaN values (from files that had no peaks)
                current_avg_aucs = current_avg_aucs(~isnan(current_avg_aucs));
                if ~isempty(current_avg_aucs)
                    all_comparison_data(end+1).FileName = file_name_only;
                    all_comparison_data(end).AverageAUCs = current_avg_aucs;
                    % Clean up label for plot. Replace 'BatchProcessingSummary_' and underscores
                    label_clean = strrep(file_name_only, 'BatchProcessingSummary_', '');
                    file_labels{end+1} = strrep(label_clean, '_', ' '); 
                else
                    warning('No valid average AUCs found in %s. Skipping this file for comparison.', summary_files(f_idx).name);
                end
            end
            if ~isempty(all_comparison_data)
                fprintf('\n--- Comparative Analysis Results ---\n');
                % Create a grouped box plot
                figure;
                hold on; % Keep the plot open to add scatter points
                
                group_data = [];
                group_indices = []; % To store group index for scatter plot
                current_group_idx = 1;
                
                for k = 1:length(all_comparison_data)
                    data_for_current_group = all_comparison_data(k).AverageAUCs;
                    group_data = [group_data; data_for_current_group];
                    
                    % Create group indices for boxplot and scatter
                    indices_for_this_group = repmat(current_group_idx, length(data_for_current_group), 1);
                    group_indices = [group_indices; indices_for_this_group];
                    
                    % Scatter individual data points with jitter
                    % X-coordinates will be 'current_group_idx' plus some random jitter
                    % Y-coordinates are the actual AUC values
                    jitter_amount = 0.2; % Adjust this for more or less spread
                    scatter_x = current_group_idx + (rand(size(data_for_current_group)) - 0.5) * jitter_amount;
                    
                    scatter(scatter_x, data_for_current_group, 50, 'filled', ...
                            'MarkerFaceColor', [0.5 0.5 0.5], 'MarkerEdgeColor', [0.3 0.3 0.3], ...
                            'MarkerFaceAlpha', 0.6, 'DisplayName', 'Individual Data');
                    
                    current_group_idx = current_group_idx + 1;
                end
                
                if ~isempty(group_data)
                    % Plot boxplot on top of scatter, without outliers
                    boxplot(group_data, group_indices, 'BoxStyle', 'outline', ...
                            'Colors', 'k', 'Notch', 'off', 'Symbol', ''); % 'Symbol', '' hides outliers
                    
                    title('Comparison of Average Peak Area (AUC) Across Summary Files', 'FontSize', 12);
                    ylabel('Average Area Under Curve (Intensity*s)', 'FontSize', 10);
                    xlabel('Summary File / Condition', 'FontSize', 10);
                    
                    % Set x-axis tick labels using the cleaned file_labels
                    xticks(1:length(file_labels));
                    xticklabels(file_labels);
                    
                    grid on;
                    xtickangle(45); % Angle x-axis labels for readability
                    
                    hold off; % Release the hold for the plot
                    
                    % Save the comparative box plot
                    saveas(gcf, fullfile(selected_folder, 'Comparative_AverageAUC_BoxPlot_Combined.fig'));
                    saveas(gcf, fullfile(selected_folder, 'Comparative_AverageAUC_BoxPlot_Combined.png'));
                    fprintf('Comparative box plot saved to: %s\n', fullfile(selected_folder, 'Comparative_AverageAUC_BoxPlot_Combined.png'));
                    close(gcf); % Close the figure after saving
                else
                    warning('No data available for comparative box plot after filtering.');
                end
                
                % Further analysis (e.g., statistical tests) can be added here
                % The group_data and group_indices are suitable for statistical tests like anova1
                if length(unique(group_indices)) > 1 % Check if there's more than one group to compare statistically
                    % Perform ANOVA
                    [p, tbl, stats] = anova1(group_data, group_indices, 'off'); % 'off' suppresses the default ANOVA table figure
                    fprintf('\nANOVA results for Average AUC:\n');
                    disp(tbl);
                    
                    if p < 0.05
                        fprintf('Significant difference detected (p=%.4f).\n', p);
                        % Uncomment the line below for post-hoc multiple comparison test if ANOVA is significant
                        % multcompare(stats);
                    else
                        fprintf('No significant difference detected (p=%.4f).\n', p);
                    end
                end
            else
                disp('No valid data loaded for comparative analysis from the selected folder.');
            end
        end
    end
end