%% Preamble
clearvars;
close all;

% Set initial directroy
inFold = 'E:\\My UCSB\\Streichan Lab\\Images';
dataFolder = uigetdir(inFold, "Select Data folder"); %Ask user for input folder

set(groot, 'DefaultFigureVisible', 'on');


% Get a list of all the data.mat files in the directory
dataFiles = dir(fullfile(dataFolder, '*.mat'));
% Extract the folder name without the path
[path, folderName, ~] = fileparts(dataFolder);
path = strcat(path,'\',folderName);
cd(path);
% Load the first .mat file for number of timePoints and bin size
data = load(fullfile(dataFolder, dataFiles(1).name));
% Initialize variables
averaged_intensity_values = cell(1, length(dataFiles)); % Cell array to store average intensity values for each file
all_normalized_intensity_values = cell(1, length(dataFiles)); % Initialize 
% container for normalized intensity values

dt = mean(diff(data.time)); % check time sampling range

% !!! IMPORTANT !!!
% Set the minimum peak prominence, distance threshold and SNR to 
% filter out
% unwanted peaks
% !! ADJUST ACCORDING TO YOUR DATA !!
min_peak_prominence_threshold = 4; % Adjust min peak threshold  
desired_time_in_sec = 0.5;  % Adjust minimal peak distance in seconds
MinPeakDistance = round(desired_time_in_sec / dt);
SNR_threshold = 3;  % Define your SNR threshold here
        
%% 

% Loop through all data files
for i = 1:length(dataFiles)
% Load the data from the file
data = load(fullfile(dataFolder, dataFiles(i).name));

% Check if the variables exist in the loaded data
if ~isfield(data, 'pixelsPerMicrometer') || ~isfield(data, 'time') ...
        || ~isfield(data, 'intensity_dataCell') || ~isfield(data, 'regionStatsCell')...
        || ~isfield(data, 'maxChangeValue') ||  ~isfield(data, 'clusterResults')
    error('One or more expected variables not found in file %s', dataFiles(i).name);
end


% Extract Region Stats data from the loaded data
RegionStats = data.regionStatsCell;
% Extract Area from RegionStats
clusterResults = data.clusterResults;  
flashArea = cellfun(@(x) [x.Area], RegionStats(~cellfun('isempty', RegionStats)), 'UniformOutput', false);



% Extract intensity data from the loaded data
intensity_values = cell2mat(data.intensity_dataCell);

% intensity_values = [intensity_values.HeatmapIntensityData];
intensity_values = [intensity_values.TiffIntensityData];

% Check for NaN values in intensity data and exclude them
valid_intensity_values = intensity_values(~any(isnan(intensity_values), 2), :);

% Initialize arrays to store peak locations, baseline intensity, and normalized intensity for each row
num_rows = size(valid_intensity_values, 1);
% Preallocate memory for arrays
peak_locs_cell = cell(num_rows, 1);
peak_time_cell = cell(num_rows, 1);
peak_widths_cell = cell(num_rows, 1);
peak_widths_75_cell = cell(num_rows, 1);
peak_widths_25_cell = cell(num_rows, 1);
baseline_intensity = zeros(num_rows, 1);
normalized_intensity_values = cell(num_rows, 1);
% Initialize variables to store peak-to-peak time, frequency, peak amplitude, time to peak, and decay time constant
peak_to_peak_time = zeros(num_rows, 1);
time_to_max = cell(num_rows, 1); % Initialize array to store time to max for each peak
frequency = zeros(num_rows, 1);
peak_amplitude = zeros(num_rows, 1);
time_to_peak = zeros(num_rows, 1);
corrected_intensity_values = cell(num_rows, 1);

% Initialize arrays for ISI calculations
ISI_values = cell(num_rows, 1);
mean_ISI = nan(num_rows, 1);
median_ISI = nan(num_rows, 1);
std_ISI = nan(num_rows, 1); 
cv_ISI = nan(num_rows, 1);
ISI_hist_counts = cell(num_rows, 1);
ISI_hist_edges = cell(num_rows, 1);
ISI_hist_centers = cell(num_rows, 1);
frequency_ISI = nan(num_rows, 1); 
% Define the exponential decay function
exp_decay = @(p, t) p(1) * exp(-p(2) * t) + p(3); % p = [A, k, C]

% Initialize flags
flag_baseline = 0; % Keeping track of baseline correction
    

% Loop through each row in valid intensity values
for j = 1:num_rows   
    
    % Calculate baseline intensity for the current row
    [~, minima_locs] = findpeaks(-valid_intensity_values(j,:), 'MinPeakDistance', MinPeakDistance); % Adjust MinPeakDistance as needed
       % Extract minima values for baseline calculation
    if ~isempty(minima_locs)
        minima_vals = valid_intensity_values(j, minima_locs);
    else
        % Fallback: Use the whole row if no minima detected
        minima_vals = valid_intensity_values(j, :);
        warning('No minima detected for row %d. Using full data for baseline fit.', j);
    end
    
    % Baseline intensity based on the minima values between the peaks
    baseline_intensity(j) = mean(minima_vals);
    % Normalize intensity data based on baseline intensity for the current row
    if baseline_intensity(j) == 0
        warning('Baseline intensity is zero at row %d, skipping normalization.', j);
        normalized_intensity_values{j} = valid_intensity_values(j,:);
    else
        normalized_intensity_values{j} = valid_intensity_values(j,:) ./ baseline_intensity(j);
    end

    % --- Initial Exponential Decay Fit ---
    p0 = [mean(minima_vals), 0.01, median(minima_vals)];
    p_fit = lsqcurvefit(exp_decay, p0, data.time(minima_locs), minima_vals);
    baseline_fit = exp_decay(p_fit, data.time);
    
    % --- Drift check: assess whether correction is necessary ---
    baseline_drift = range(baseline_fit);  % Clearer intent
    baseline_offset = abs(mean(baseline_fit));  % Offset from zero

    % Thresholds (adjust as needed)
    mean_threshold = 0.1;  % Acceptable deviation from zero
    drift_threshold = 0.1;  % Acceptable drift range
    
    if baseline_offset < mean_threshold && baseline_drift < drift_threshold
        % Skip correction
        disp(['Row ', num2str(j), ': Baseline stable. Skipping correction.']);
        corrected_intensity_values{j} = valid_intensity_values(j, :);
        flag_baseline = 1; % Keeping track of baseline correction
    else
    
        % --- Compute Residuals ---
        baseline_fit_at_minima = interp1(data.time, baseline_fit, data.time(minima_locs), 'linear', 'extrap'); 
        residuals = minima_vals - baseline_fit_at_minima;
    
        % --- Residual-Based Refinement ---
        threshold = 1.5 * std(residuals);  % Define an outlier threshold (2x standard deviation)
        valid_indices = abs(residuals) < threshold;  % Filter out large residuals
    
        % If residuals exceed the threshold, refine polynomial fit iteratively
        if any(~valid_indices) || threshold > 2 % If any residuals are too large, adjust the polynomial
            refined_minima_vals = minima_vals;
            refined_minima_locs = data.time(minima_locs);
    
            poly_order = 3;  % Initial polynomial order
            max_iterations = 5;  % Prevent infinite loops
            iteration = 1;
    
            while iteration <= max_iterations
                % Fit a polynomial to the refined minima
                p_poly = polyfit(refined_minima_locs, refined_minima_vals, poly_order);
                baseline_fit = polyval(p_poly, data.time);
                
                % Apply a moving average filter to smooth the baseline
                window_size = 5;
                baseline_fit = smoothdata(baseline_fit, 'movmean', window_size);
                
                % Recompute residuals
                baseline_fit_at_minima = interp1(data.time, baseline_fit, data.time(minima_locs), 'linear', 'extrap');
                residuals = minima_vals - baseline_fit_at_minima;
    
                % Update threshold dynamically based on residual distribution
                threshold = 1.5 * std(residuals);
                valid_indices = abs(residuals) < threshold;
    
                % If residuals are still too large, refine again
                if all(valid_indices)
                    break;  % Exit loop if residuals are small
                else
                    refined_minima_vals = minima_vals(valid_indices);
                    refined_minima_locs = data.time(minima_locs(valid_indices));
    
                    % Optionally, increase polynomial order for better fitting
                    if iteration > 2
                        poly_order = min(poly_order + 1, 5);  % Avoid overfitting
                    end
                end
    
                iteration = iteration + 1;
            end
        end       
        % Subtract the refined baseline from the intensity data
        corrected_intensity_values{j} = valid_intensity_values(j, :) - baseline_fit;
    end

    mean_correctedInt(j) = mean(corrected_intensity_values{j});    
    std_min_vals = std(corrected_intensity_values{j});
    
    % --- Initial dynamic threshold ---
    dynamic_threshold = mean_correctedInt(j) + (2 * std_min_vals);
    
    % --- Adaptive adjustment for low-intensity signals ---
    minPeakValue = 0.05; % Define whats considered a minimal peak
    if mean(corrected_intensity_values{j}) < minPeakValue
        dynamic_threshold = min(dynamic_threshold, max(min_peak_prominence_threshold / 2, 0.01));
    end
    
    % --- Enforce bounds ---
    if dynamic_threshold < min_peak_prominence_threshold
        dynamic_threshold = min_peak_prominence_threshold;
    elseif dynamic_threshold > 2 * min_peak_prominence_threshold
        dynamic_threshold = 2 * min_peak_prominence_threshold;
    end


    % Find significant peaks in the corrected intensity data
    [pks, peak_locs, w, prom] = findpeaks(corrected_intensity_values{j}, ...
    'MinPeakProminence', dynamic_threshold, ...
    'MinPeakDistance', MinPeakDistance);
    
    % Warning if no peak could be detected
    if isempty(peak_locs)
    warning('No peaks detected for CO %d row %d.', i, j);
    end
 
    % Filter out peaks based on the dynamic threshold
    significant_peaks_mask = prom >= dynamic_threshold;
    % Calculate SNR
    if ~isempty(peak_locs) && ~isempty(minima_locs)
        % Signal: mean of peak values
        signal = mean(corrected_intensity_values{j}(peak_locs));
        
        % Noise Definition:
        % noise = std(corrected_intensity_values{j}(minima_locs));
        noise = mean(corrected_intensity_values{j});
        if noise < 0
            noise = 0;
        end
        
        % Calculate SNR
        if noise > 0
            SNR(j) = signal / noise;
        else
            SNR(j) = Inf;  % Handle division by zero
            warning('Noise value is zero for row %d, setting SNR to Infinity.', j);
        end
        
        % Check if SNR exceeds threshold
       
        if SNR(j) < SNR_threshold
            disp(['Row ', num2str(j), ' has low SNR: ', num2str(SNR(j)), '. Setting all peaks to non-significant.']);
            % Instead of excluding the entire row, mark all peaks as non-significant
            significant_peaks_mask = false(size(significant_peaks_mask));  % Set all peaks to non-significant
        end
    else
        % Handle the case where no peaks or minima are found
        SNR(j) = NaN;
        warning('Could not calculate SNR for  CO %d row %d due to missing peaks or minima.', i, j);
    end

    % significant_peaks_mask = prom >= min_peak_prominence_threshold;;
    pks = pks(significant_peaks_mask);
    peak_time = data.time(peak_locs);
    w = w(significant_peaks_mask);
    peak_amplitude = prom(significant_peaks_mask);
    peak_locs_indices = peak_locs(significant_peaks_mask); % Get the indices of the peaks
    % === SAFETY CHECK: If no valid peaks remain, skip the rest of the processing ===
    if isempty(peak_locs_indices)
        disp(['Row ', num2str(j), ' has no significant peaks after filtering. Skipping peak analysis.']);
    
        % Assign NaNs to all peak-dependent outputs for this row
        time_to_max{j} = NaN;
        peak_widths_75_cell{j} = NaN;
        peak_widths_25_cell{j} = NaN;
        peak_widths_cell{j} = NaN;
        peak_time_cell{j} = NaN;
        peak_locs_cell{j} = NaN;
        peak_to_peak_time(j) = NaN;
        ISI_values{j} = NaN;
        frequency_ISI(j) = NaN;
        mean_ISI(j) = NaN;
        median_ISI(j) = NaN;
        std_ISI(j) = NaN;
        cv_ISI(j) = NaN;
        frequency(j) = NaN;
    
        % Also assign NaN to amplitude storage if you're capturing it
        peak_amplitude = NaN;
  
        continue;  % Skip further processing for this row
    end

    
    % Initialize time_to_max for this row
    time_to_max{j} = zeros(size(peak_time));
    
    % Process each significant peak
    for p = 1:length(peak_time)
        
        peak_idx = peak_locs_indices(p);
        
        % Search backward from the peak to find the beginning of the peak
        % Define start of peak as where the signal rises above baseline + threshold/3
        % This fraction can be adjusted based on your specific signal characteristics
        peak_start_threshold = mean_correctedInt(j) + (dynamic_threshold/3);
        
        % Find the point where the signal crosses this threshold (searching backward from peak)
        idx = peak_idx;
        while idx > 1 && corrected_intensity_values{j}(idx) > peak_start_threshold
            idx = idx - 1;
        end
        
        % The beginning of the peak is the first point after crossing the threshold
        peak_begin_idx = idx + 1;
        
        % Calculate the time from beginning to max of the peak
        if peak_begin_idx <= peak_idx % Ensure valid indices
            peak_begin_time = data.time(peak_begin_idx);
            time_to_max{j}(p) = peak_time(p) - peak_begin_time;
        else
            % Handle edge case where beginning couldn't be found properly
            time_to_max{j}(p) = NaN;
        end
    end


    % Store peak locations and time
    peak_time_cell{j} = peak_time;
    peak_locs_cell{j} = peak_locs(significant_peaks_mask);

    peak_widths_75_cell{j} = zeros(size(peak_time)); 
    peak_widths_25_cell{j} = zeros(size(peak_time));
        
    % Calculate widths at different peak heights (e.g., 75% and 25% of peak height) 
    for p = 1:length(peak_time)
        peak_idx = peak_locs_indices(p);
        peak_height = peak_amplitude(p);
        
        % Define height levels
        height_75 = 0.75 * peak_height;
        height_25 = 0.25 * peak_height;
        
        % Find indices where signal intensity crosses 75% and 25% height levels
        left_idx_75 = find(corrected_intensity_values{j}(1:peak_idx) <= height_75, 1, 'last');
        right_idx_75 = find(corrected_intensity_values{j}(peak_idx:end) <= height_75, 1, 'first') + peak_idx - 1;
    
        left_idx_25 = find(corrected_intensity_values{j}(1:peak_idx) <= height_25, 1, 'last');
        right_idx_25 = find(corrected_intensity_values{j}(peak_idx:end) <= height_25, 1, 'first') + peak_idx - 1;
        
        % Compute peak width at each height level
        if isempty(left_idx_75) || isempty(right_idx_75) || left_idx_75 >= right_idx_75
            peak_widths_75_cell{j}(p) = NaN;
        else
            peak_widths_75_cell{j}(p) = data.time(right_idx_75) - data.time(left_idx_75);
        end
        
        if isempty(left_idx_25) || isempty(right_idx_25) || left_idx_25 >= right_idx_25
            peak_widths_25_cell{j}(p) = NaN;
        else
            peak_widths_25_cell{j}(p) = data.time(right_idx_25) - data.time(left_idx_25);
        end
    end
    
    % Store peak widths at 50% heights
    if ~isempty(w)
    peak_widths_cell{j} = w;
    else
    peak_widths_cell{j} = NaN;    
    end

    % Store peak locations and time
     if ~isempty(peak_time)
     peak_time_cell{j} = peak_time;
     else
     peak_time_cell{j} = NaN;
     end
     if ~isempty(significant_peaks_mask)
     peak_locs_cell{j} = peak_locs(significant_peaks_mask);
     else
     peak_locs_cell{j} = NaN;
     end
    
    % Calculate peak-to-peak time if there are at least two peaks
    if numel(peak_locs) >= 2 && ~isempty(peak_time)
        peak_to_peak_time(j) = diff(peak_time(1:2));  % Time between first two peaks
    else
        peak_to_peak_time(j) = NaN;  % Set to NaN if fewer than two peaks
    end

 
    % Frequency based on detected peaks
    frequency(j) = numel(peak_locs) / (data.time(end) - data.time(1));  
    
    % Initialize ISI-related variables
    ISI_values{j} = [];
       
    % Calculate interspike intervals if there are at least two peaks
    if length(peak_time) >= 2 && ~isempty(peak_time)
        % Calculate differences between consecutive peak times
        ISI_values{j} = diff(peak_time);
    
        % Compute ISI statistics
        mean_ISI(j) = mean(ISI_values{j});
        median_ISI(j) = median(ISI_values{j});
        std_ISI(j) = std(ISI_values{j});
        cv_ISI(j) = std_ISI(j) / mean_ISI(j); % Coefficient of variation
    
        % Compute frequency based on ISI values
        if ~isnan(mean_ISI(j)) && mean_ISI(j) > 0
            frequency_ISI(j) = 1 / mean_ISI(j);
        else
            frequency_ISI(j) = NaN; % Ensure consistent NaN assignment for invalid cases
        end
    else
        % Assign NaN to statistics if fewer than two peaks
        mean_ISI(j) = NaN;
        median_ISI(j) = NaN;
        std_ISI(j) = NaN;
        cv_ISI(j) = NaN;
    end


end

% Average intensity data across all rows (1st dimension)
average_intensity_value = mean(cell2mat(corrected_intensity_values), 1);
% Store normalized intensity values and averaged intensity values for all data files
all_normalized_intensity_values{i} = corrected_intensity_values;
averaged_intensity_values{i} = average_intensity_value;
% Store peak locations, peak-to-peak time, frequency, peak amplitude, time to peak, and decay time constant for each region
all_peak_locs{i} = peak_locs_cell;
all_peak_to_peak_time{i} = peak_to_peak_time;
all_frequency{i} = frequency;
all_peak_amplitude{i} = peak_amplitude;
all_time_to_peak{i} = peak_time_cell;
% Store peak locations and widths for each region
all_peak_widths{i} = peak_widths_cell;
all_peak_widths_75{i} = peak_widths_75_cell;
all_peak_widths_25{i} = peak_widths_25_cell;
% Store ISI calculations for each region
all_ISI_values{i} = ISI_values;
all_mean_ISI{i} = mean_ISI;
all_median_ISI{i} = median_ISI;
all_std_ISI{i} = std_ISI;
all_cv_ISI{i} = cv_ISI;
all_ISI_hist_counts{i} = ISI_hist_counts;
all_ISI_hist_edges{i} = ISI_hist_edges;
all_ISI_hist_centers{i} = ISI_hist_centers;
all_frequency_ISI{i} = frequency_ISI;
% Store the area of each flash area per data file
all_flashArea{i} = flashArea;
% Store info of identified clusters per data file
all_clusterResults{i} = clusterResults;
% Store time to max for each region across all data files
all_time_to_max{i} = time_to_max;
end

mean_time_to_max = cell(length(dataFiles), 1);
mean_peak_widths = cell(length(dataFiles), 1);
mean_pw_values_75 = cell(length(dataFiles), 1); % Mean peak width at 75% height
mean_pw_values_25 = cell(length(dataFiles), 1); % Mean peak width at 25% height
mean_ISI_values = cell(length(dataFiles), 1); % Mean interspike interval
median_ISI_values = cell(length(dataFiles), 1); % Median interspike interval
cv_ISI_values = cell(length(dataFiles), 1); % Coefficient of variation of ISI

for i = 1:length(dataFiles)
    % Get the metrics for the current file
    file_time_to_max = all_time_to_max{i};
    file_peak_widths = all_peak_widths{i};
    file_pw_75 = all_peak_widths_75{i};
    file_pw_25 = all_peak_widths_25{i};
    file_ISI = all_ISI_values{i}; % Get ISI values for the current file
    
    % Initialize arrays for means per region
    entry_TTM = zeros(length(file_time_to_max), 1);
    entry_pw = zeros(length(file_time_to_max), 1);
    entry_pw_75 = zeros(length(file_time_to_max), 1);
    entry_pw_25 = zeros(length(file_time_to_max), 1);
    entry_mean_ISI = zeros(length(file_ISI), 1);
    entry_median_ISI = zeros(length(file_ISI), 1);  
    entry_cv_ISI = zeros(length(file_ISI), 1);
    
    % Calculate means (with NaN handling)
    for j = 1:length(file_time_to_max)
        % Time to max
        if ~isempty(file_time_to_max{j}) && any(~isnan(file_time_to_max{j}))
            entry_TTM(j) = mean(file_time_to_max{j}, 'omitnan');
        else
            entry_TTM(j) = NaN;
        end
        
        % Peak width (at half-height)
        if ~isempty(file_peak_widths{j}) && any(~isnan(file_peak_widths{j}))
            entry_pw(j) = mean(file_peak_widths{j}, 'omitnan');
        else
            entry_pw(j) = NaN;
        end
        
        % Peak width at 75% height
        if ~isempty(file_pw_75{j}) && any(~isnan(file_pw_75{j}))
            entry_pw_75(j) = mean(file_pw_75{j}, 'omitnan');
        else
            entry_pw_75(j) = NaN;
        end
        
        % Peak width at 25% height
        if ~isempty(file_pw_25{j}) && any(~isnan(file_pw_25{j}))
            entry_pw_25(j) = mean(file_pw_25{j}, 'omitnan');
        else
            entry_pw_25(j) = NaN;
        end
        
        % ISI calculations
        if ~isempty(file_ISI{j}) && any(~isnan(file_ISI{j}))
            entry_mean_ISI(j) = mean(file_ISI{j}, 'omitnan');
            entry_median_ISI(j) = median(file_ISI{j}, 'omitnan');
            
            % Calculate coefficient of variation (std/mean)
            if entry_mean_ISI(j) > 0
                entry_cv_ISI(j) = std(file_ISI{j}, 'omitnan') / entry_mean_ISI(j);
            else
                entry_cv_ISI(j) = NaN;
            end
        else
            entry_mean_ISI(j) = NaN;
            entry_median_ISI(j) = NaN;
            entry_cv_ISI(j) = NaN;
        end
    end
    
    % Store results
    mean_time_to_max{i} = entry_TTM';
    mean_peak_widths{i} = entry_pw';
    mean_pw_values_75{i} = entry_pw_75';
    mean_pw_values_25{i} = entry_pw_25';
    mean_ISI_values{i} = entry_mean_ISI';
    median_ISI_values{i} = entry_median_ISI';
    cv_ISI_values{i} = entry_cv_ISI';
end

% Concatenate normalized intensity values from all files
all_normalized_intensity_values_concatenated = concatenate_cell_arrays(all_normalized_intensity_values);

% Concatenate averaged normalized intensity values from all files
max_inner_length = max(cellfun(@(x) size(x, 2), averaged_intensity_values));
all_avg_normalized_intensity_values_concatenated = NaN(length(dataFiles), max_inner_length);

for k=1:length(dataFiles)
    array_length = size(averaged_intensity_values{k}, 2);
    currentValue = averaged_intensity_values{k};
    if array_length < max_inner_length
        all_avg_normalized_intensity_values_concatenated(k,1:array_length) = currentValue;
    else
        all_avg_normalized_intensity_values_concatenated(k,:) = currentValue;
    end
end

%% Plot mean Calcium Signal area 

numTimePoints= length(dataFiles); 

 for t = 1:numTimePoints
     currentAreas = all_clusterResults{t}.clusterAreasMicron;
     meanArea(t) = mean(currentAreas);
     stdArea(t) = std(currentAreas);  
     all_uniqueArea(t) = all_clusterResults{t}.totalUniqueAreaMicron;
 end



% Plot Mean Area + STD
timePoints = 1:numTimePoints; % Assuming time points are sequential indices
cmap = cool(numTimePoints); % Ensure the colormap length matches the number of points

figure;
hold on; % Allow multiple points to be plotted on the same figure
for t = 1:numTimePoints
    % Use the t-th row of the colormap for each point's color
    scatter(timePoints(t), all_uniqueArea(t), 100, 'filled', 'MarkerFaceColor', cmap(t, :));
end
hold off;

xlabel('Time Point/Organoids');
ylabel('Area [micrometer^2]');


% title('Mean Area with Standard Deviation Over Time');

% % Initialize variables to store results
% numTimePoints= length(dataFiles); 
% meanArea = zeros(1, numTimePoints); % Store the mean area per time point
% stdArea = zeros(1, numTimePoints);  % Store the standard deviation per time point
% sumCurrentAreas = zeros(1, numTimePoints);
% 
% % Loop through each time point to calculate mean and STD
% for t = 1:numTimePoints
%     currentAreas = []; % Initialize array to collect areas for the current time point
% 
%     % Extract all entries in the cell array at time point 't'
%     for k = 1:length(all_flashArea{t}) % Loop through each column
%         if ~isempty(all_flashArea{t}{k}) % Ensure the cell is not empty
%             currentAreas = [currentAreas; sum(all_flashArea{t}{k}(:))]; % Sum all areas (column-wise)
%         end
%     end
% 
%     % Calculate Mean and STD for the current time point
%     if ~isempty(currentAreas) % Ensure there are values to calculate
%         meanArea(t) = mean(currentAreas);
%         stdArea(t) = std(currentAreas);
%         sumCurrentAreas(t) = sum(currentAreas);
%     else
%         meanArea(t) = NaN; % Handle empty cells with NaN
%         stdArea(t) = NaN;
%     end
% end
% 
% % Plot Mean Area + STD
% timePoints = 1:numTimePoints; % Assuming time points are sequential indices
% figure;
% errorbar(timePoints, meanArea, stdArea, 'o-', 'LineWidth', 1.5); % Error bars for Mean ± STD
% xlabel('Time Point');
% ylabel('Mean Area ± STD');
% title('Mean Area with Standard Deviation Over Time');
% grid on;




%% % Visualize the fit and residuals
if flag_baseline == 0
figure;
subplot(3, 1, 1);
plot(data.time, valid_intensity_values(j,:), 'b', 'DisplayName', 'Raw Data');
hold on;
plot(data.time, baseline_fit, 'r', 'DisplayName', 'Fitted Baseline');
plot(data.time(minima_locs), baseline_fit_at_minima, 'g*', 'DisplayName', 'Fitted Baseline @ Minima');
plot(data.time(minima_locs), minima_vals, 'k*', 'DisplayName', 'Minima');
legend();
xlabel('Time');
ylabel('Intensity');
title('Baseline Fit and Minima');
hold off;

subplot(3, 1, 2);
plot(data.time(minima_locs), residuals, 'k', 'DisplayName', 'Residuals');
hold on;
yline(2 * std(residuals), '--r', 'Threshold');
hold off;
legend();
xlabel('Time');
ylabel('Residual');
title('Residuals at Minima');

subplot(3, 1, 3);
hold on;
plot(data.time, corrected_intensity_values{j}, 'r', 'DisplayName', 'Corrected Data');
hold off;
legend();
xlabel('Time');
ylabel('Intensity');
title('Corrected Intensity Data');
end
%% 


% Create a color map
cmap = cool(length(all_frequency_ISI));
% Calculate frequency based on the inter-spike-interval ISI
mean_freq_values = cellfun(@(x) mean(x(x~=0)), all_frequency_ISI);

figure;
% Adjust the subplot grid layout to accommodate the new ISI plot
% Changing from 4x2 to 5x2 to add one more row
sgtitle('Peak Analysis per Region across Cardiac Organoids (COs)');

% Subplot 1: Frequency
subplot(5,2,1)
scatter(1:length(all_frequency), mean_freq_values, 'r', 'filled');
hold on;
for i = 1:length(all_frequency)
    scatter(i * ones(size(all_frequency{i})), all_frequency{i}, 'MarkerEdgeColor', cmap(i, :));
    mean_frequency = mean(all_frequency{i});
    plot([i-0.1, i+0.1], [mean_frequency, mean_frequency], 'r-', 'LineWidth', 1.5);
end
mean_frequency_all = mean(mean_freq_values, 'omitnan');
std_frequency_all = std(mean_freq_values, 'omitnan');
plot([0.5, length(all_frequency)+0.5], [mean_frequency_all, mean_frequency_all], 'r--', 'LineWidth', 1);
hold off;
xticks(1:length(all_frequency));
xticklabels(arrayfun(@(x) sprintf('CO %d', x), 1:length(all_frequency), 'UniformOutput', false));
ylabel('Frequency [Hz]');
xlim([0.5, length(all_frequency)+0.5]);

% Subplot 2: Peak-to-Peak Time
mean_ptp_values = cellfun(@(x) mean(x(x~=0)), all_peak_to_peak_time);
subplot(5,2,2)
scatter(1:length(all_peak_to_peak_time), mean_ptp_values, 'r', 'filled');
hold on;
for i = 1:length(all_peak_to_peak_time)
    scatter(i * ones(size(all_peak_to_peak_time{i})), all_peak_to_peak_time{i}, 'MarkerEdgeColor', cmap(i, :));
    mean_ptp = mean(all_peak_to_peak_time{i});
    plot([i-0.1, i+0.1], [mean_ptp, mean_ptp], 'r-', 'LineWidth', 1.5);
end
mean_ptp_all = mean(mean_ptp_values, 'omitnan');
std_ptp_all = std(mean_ptp_values, 'omitnan');
plot([0.5, length(all_peak_to_peak_time)+0.5], [mean_ptp_all, mean_ptp_all], 'r--', 'LineWidth', 1);
hold off;
xticks(1:length(all_peak_to_peak_time));
xticklabels(arrayfun(@(x) sprintf('CO %d', x), 1:length(all_peak_to_peak_time), 'UniformOutput', false));
ylabel('Peak-to-Peak Time [s]');
xlim([0.5, length(all_peak_to_peak_time)+0.5]);

% Subplot 3: Peak Amplitude
mean_pa_values = cellfun(@mean, all_peak_amplitude);
subplot(5,2,3)
scatter(1:length(all_peak_amplitude), mean_pa_values, 'r', 'filled');
hold on;
for i = 1:length(all_peak_amplitude)
    scatter(i * ones(size(all_peak_amplitude{i})), all_peak_amplitude{i}, 'MarkerEdgeColor', cmap(i, :));
    mean_pa = mean(all_peak_amplitude{i});
    plot([i-0.1, i+0.1], [mean_pa, mean_pa], 'r-', 'LineWidth', 1.5);
end
mean_pa_all = mean(mean_pa_values, 'omitnan');
std_pa_all = std(mean_pa_values, 'omitnan');
plot([0.5, length(all_peak_amplitude)+0.5], [mean_pa_all, mean_pa_all], 'r--', 'LineWidth', 1);
hold off;
xticks(1:length(all_peak_amplitude));
xticklabels(arrayfun(@(x) sprintf('CO %d', x), 1:length(all_peak_amplitude), 'UniformOutput', false));
ylabel('Peak Amplitude [a.u.]');
xlim([0.5, length(all_peak_amplitude)+0.5]);


% Subplot 4: Peak Time
mean_pt_values = cell(1, length(all_time_to_peak));
for i = 1:length(all_time_to_peak)
    non_empty_elements = all_time_to_peak{i}(~cellfun(@isempty, all_time_to_peak{i}));
    mean_pt_values{i} = cellfun(@mean, non_empty_elements);
end
subplot(5,2,4)
hold on;
for i = 1:length(all_time_to_peak)
    non_empty_elements = all_time_to_peak{i}(~cellfun(@isempty, all_time_to_peak{i}));
    for j = 1:length(non_empty_elements)
        scatter(i, non_empty_elements{j}, 'MarkerEdgeColor', cmap(i, :));
    end
        % Scatter the mean point if it exists
        if ~isempty(mean_pt_values{i})  % Ensure mean_pt_values{i} is not empty
            scatter(i, mean_pt_values{i}, 'r', 'filled');
        end

end
hold off;
xticks(1:length(all_time_to_peak));
xticklabels(arrayfun(@(x) sprintf('CO %d', x), 1:length(all_time_to_peak), 'UniformOutput', false));
ylabel('Time to Peak [s]');
title('Time to Peak Across Regions');
xlim([0.5, length(all_time_to_peak)+0.5]);

% Subplot 5: Mean ISI
subplot(5,2,5)
hold on;
all_mean_ISI = zeros(1, length(mean_ISI_values));
for i = 1:length(mean_ISI_values)
    all_mean_ISI(i) = mean(mean_ISI_values{i}, 'omitnan');
    scatter(i, mean_ISI_values{i}, 'MarkerEdgeColor', cmap(i, :));
end
scatter(1:length(mean_ISI_values), all_mean_ISI, 'r', 'filled');
mean_ISI_all = mean(all_mean_ISI, 'omitnan');
std_ISI_all = std(all_mean_ISI, 'omitnan');
% Plot mean line
plot([0.5, length(mean_ISI_values)+0.5], [mean_ISI_all, mean_ISI_all], 'r--', 'LineWidth', 1);
hold off;
% Add labels and title
xticks(1:length(mean_ISI_values));
xticklabels(arrayfun(@(x) sprintf('CO %d', x), 1:length(mean_ISI_values), 'UniformOutput', false));
ylabel('Mean ISI [s]');
xlim([0.5, length(mean_ISI_values)+0.5]);

% Subplot 6: CV of ISI (coefficient of variation)
subplot(5,2,6)
hold on;
all_cv_ISI = zeros(1, length(cv_ISI_values));
for i = 1:length(cv_ISI_values)
    all_cv_ISI(i) = mean(cv_ISI_values{i}, 'omitnan');
    scatter(i, cv_ISI_values{i}, 'MarkerEdgeColor', cmap(i, :));
end
scatter(1:length(cv_ISI_values), all_cv_ISI, 'r', 'filled');
mean_cv_ISI_all = mean(all_cv_ISI, 'omitnan');
std_cv_ISI_all = std(all_cv_ISI, 'omitnan');
% Plot mean line
plot([0.5, length(cv_ISI_values)+0.5], [mean_cv_ISI_all, mean_cv_ISI_all], 'r--', 'LineWidth', 1);
hold off;
% Add labels and title
xticks(1:length(cv_ISI_values));
xticklabels(arrayfun(@(x) sprintf('CO %d', x), 1:length(cv_ISI_values), 'UniformOutput', false));
ylabel('CV of ISI');
xlim([0.5, length(cv_ISI_values)+0.5]);

% Subplot 7: Peak Width @ 50%
subplot(5,2,7)
hold on;
all_mean_peak_widths = zeros(1, length(mean_peak_widths));
for i = 1:length(mean_peak_widths)
    all_mean_peak_widths(i) = mean(mean_peak_widths{i},'omitnan');
    scatter(i, mean_peak_widths{i}, 'MarkerEdgeColor', cmap(i, :));
end
scatter(1:length(mean_peak_widths), all_mean_peak_widths, 'r', 'filled');
mean_pw_all = mean(all_mean_peak_widths);
std_pw_all = std(all_mean_peak_widths);
% Plot mean line
plot([0.5, length(mean_time_to_max)+0.5], [mean_pw_all, mean_pw_all], 'r--', 'LineWidth', 1);
hold off;
% Add labels and title
xticks(1:length(all_peak_widths));
xticklabels(arrayfun(@(x) sprintf('CO %d', x), 1:length(all_peak_widths), 'UniformOutput', false));
ylabel('Peak Width @ 50% [s]');
xlim([0.5, length(all_peak_widths)+0.5]);

% Subplot 8: Peak Width @ 75%
subplot(5,2,8)
hold on;
all_mean_pw_values_75 = zeros(1, length(mean_pw_values_75));
for i = 1:length(mean_pw_values_75)
    all_mean_pw_values_75(i) = mean(mean_pw_values_75{i},'omitnan');
    scatter(i, mean_pw_values_75{i}, 'MarkerEdgeColor', cmap(i, :));
end
scatter(1:length(mean_pw_values_75), all_mean_pw_values_75, 'r', 'filled');
mean_pw_75_all = mean(all_mean_pw_values_75);
std_pw_75_all = std(all_mean_pw_values_75);
% Plot mean line
plot([0.5, length(mean_time_to_max)+0.5], [mean_pw_75_all, mean_pw_75_all], 'r--', 'LineWidth', 1);
hold off;
% Add labels and title
xticks(1:length(all_peak_widths_75));
xticklabels(arrayfun(@(x) sprintf('CO %d', x), 1:length(all_peak_widths_75), 'UniformOutput', false));
ylabel('Peak Width @ 75% [s]');
xlim([0.5, length(all_peak_widths_75)+0.5]);

% Subplot 9: Peak Width @ 25%
subplot(5,2,9)
hold on;
all_mean_pw_values_25 = zeros(1, length(mean_pw_values_25));
for i = 1:length(mean_pw_values_25)
    all_mean_pw_values_25(i) = mean(mean_pw_values_25{i},'omitnan');
    scatter(i, mean_pw_values_25{i}, 'MarkerEdgeColor', cmap(i, :));
end
scatter(1:length(mean_pw_values_25), all_mean_pw_values_25, 'r', 'filled');
mean_pw_25_all = mean(all_mean_pw_values_25);
std_pw_25_all = std(all_mean_pw_values_25);
% Plot mean line
plot([0.5, length(mean_time_to_max)+0.5], [mean_pw_25_all, mean_pw_25_all], 'r--', 'LineWidth', 1);
hold off;
% Add labels and title
xticks(1:length(all_peak_widths_25));
xticklabels(arrayfun(@(x) sprintf('CO %d', x), 1:length(all_peak_widths_25), 'UniformOutput', false));
ylabel('Peak Width @ 25% [s]');
xlim([0.5, length(all_peak_widths_25)+0.5]);

% Subplot 10: Time to Max
subplot(5,2,10)
hold on;
all_mean_time_to_max = zeros(1, length(mean_time_to_max));
for i = 1:length(mean_time_to_max)
    all_mean_time_to_max(i) = mean(mean_time_to_max{i},'omitnan');
    scatter(i, mean_time_to_max{i}, 'MarkerEdgeColor', cmap(i, :));
end
scatter(1:length(mean_time_to_max), all_mean_time_to_max, 'r', 'filled');
mean_ttM_all = mean(all_mean_time_to_max);
std_ttM_all = std(all_mean_time_to_max);
% Plot mean line
plot([0.5, length(mean_time_to_max)+0.5], [mean_ttM_all, mean_ttM_all], 'r--', 'LineWidth', 1);
% Add labels and title
xticks(1:length(all_time_to_max));
xticklabels(arrayfun(@(x) sprintf('CO %d', x), 1:length(all_time_to_max), 'UniformOutput', false));
ylabel('Time to Max [s]');
xlim([0.5, length(all_time_to_max)+0.5]);

% % Subplot 8: Summary Bar Plot with Error Bars
% subplot(4,2,8)
% all_mean = [mean_frequency_all ,mean_ptp_all ,mean_pa_all ,mean_pw_all ,mean_pw_75_all ,mean_pw_25_all];
% all_std = [std_frequency_all, std_ptp_all, std_pa_all, std_pw_all, std_pw_75_all, std_pw_25_all];
% b = bar(all_mean);
% b.FaceColor = 'flat';
% b.CData = [0.5 0.5 0.5; 0.6 0.6 0.6; 0.7 0.7 0.7; 0.8 0.8 0.8; 0.9 0.9 0.9; 1 1 1];
% hold on;
% e = errorbar(1:length(all_mean), all_mean, all_std, '.');
% e.Color = 'k';
% hold off;
% x_names = {'Mean Frequency', 'Mean Peak-Peak Time', 'Mean Peak Amp.', 'Mean Peak Width', 'Mean PW 75', 'Mean PW 25'};
% set(gca, 'XTick', 1:length(all_mean), 'XTickLabel', x_names);
% ylabel('Mean Value');
% title('Summary of Mean Metrics Across Cardiac Organoids');
% 

% Adjust figure size and add overall title
set(gcf, 'Position', [100 100 1000 800]);

%% 
% Get time data (assuming it's the same for all organoids)
time = data.time; 

% Plot individual intensity data per CO with peaks labeled in subplots
figure;
sgtitle('Normalized intensity data across Cardiac Organoids (COs)');
for i = 1:length(dataFiles)
    subplot(length(dataFiles), 1, i);
    
    % Get intensity data for the current CO
    intensity_data = cell2mat(all_normalized_intensity_values{i});
    num_rows = size(intensity_data, 1);
    
    % Use 'cool' colormap to assign colors based on the row index
    color_map = cool(num_rows);
        
    % Plot each row of intensity data with a different color
    for row = 1:num_rows
        color = color_map(row, :);
        
        % Trim intensity data to match the length of the time data
        if length(intensity_data) >= length(time)
        intensity_data_trimmed = intensity_data(row, 1:length(time));
        plot(time, intensity_data_trimmed, 'Color', color, 'LineWidth', 1.5);
        hold on;
        else 
        intensity_data_trimmed = intensity_data(row,:);
        time_trimmed = time(1,1:length(intensity_data_trimmed));
        plot(time_trimmed, intensity_data_trimmed, 'Color', color, 'LineWidth', 1.5);
        hold on;
        end
       
        
        % Get current peak 
        peak_locs = all_peak_locs{i}{row};

        % Ensure that peak_locs does not exceed the length of time
        peak_locs = peak_locs(peak_locs <= length(time));
        % Label peaks
        plot(time(peak_locs), intensity_data_trimmed(peak_locs), 'v', 'MarkerSize', 3, 'LineWidth', 2,'Color',color);
        text(time(peak_locs), intensity_data_trimmed(peak_locs), num2str((1:length(peak_locs))'), 'VerticalAlignment', 'bottom', 'HorizontalAlignment', 'right');
    end
     % Add labels and title
     if i == length(dataFiles)
    xlabel('Time [s]');
     end
    ylabel('[a.u.]');
    title([' CO ' num2str(i)]);
    grid on;
    % Limit the extent of the x-axis to the last entry
    xlim([time(1) time(end)]);
    
    hold off;
  
end


%% % Plot average intensity values for each data file
figure;
for i = 1:length(dataFiles)
    % Plot normalized intensity values over time for the current data file
    len = min(length(data.time), length(averaged_intensity_values{i}));
    plot(data.time(1:len), averaged_intensity_values{i}(1:len), 'LineWidth', 1.5)

    
    hold on;
end

% Add labels and title to the plot
xlabel('Time [s]');
ylabel('Normalized Intensity');
title('Normalized Calcium Intensity Over Time for All Data Files');
grid on;

% Add a legend to differentiate between regions
legend(cellstr(num2str((1:length(dataFiles))', 'CO %d'))); % Generate legend entries for all regions


% Hold off to prevent further additions to the plot
hold off;

%% % Plot normalized First Peaks 
first_peaks_normalized = cell(length(dataFiles), 1);
window_size = 40; % Keep window size flexible to prevent truncation issues
figure;
hold on;
for i = 1:length(dataFiles)
 intensity_data = cell2mat(all_normalized_intensity_values{i});
 num_rows = size(intensity_data, 1);
    for row = 1:num_rows
     peak_locs = all_peak_locs{i}{row};
     peak_locs = peak_locs(peak_locs <= length(time));
        if ~isempty(peak_locs)
         first_peak_loc = peak_locs(1);
        % Extract a fixed window around the first peak
         start_index = max(1, first_peak_loc - floor(window_size / 2));
         end_index = min(length(time), first_peak_loc + floor(window_size / 2));
         window_time = time(start_index:end_index) - time(first_peak_loc);
         window_intensity = intensity_data(row, start_index:end_index);
        % Normalize to peak amplitude
         peak_amplitude = intensity_data(row, first_peak_loc);
         normalized_window_intensity = window_intensity / peak_amplitude;
         plot(window_time, normalized_window_intensity, 'LineWidth', 1);
        % Store normalized peaks
         first_peaks_normalized{i}{row} = normalized_window_intensity;
        end
    end
end
xlabel('Time relative to first peak [s]');
ylabel('Normalized Intensity (to first peak)');
title('Normalized First Peaks Overlay');
grid on;
hold off;

%% % Cross-correlation based alignment for normalized first peaks
window_size = 40; % Same as in your original code

% First, let's collect all valid peaks
all_normalized_peaks = {};
valid_peaks_count = 0;

for i = 1:length(dataFiles)
    if iscell(first_peaks_normalized{i})
        for row = 1:length(first_peaks_normalized{i})
            if ~isempty(first_peaks_normalized{i}{row})
                valid_peaks_count = valid_peaks_count + 1;
                all_normalized_peaks{valid_peaks_count} = first_peaks_normalized{i}{row};
            end
        end
    end
end

% Find the peak with median length to use as the reference waveform
peak_lengths = cellfun(@length, all_normalized_peaks);
[~, median_idx] = min(abs(peak_lengths - median(peak_lengths)));
reference_waveform = all_normalized_peaks{median_idx};

% Create a time vector for the reference waveform
ref_time = linspace(-floor(window_size/2), floor(window_size/2), length(reference_waveform)) * mean(diff(time));

% Set up a common time grid for all aligned waveforms
common_time_vector = ref_time;
max_shift = floor(length(reference_waveform)/4); % Maximum allowed shift (25% of waveform length)

% Prepare matrix for aligned peaks
num_time_points = length(common_time_vector);
aligned_peaks = zeros(valid_peaks_count, num_time_points);

% Align each peak using cross-correlation
for i = 1:valid_peaks_count
    current_peak = all_normalized_peaks{i};
    
    % Interpolate to same length as reference if needed
    if length(current_peak) ~= length(reference_waveform)
        current_time = linspace(-floor(window_size/2), floor(window_size/2), length(current_peak)) * mean(diff(time));
        current_peak = interp1(current_time, current_peak, ref_time, 'linear', 0);
    end
    
    % Calculate cross-correlation
    [xcorr_val, lags] = xcorr(reference_waveform, current_peak);
    
    % Find optimal lag within max_shift constraint
    valid_lags = lags(abs(lags) <= max_shift);
    valid_xcorr = xcorr_val(abs(lags) <= max_shift);
    [~, max_idx] = max(valid_xcorr);
    optimal_lag = valid_lags(max_idx);
    
    % Shift current peak based on optimal lag
    if optimal_lag > 0
        % Shift right (pad left with zeros)
        shifted_peak = [zeros(1, optimal_lag), current_peak(1:end-optimal_lag)];
    elseif optimal_lag < 0
        % Shift left (pad right with zeros)
        shifted_peak = [current_peak(-optimal_lag+1:end), zeros(1, -optimal_lag)];
    else
        shifted_peak = current_peak;
    end
    
    % Store the aligned peak
    aligned_peaks(i, :) = shifted_peak;
end

% Calculate mean and standard deviation of aligned peaks
mean_peak = mean(aligned_peaks, 1);
std_peak = std(aligned_peaks, 0, 1);

% Plot 1: Individual traces with Mean ± STD
figure;
hold on;
% Plot individual traces with low opacity
for i = 1:size(aligned_peaks, 1)
    plot(common_time_vector, aligned_peaks(i, :), 'Color', [0.7 0.7 0.7 0.3], 'LineWidth', 0.5);
end
% Plot mean and std
plot(common_time_vector, mean_peak, 'b', 'LineWidth', 2);
fill([common_time_vector, fliplr(common_time_vector)], ...
     [mean_peak + std_peak, fliplr(mean_peak - std_peak)], ...
     'b', 'FaceAlpha', 0.3, 'EdgeColor', 'none');
xlabel('Time relative to first peak [s]');
ylabel('Normalized Intensity (to first peak)');
title('Aligned Individual Traces with Mean ± STD');
legend('Individual Traces', 'Mean', 'Mean ± STD');
grid on;
hold off;

% % Optional: Save the aligned peaks data
% aligned_peaks_data.time = common_time_vector;
% aligned_peaks_data.individual_peaks = aligned_peaks;
% aligned_peaks_data.mean = mean_aligned_peak;
% aligned_peaks_data.std = std_aligned_peak;
% % save('aligned_peaks_data.mat', 'aligned_peaks_data');



%% 
% % Plot 3D plot for all averaged data files
% figure;
% 
% % Create a vector for the region dimension
% region = 1:size(all_avg_normalized_intensity_values_concatenated, 1);
% % Create a grid for time and region dimensions
% [X, Y] = meshgrid(data.time, region);
% surf(X, Y, all_avg_normalized_intensity_values_concatenated, 'EdgeColor', 'none', 'DisplayName', ['File: ' dataFiles(i).name]);
% 
% hold on;
% 
% 
% % Add labels and title to the plot
% xlabel('Time [s]');
% ylabel('Region');
% zlabel('Intensity [a.u]');
% title('Calcium Intensity Over Time for All Data Files as 3D surface');
% view(3); % Set view to 3D
% 
% % Hold off to prevent further additions to the plot
% hold off;


%% Plot 3D plot for all data files

% Create a grid for time and region dimensions
[time_grid, region_grid] = meshgrid(time, 1:size(all_normalized_intensity_values_concatenated, 1));

% Define colors for each data file
colors = cool(length(dataFiles));

% Plot 3D plot for all data files
figure;
% Plot intensity values over time for all data files
for i = 1:length(dataFiles)
      
    % Plot intensity values for the current data file
    plot3(time_grid(i,:), region_grid(i,:), all_normalized_intensity_values_concatenated(i,1:length(time_grid)), '.-', ...
        'Color', colors(i,:), 'MarkerSize', 10, ...
        'DisplayName', strrep(dataFiles(i).name, '_', '\_'));
    
    hold on;
end

% Add labels and title to the plot
xlabel('Time [s]');
ylabel('Region');
zlabel('Intensity [a.u]');
title('Normalized Calcium Intensity Over Time for All Data Files');

% Set the view to 3D
view(3);

% Add a legend to differentiate between regions
legend(cellstr(num2str((1:size(all_avg_normalized_intensity_values_concatenated, 1))', 'CO %d'))); % Generate legend entries for all regions

% Grid on
grid on;

%% FFT Analysis part 1
% % Compute the FFT of the averaged normalized intensity values 
% fft_intensity_values = fft(all_avg_normalized_intensity_values_concatenated, [], 2);
% 
% % Initialize an array to store significant frequencies
% all_significant_freq = [];
% 
% % Compute the frequency axis
% Fs = 1 / mean(diff(data.time)); % Sampling frequency (Hz)
% L = size(all_avg_normalized_intensity_values_concatenated, 2); % Length of signal
% f = Fs*(0:(L/2))/L; % Frequency axis
% 
% figure;
% subplot(2,1,1);
% for region = 1:size(all_avg_normalized_intensity_values_concatenated, 1)
%     % Compute single-sided amplitude spectrum
%     P1 = abs(fft_intensity_values(region, 1:L/2+1));
%     P1(2:end-1) = 2*P1(2:end-1);
% 
%     % Determine background noise level
%     noise_level = mean(P1(10:end)); % Excluding DC component and low-frequency noise
% 
%     % Identify significant frequency components above noise level
%     significant_freq_indices = find(P1(2:end) > noise_level) + 1; % Exclude the first element (DC component) and adjust indices due to 2:end
% 
%     % Concatenate significant frequency indices
%     all_significant_freq = [all_significant_freq, f(significant_freq_indices)];
% 
%     % Plot the FFT results for the current region with significant frequency components above noise level
%     plot(f(significant_freq_indices), P1(significant_freq_indices), 'LineWidth', 1.5, ...
%         'DisplayName', sprintf('CO %d - Significant Frequency Components', region));
%     hold on;
% end
% 
% % Plot the mean of significant frequencies
% mean_freq = mean(all_significant_freq);
% plot([mean_freq mean_freq], ylim, '--r', 'LineWidth', 2, 'DisplayName', 'Mean Frequency');
% 
% % Add labels and title to the plot
% xlabel('Frequency [Hz]');
% ylabel('Amplitude');
% title('FFT of Normalized Calcium Intensity for All Cardiac Organoids (CO)');
% 
% % Add a legend to differentiate between regions
% legend([cellstr(num2str((1:size(all_avg_normalized_intensity_values_concatenated, 1))', 'CO %d')); 'Mean']); % Generate legend entries for all regions
% 
% % Hold off to prevent further additions to the plot
% hold off;
% 
% % Plot histogram of significant frequencies
% subplot(2,1,2);
% histogram(all_significant_freq, 20); % Adjust the number of bins as needed
% xlabel('Frequency [Hz]');
% ylabel('Frequency Count');
% title('Distribution of Main Frequencies');
%% FFT Analysis part 2
% % Initialize an array to store significant frequencies for each data file
% all_significant_freq_per_file = cell(length(dataFiles), 1);
% 
% 
% % Loop through each data file (cardiac organoid)
% for file_idx = 1:length(dataFiles)
%     % Get the normalized intensity values for the current data file
%     corrected_intensity_values = all_normalized_intensity_values{file_idx};
% 
%     % Convert cell array to matrix for FFT computation
%     normalized_intensity_matrix = cell2mat(corrected_intensity_values);
% 
%     % Compute the FFT of the normalized intensity values for each region
%     fft_intensity_values = fft(normalized_intensity_matrix, [], 2);
% 
%     % Initialize an array to store significant frequencies
%     significant_freq = [];
% 
%     % Compute the frequency axis
%     Fs = 1 / mean(diff(data.time)); % Sampling frequency (Hz)
%     L = size(normalized_intensity_matrix, 2); % Length of signal
%     f = Fs * (0:(L/2)) / L; % Frequency axis
% 
%     % Loop through each region in the current data file
%     for region = 1:size(normalized_intensity_matrix, 1)
%         % Compute single-sided amplitude spectrum
%         P1 = abs(fft_intensity_values(region, 1:L/2+1));
%         P1(2:end-1) = 2 * P1(2:end-1);
% 
%         % Determine background noise level
%         noise_level = mean(P1(10:end)); % Excluding DC component and low-frequency noise
% 
%         % Identify significant frequency components above noise level
%         all_significant_freq_indices = find(P1(2:end) > noise_level) + 1; % Exclude the first element (DC component) and adjust indices due to 2:end
% 
%         % Concatenate significant frequency indices
%         significant_freq = [significant_freq, f(all_significant_freq_indices)];
%     end
% 
%     % Store significant frequencies for the current data file
%     all_significant_freq_per_file{file_idx} = significant_freq;
% end
% 
% % Find the maximum number of significant frequencies among all cardiac organoids
% max_freq_count = max(cellfun(@numel, all_significant_freq_per_file));
% 
% % Pad the cell arrays with zeros to make them all have the same size
% for file_idx = 1:length(dataFiles)
%     current_freq_count = numel(all_significant_freq_per_file{file_idx});
%     if current_freq_count < max_freq_count
%         % Pad with zeros to match the maximum frequency count
%         all_significant_freq_per_file{file_idx} = [all_significant_freq_per_file{file_idx}, zeros(1, max_freq_count - current_freq_count)];
%     end
% end
% 
% % Concatenate the padded cell arrays into a matrix
% all_significant_freq_concatenated = cell2mat(all_significant_freq_per_file);
% 
% % Compute mean and standard deviation of significant frequencies for each cardiac organoid
% mean_all_significant_freq_per_file = cellfun(@mean, all_significant_freq_per_file);
% std_all_significant_freq_per_file = cellfun(@std, all_significant_freq_per_file);
% 
% % Plot mean and standard deviation of main frequencies per organoid
% figure;
% subplot(3,1,1);
% boxplot(all_significant_freq_concatenated', 'Labels', cellstr(num2str((1:length(dataFiles))', 'CO %d')));
% % hold on;
% % plot(mean_all_significant_freq_per_file, 'ro', 'MarkerSize', 8, 'LineWidth', 2, 'DisplayName', 'Mean Frequency');
% % errorbar(1:length(dataFiles), mean_all_significant_freq_per_file, std_all_significant_freq_per_file, 'k', 'LineStyle', 'none', 'LineWidth', 2, 'DisplayName', 'Standard Deviation');
% % hold off;
% 
% % Add labels and title
% xlabel('Cardiac Organoid (CO)');
% ylabel('Frequency [Hz]');
% title('Main Frequencies Across Cardiac Organoids (COs)');
% % legend('show');
% 
% % Plot FFT and histogram for all cardiac organoids
% subplot(3,1,2);
% for file_idx = 1:length(dataFiles)
%     % Plot the FFT results for the current data file
%     histogram(all_significant_freq_per_file{file_idx}, 20, 'FaceAlpha', 0.5, 'DisplayName', sprintf('CO %d', file_idx));
%     hold on;
% end
% 
% % Add labels and title to the plot
% xlabel('Frequency [Hz]');
% ylabel('Frequency Count');
% title('Distribution of Main Frequencies Across Cardiac Organoids (COs)');
% legend('show');
% hold off;
% 
% subplot(3,1,3);
% % Plot histogram of significant frequencies for all cardiac organoids
% histogram(all_significant_freq_concatenated, 20);
% xlabel('Frequency [Hz]');
% ylabel('Frequency Count');
% title('Distribution of Main Frequencies (All COs)');
% 
% 
% 
% %% 
% % Fit a right-sided Gaussian distribution to the frequencies
% freq_data = all_significant_freq_concatenated;
% pd = fitdist(freq_data(freq_data > 0), 'Normal');
% 
% % Define a threshold based on the standard deviation of the Gaussian distribution
% sigma_threshold = pd.sigma / 2;
% 
% % Extract main frequency components excluding those close to 0
% main_freq_per_organoid = cellfun(@(freq) freq(abs(freq) > sigma_threshold), all_significant_freq_per_file, 'UniformOutput', false);
% 
% % Compute mean and standard deviation of main frequencies for each cardiac organoid
% mean_main_freq_per_organoid = cellfun(@mean, main_freq_per_organoid);
% std_freq_per_organoid = cellfun(@std, main_freq_per_organoid);
% 
% % Determine the maximum length of frequency vectors
% max_length = max(cellfun(@length, main_freq_per_organoid));
% 
% % Pad shorter frequency vectors with NaN values
% main_freq_per_organoid_padded = cellfun(@(x) [x, nan(1, max_length - length(x))], main_freq_per_organoid, 'UniformOutput', false);
% 
% % Convert to matrix and plot
% main_freq_matrix = cell2mat(main_freq_per_organoid_padded);
% 
% 
% % Plot mean and standard deviation of main frequencies per organoid
% figure;
% subplot(3,1,1);
% boxplot(main_freq_matrix', 'Labels', cellstr(num2str((1:length(dataFiles))', 'CO %d')));
% hold on;
% % plot(mean_all_significant_freq_per_file, 'ro', 'MarkerSize', 8, 'LineWidth', 2, 'DisplayName', 'Mean Frequency');
% % errorbar(1:length(dataFiles), mean_all_significant_freq_per_file, std_all_significant_freq_per_file, 'k', 'LineStyle', 'none', 'LineWidth', 2, 'DisplayName', 'Standard Deviation');
% % Add labels and title
% xlabel('Cardiac Organoid (CO)');
% ylabel('Frequency [Hz]');
% title('Distribution of Main Frequencies Across Cardiac Organoids (COs)');
% hold off;
% 
% 
% % Plot FFT and histogram for all cardiac organoids
% subplot(3,1,2);
% for file_idx = 1:length(dataFiles)
%     % Plot the FFT results for the current data file
%     histogram(main_freq_per_organoid_padded{file_idx}, 20,'FaceColor', cmap(file_idx,:), 'FaceAlpha', 0.5, 'DisplayName', sprintf('CO %d', file_idx));
%     hold on;
% end
% mean_main_freq = mean(mean_main_freq_per_organoid);
% plot([mean_main_freq mean_main_freq], ylim, '--r', 'LineWidth', 2, 'DisplayName', 'Mean Frequency');
% 
% % Add labels and title to the plot
% xlabel('Frequency [Hz]');
% ylabel('Frequency Count');
% % title('Distribution of Main Frequencies Across Cardiac Organoids (COs)');
% legend('show');
% hold off;
% 
% subplot(3,1,3);
% % Plot histogram of significant frequencies for all cardiac organoids
% histogram(main_freq_matrix, 20);
% hold on
% plot([mean_main_freq mean_main_freq], ylim, '--r', 'LineWidth', 2, 'DisplayName', 'Mean Frequency');
% xlabel('Frequency [Hz]');
% ylabel('Frequency Count');
% title('Distribution of Main Frequencies (All COs)');
% hold off
% 

    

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
    saveas(figHandles(i), fileNameFig);  % Save figures as .jpg files
end


% Create a name for the .mat data file
fileNameData = fullfile(pathSave, strcat(fileName, '_Data.mat'));  
pixelsPerMicrometer = data.pixelsPerMicrometer;

% Save all relevant variables into the .mat file
save(fileNameData,'mean_freq_values', 'mean_frequency_all', 'std_frequency_all','mean_pt_values','mean_ptp_values', 'mean_ptp_all', ...
    'std_ptp_all','mean_pa_values', 'mean_pa_all', 'std_pa_all','mean_peak_widths', 'mean_pw_all', 'std_pw_all', ...
    'mean_pw_values_75','mean_pw_75_all', 'std_pw_75_all','mean_pw_values_25', 'mean_pw_25_all', 'std_pw_25_all',...
    'averaged_intensity_values','time','pixelsPerMicrometer','mean_time_to_max','mean_ttM_all','std_ttM_all','all_uniqueArea',...
    'mean_ISI_values','mean_ISI_all','std_ISI_all','cv_ISI_values','mean_cv_ISI_all','std_cv_ISI_all',...
    'all_normalized_peaks','mean_peak','std_peak','common_time_vector','frequency_ISI');





%% Custome Functions
function concatenated_data = concatenate_cell_arrays(cell_array)
    % Check the size of the input cell array
    if size(cell_array, 1) ~= 1
        % If it's not a row vector, transpose it
        cell_array = cell_array';
    end
    % Determine the maximum length among inner arrays
        max_inner_length = max(cellfun(@(x) size(x{1}, 2), cell_array));
        total_elements = 0;

    % Determine the total number of elements across all inner arrays
    for k = 1:length(cell_array)
    num_elements = size(cell_array{k}, 1);
    total_elements = total_elements+num_elements;
    end
    % Preallocate matrix for concatenated data
    concatenated_data = NaN(total_elements, max_inner_length);
    
      % Loop through each inner cell array
    for i = 1:length(cell_array)
        current_inner_cell_array = cell_array{i}; % Retrieve the current inner cell array
        current_length = size(current_inner_cell_array{1}, 2); % Length of current inner array
        
        % Check the size of the content of the inner cell array
        if current_length < max_inner_length
            % If the length is shorter, pad with NaN values to match the length of the longest array
            concatenated_data(i, 1:current_length) = current_inner_cell_array{1};
        else
            % If the length matches or exceeds the maximum, assign to the concatenated_data directly
            concatenated_data(i, :) = current_inner_cell_array{1};
        end
    end
end


