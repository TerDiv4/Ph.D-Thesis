clear vars;
close all;
% Load your data file
data = readtable('split_7_9_250212_Exp146_Day6_7-01-2_AcquisitionBlock1.czi #18_pos_18_signal.csv'); % Replace with actual file name


time = table2array(data(:,"Time__Frames_"));
signal = table2array(data(:,"Average_Intensity"));

% Initialize variables
num_rows = 1; % Assuming a single signal row; update for multiple signals
corrected_intensity_values = cell(num_rows, 1);
for j = 1:num_rows
    % Detect minima in the signal
    [~, minima_locs] = findpeaks(-signal, 'MinPeakDistance', 10); % Adjust distance as needed
    if isempty(minima_locs)
        minima_vals = signal; % Default to entire row if no minima detected
        warning('No minima detected for row %d. Using full data for baseline fit.', j);
    else
        minima_vals = signal(minima_locs);
    end

    % Compute baseline using linear fitting (instead of exponential decay)
    p_linear = polyfit(time(minima_locs), minima_vals, 1); % Linear fit (order 1)
    baseline_fit = polyval(p_linear, time); % Generate linear baseline across all time points

    % Refine baseline fit based on residuals
    residuals = minima_vals - interp1(time, baseline_fit, time(minima_locs), 'linear', 'extrap');
    threshold = 1.5 * std(residuals);
    valid_indices = abs(residuals) < threshold;

    if ~all(valid_indices)
        refined_minima_vals = minima_vals(valid_indices);
        refined_minima_locs = time(minima_locs(valid_indices));
        baseline_fit = polyval(polyfit(refined_minima_locs, refined_minima_vals, 1), time); % Linear fit refinement
        baseline_fit = smoothdata(baseline_fit, 'movmean', 5); % Smooth baseline
    end

    % Subtract baseline from signal
    corrected_intensity_values{j} = signal - baseline_fit;
end
%% 

% Plot original and corrected signals
figure;
% plot(time, signal, 'r-', 'DisplayName', 'Original Signal');
hold on;
plot(time, corrected_intensity_values{1}, 'b-', 'DisplayName', 'Corrected Signal');
xlabel('Time (Frames)');
ylabel('Intensity');
legend;
title('Signal Correction');
disp('Signal cleanup complete!');
%% 


saveas(gcf, 'corrected_signal.svg');
disp('Figure saved as SVG file: corrected_signal.svg');
