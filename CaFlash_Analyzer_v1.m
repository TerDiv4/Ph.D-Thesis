%% Preamble
clearvars;
close all;

% Set initial directroy
inFold = 'E:\\My UCSB\\Streichan Lab\\Images';
dataFolder = uigetdir(inFold, "Select Data folder"); %Ask user for input folder

% Get a list of all the data.mat files in the directory
dataFiles = dir(fullfile(dataFolder, '*.mat'));
% Extract the folder name without the path
[path, folderName, ~] = fileparts(dataFolder);
path = strcat(path,'\',folderName);
% Load the first .mat file for number of timePoints and bin size
data = load(fullfile(dataFolder, dataFiles(1).name));
% Initialize variables
averaged_intensity_values = cell(1, length(dataFiles)); % Cell array to store average intensity values for each file
all_normalized_intensity_values = cell(1, length(dataFiles)); % Initialize container for normalized intensity values
%% 

% Loop through all data files
for i = 1:length(dataFiles)
    % Load the data from the file
    data = load(fullfile(dataFolder, dataFiles(i).name));

    % Check if the variables exist in the loaded data
    if ~isfield(data, 'pixelsPerMicrometer') || ~isfield(data, 'time') ...
            || ~isfield(data, 'intensity_dataCell') || ~isfield(data, 'regionStatsCell')...
            || ~isfield(data, 'maxChangeValue') || ~isfield(data, 'numClusters')
        error('One or more expected variables not found in file %s', dataFiles(i).name);
    end

    % Extract intensity data from the loaded data
    intensity_values = cell2mat(data.intensity_dataCell);
    intensity_values = [intensity_values.HeatmapIntensityData];

    % Check for NaN values in intensity data and exclude them
    valid_intensity_values = intensity_values(~any(isnan(intensity_values), 2), :);

    % Initialize arrays to store peak locations, baseline intensity, and normalized intensity for each row
    num_rows = size(valid_intensity_values, 1);
    peak_locs_cell = cell(num_rows, 1);
    baseline_intensity = zeros(num_rows, 1);
    normalized_intensity_values = cell(num_rows, 1);

    % Loop through each row in valid intensity values
    for j = 1:num_rows
        % Find peaks in the current row
        [~, peak_locs] = findpeaks(valid_intensity_values(j,:), 'MinPeakDistance', 10); % Adjust MinPeakDistance as needed
        peak_locs_cell{j} = peak_locs;

        % Calculate baseline intensity for the current row
        [~, minima_locs] = findpeaks(-valid_intensity_values(j,:), 'MinPeakDistance', 10); % Adjust MinPeakDistance as needed
        minima_vals = valid_intensity_values(j, minima_locs);
        baseline_intensity(j) = mean(minima_vals);

        % Normalize intensity data based on baseline intensity for the current row
        normalized_intensity_values{j} = valid_intensity_values(j,:) ./ baseline_intensity(j);
    end

    % Average intensity data across all rows (1st dimension)
    average_intensity_value = mean(cell2mat(normalized_intensity_values), 1);

    % Store normalized intensity values and averaged intensity values for all data files
    all_normalized_intensity_values{i} = normalized_intensity_values;
    averaged_intensity_values{i} = average_intensity_value;
end

% Concatenate normalized intensity values from all files
all_normalized_intensity_values_concatenated = concatenate_cell_arrays(all_normalized_intensity_values);

% Concatenate normalized intensity values from all files
all_avg_normalized_intensity_values_concatenated = concatenate_cell_arrays(averaged_intensity_values');


%% 

% Plot average intensity values for each data file
figure;
for i = 1:length(dataFiles)
    % Plot normalized intensity values over time for the current data file
    plot(data.time(1:400), all_normalized_intensity_values{i}(1:400), 'LineWidth', 1.5, ...
        'DisplayName', ['File: ' dataFiles(i).name]);
    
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

%% 
% Plot 3D plot for all data files
figure;

% Create a vector for the region dimension
region = 1:size(all_avg_normalized_intensity_values_concatenated, 1);
% Create a grid for time and region dimensions
[X, Y] = meshgrid(data.time, region);
surf(X, Y, all_avg_normalized_intensity_values_concatenated, 'EdgeColor', 'none', 'DisplayName', ['File: ' dataFiles(i).name]);

hold on;


% Add labels and title to the plot
xlabel('Time [s]');
ylabel('Region');
zlabel('Intensity [a.u]');
title('Calcium Intensity Over Time for All Data Files as 3D surface');
view(3); % Set view to 3D

% Hold off to prevent further additions to the plot
hold off;


% %% Plot 3D plot for all data files
% 
% figure;
% 
% % Create a grid for time and region dimensions
% [time_grid, region_grid] = meshgrid(data.time, 1:size(all_avg_normalized_intensity_values_concatenated, 1));
% 
% % Define colors for each data file
% colors = cool(length(dataFiles));
% 
% % Plot 3D plot for all data files
% figure;
% % Plot intensity values over time for all data files
% for i = 1:length(dataFiles)
%       
%     % Plot intensity values for the current data file
%     plot3(time_grid(i,:), region_grid(i,:), all_normalized_intensity_values{i}, '-', ...
%         'Color', colors(i,:), 'MarkerSize', 10, ...
%         'DisplayName', strrep(dataFiles(i).name, '_', '\_'));
%     
%     hold on;
% end
% 
% % Add labels and title to the plot
% xlabel('Time [s]');
% ylabel('Region');
% zlabel('Intensity [a.u]');
% title('Normalized Calcium Intensity Over Time for All Data Files');
% 
% % Set the view to 3D
% view(3);
% 
% % Add a legend to differentiate between regions
% legend(cellstr(num2str((1:size(all_avg_normalized_intensity_values_concatenated, 1))', 'CO %d'))); % Generate legend entries for all regions
% 
% % Grid on
% grid on;

%% 
% Compute the FFT of the normalized intensity values for each region
fft_intensity_values = fft(all_avg_normalized_intensity_values_concatenated, [], 2);

% Initialize an array to store significant frequencies
all_significant_freq = [];

% Compute the frequency axis
Fs = 1 / mean(diff(data.time)); % Sampling frequency (Hz)
L = size(all_avg_normalized_intensity_values_concatenated, 2); % Length of signal
f = Fs*(0:(L/2))/L; % Frequency axis

figure;
subplot(2,1,1);
for region = 1:size(all_avg_normalized_intensity_values_concatenated, 1)
    % Compute single-sided amplitude spectrum
    P1 = abs(fft_intensity_values(region, 1:L/2+1));
    P1(2:end-1) = 2*P1(2:end-1);
    
    % Determine background noise level
    noise_level = mean(P1(10:end)); % Excluding DC component and low-frequency noise
    
    % Identify significant frequency components above noise level
    significant_freq_indices = find(P1(2:end) > noise_level) + 1; % Exclude the first element (DC component) and adjust indices due to 2:end
    
    % Concatenate significant frequency indices
    all_significant_freq = [all_significant_freq, f(significant_freq_indices)];
    
    % Plot the FFT results for the current region with significant frequency components above noise level
    plot(f(significant_freq_indices), P1(significant_freq_indices), 'LineWidth', 1.5, ...
        'DisplayName', sprintf('CO %d - Significant Frequency Components', region));
    hold on;
end

% Plot the mean of significant frequencies
mean_freq = mean(all_significant_freq);
plot([mean_freq mean_freq], ylim, '--r', 'LineWidth', 2, 'DisplayName', 'Mean Frequency');

% Add labels and title to the plot
xlabel('Frequency [Hz]');
ylabel('Amplitude');
title('FFT of Normalized Calcium Intensity for All Cardiac Organoids (CO)');

% Add a legend to differentiate between regions
legend([cellstr(num2str((1:size(all_avg_normalized_intensity_values_concatenated, 1))', 'CO %d')); 'Mean']); % Generate legend entries for all regions

% Hold off to prevent further additions to the plot
hold off;

% Plot histogram of significant frequencies
subplot(2,1,2);
histogram(all_significant_freq, 20); % Adjust the number of bins as needed
xlabel('Frequency [Hz]');
ylabel('Frequency Count');
title('Distribution of Main Frequencies');
%% 
% Initialize an array to store significant frequencies for each data file
all_significant_freq_per_file = cell(length(dataFiles), 1);


% Loop through each data file (cardiac organoid)
for file_idx = 1:length(dataFiles)
    % Get the normalized intensity values for the current data file
    normalized_intensity_values = all_normalized_intensity_values{file_idx};

    % Convert cell array to matrix for FFT computation
    normalized_intensity_matrix = cell2mat(normalized_intensity_values);

    % Compute the FFT of the normalized intensity values for each region
    fft_intensity_values = fft(normalized_intensity_matrix, [], 2);

    % Initialize an array to store significant frequencies
    all_significant_freq = [];

    % Compute the frequency axis
    Fs = 1 / mean(diff(data.time)); % Sampling frequency (Hz)
    L = size(normalized_intensity_matrix, 2); % Length of signal
    f = Fs * (0:(L/2)) / L; % Frequency axis

    % Loop through each region in the current data file
    for region = 1:size(normalized_intensity_matrix, 1)
        % Compute single-sided amplitude spectrum
        P1 = abs(fft_intensity_values(region, 1:L/2+1));
        P1(2:end-1) = 2 * P1(2:end-1);

        % Determine background noise level
        noise_level = mean(P1(10:end)); % Excluding DC component and low-frequency noise

        % Identify significant frequency components above noise level
        significant_freq_indices = find(P1(2:end) > noise_level) + 1; % Exclude the first element (DC component) and adjust indices due to 2:end

        % Concatenate significant frequency indices
        all_significant_freq = [all_significant_freq, f(significant_freq_indices)];
    end

    % Store significant frequencies for the current data file
    all_significant_freq_per_file{file_idx} = all_significant_freq;
end

% Find the maximum number of significant frequencies among all cardiac organoids
max_freq_count = max(cellfun(@numel, all_significant_freq_per_file));

% Pad the cell arrays with zeros to make them all have the same size
for file_idx = 1:length(dataFiles)
    current_freq_count = numel(all_significant_freq_per_file{file_idx});
    if current_freq_count < max_freq_count
        % Pad with zeros to match the maximum frequency count
        all_significant_freq_per_file{file_idx} = [all_significant_freq_per_file{file_idx}, zeros(1, max_freq_count - current_freq_count)];
    end
end

% Concatenate the padded cell arrays into a matrix
all_significant_freq_concatenated = cell2mat(all_significant_freq_per_file);

% Plot FFT and histogram for all cardiac organoids
figure;
subplot(2,1,1);
for file_idx = 1:length(dataFiles)
    % Plot the FFT results for the current data file
    histogram(all_significant_freq_per_file{file_idx}, 20, 'FaceAlpha', 0.5, 'DisplayName', sprintf('CO %d', file_idx));
    hold on;
end

% Add labels and title to the plot
xlabel('Frequency [Hz]');
ylabel('Frequency Count');
title('Distribution of Main Frequencies Across Cardiac Organoids (COs)');
legend('show');
hold off;

subplot(2,1,2);
% Plot histogram of significant frequencies for all cardiac organoids
histogram(all_significant_freq_concatenated, 20);
xlabel('Frequency [Hz]');
ylabel('Frequency Count');
title('Distribution of Main Frequencies (All COs)');

%% 
% Plot FFT mean and distribution for all cardiac organoids
figure;

% Plot mean of significant frequencies for each cardiac organoid
subplot(2,1,1);
bar(1:length(dataFiles), cellfun(@mean, all_significant_freq_per_file));
xlabel('Cardiac Organoid (CO)');
ylabel('Mean Frequency [Hz]');
title('Mean of Main Frequencies Across Cardiac Organoids (COs)');

% Plot distribution of significant frequencies for each cardiac organoid
subplot(2,1,2);
bar(1:length(dataFiles), cellfun(@std, all_significant_freq_per_file));
xlabel('Cardiac Organoid (CO)');
ylabel('Frequency Distribution');
title('Distribution of Main Frequencies Across Cardiac Organoids (COs)');

%% 
% Extract main frequency components excluding 0 for each cardiac organoid
main_freq_per_organoid = cellfun(@(freq) freq(freq ~= 0), all_significant_freq_per_file, 'UniformOutput', false);

% Compute mean and standard deviation of main frequencies for each cardiac organoid
mean_freq_per_organoid = cellfun(@mean, all_significant_freq_per_file);
std_freq_per_organoid = cellfun(@std, all_significant_freq_per_file);

% Plot mean and standard deviation of main frequencies per organoid
figure;
boxplot(cell2mat(all_significant_freq_per_file)', 'Labels', cellstr(num2str((1:length(dataFiles))', 'CO %d')));
hold on;
plot(mean_freq_per_organoid, 'ro', 'MarkerSize', 8, 'LineWidth', 2, 'DisplayName', 'Mean Frequency');
errorbar(1:length(dataFiles), mean_freq_per_organoid, std_freq_per_organoid, 'k', 'LineStyle', 'none', 'LineWidth', 2, 'DisplayName', 'Standard Deviation');
hold off;

% Add labels and title
xlabel('Cardiac Organoid (CO)');
ylabel('Frequency [Hz]');
title('Main Frequencies Across Cardiac Organoids (COs)');
legend('show');


    %% 
    
    figure;
    
    for q = 1:numRegions
        % Plot intensity values over time for the current region
        subplot(2, 1, 1); % Plot intensity vs. time
        plot(time, intensity_values(q,:), 'Color', colors(q, :), 'LineWidth', 2, ...
            'DisplayName', ['Region ' num2str(q)]);
        hold on;
        
        % Compute FFT
        Y = fft(intensity_values(q,:));
        Fs = 1 / (time(2) - time(1)); % Sampling frequency
        L = length(intensity_values(q,:)); % Length of signal
        f = Fs*(0:(L/2))/L; % Frequency vector
        P2 = abs(Y/L);
        P1 = P2(1:L/2+1);
        P1(2:end-1) = 2*P1(2:end-1);
        
        % Determine background noise level
        noise_level = mean(P1(10:end)); % Excluding DC component and low-frequency noise
        
        % Identify significant frequency components above noise level
        significant_freq_indices = find(P1 > noise_level);
        significant_freq = f(significant_freq_indices);
        
        % Plot single-sided amplitude spectrum
        subplot(2, 1, 2); % Plot frequency spectrum
        plot(f(significant_freq_indices), P1(significant_freq_indices), 'Color', colors(q, :), 'LineWidth', 2, ...
            'DisplayName', ['Region ' num2str(q)]);
        hold on;
    end
    
    % Add labels and title to the plots
    subplot(2, 1, 1);
    xlabel('Time [s]');
    ylabel('Intensity [a.u]');
    title('Calcium Intensity Over Time and Frequency Spectra for All Regions');
    grid on;
    
    subplot(2, 1, 2);
    xlabel('Frequency [Hz]');
    ylabel('Amplitude');
    grid on;
    
    % Add a legend to differentiate between regions
    subplot(2, 1, 1);
    legend('show', 'Location', 'Best');
    
    % Hold off to prevent further additions to the plots
    hold off;



    %% Plot

    % set the number of positions
    numpos = 8;
    
    x = data(:,1);
    xMat = repmat(x,1,numpos);
    
    y = 1:1:numpos;
    yMat = repmat(y, numel(x),1);
    
    zMat = data(:,2:numpos+1);
    
    
    
    %Fourier transformation
    L=length(x);
    zMatFFT = fft(zMat);
    P2 = abs(zMatFFT/L);
    P1 = P2(1:L/2+1,:);
    P1(:,2:end-1) = 2*P1(:,2:end-1);
    
    figure(1);
    fig1 = plot3(xMat,yMat,zMat,'-o','MarkerSize', 2);
    set(gca, 'ColorOrder', colormap(cool(10)))
    title('Spontanious Calcium Waves @ day 25 , Sample7 ')
    xlabel('Recording Time [s]')
    ylabel('Experimental Position')
    zlabel('Mean Intensity [a.u.]')
    grid on
    count = 1;
    Legend=cell(7,1);
     for iter=1:7
    %    Legend{count}=strcat( num2str(iter),' h');
       Legend{count}=strcat('Pos ', num2str(iter));
       count = count +1;
     end
    legend(Legend);
    
    figure(2);
    timeInt = 120:190;
    fig2 = plot(xMat(timeInt,:),zMat(timeInt,:),'-o','MarkerSize',2);
    set(gca, 'ColorOrder', colormap(cool(10)))
    title('Spontanious Calcium Waves @ day 25 , Sample7 ')
    xlabel('Recording Time [s]')
    ylabel('Mean Intensity [a.u.]')
    grid on
    count = 1;
    Legend=cell(7,1);
     for iter=1:7
    %    Legend{count}=strcat( num2str(iter),' h');
       Legend{count}=strcat('Pos ', num2str(iter));
       count = count +1;
     end
    legend(Legend);
    
    figure(3)
    pos = 1;
    fig3 = plot(xMat(timeInt,pos),zMat(timeInt,pos),'-o','MarkerSize', 2);
    xlabel('Recording Time [s]')
    ylabel('Mean Intensity [a.u.]')
    title('Pos 1')
    grid on
    % legend('Pos 1','Pos 2');
    
    figure(4)
    pos = 7;
    fig4 = plot(xMat(timeInt,pos),zMat(timeInt,pos),'-o','MarkerSize', 2)
    xlabel('Recording Time [s]')
    ylabel('Mean Intensity [a.u.]')
    title(strcat('Pos ', num2str(pos)))
    grid on
    % legend('Pos 1','Pos 2');
    
    figure(5);
    fig5 = plot3(xMat(1:length(P1)-1,:),yMat(1:length(P1)-1,:),P1(1:L/2,:),'-o','MarkerSize', 2);
    set(gca, 'ColorOrder', colormap(cool(10)))
    title('FFT Spontanious Calcium Waves @ day 25 , Sample7 ')
    xlabel('Frequenzy [Hz]')
    ylabel('Experimental Position')
    zlabel('Mean Intensity [a.u.]')
    grid on
    count = 1;
    Legend=cell(7,1);
     for iter=1:7
    %    Legend{count}=strcat( num2str(iter),' h');
       Legend{count}=strcat('Pos ', num2str(iter));
       count = count +1;
     end
    legend(Legend);
    
    %% Save Data
    figHandles = findall(0,'Type','figure'); 
    
    for i=1:numel(figHandles)
    fileName = strcat(path,'\',folderName,"Fig"+i,".jpg");
    exportgraphics(figHandles(i),fileName);
    end




%% Custome Functions
function concatenated_data = concatenate_cell_arrays(cell_array)
    % Determine the maximum length among inner arrays
    max_inner_length = max(cellfun(@(x) size(x{1}, 2), cell_array));
    
    % Determine the total number of elements across all inner arrays
    total_elements = sum(cellfun(@(x) size(x{1}, 1), cell_array));
    
    % Preallocate matrix for concatenated data
    concatenated_data = NaN(total_elements, max_inner_length);
    
    % Loop through each inner cell array
    start_idx = 1;
    for i = 1:length(cell_array)
        current_inner_cell_array = cell_array{i}; % Retrieve the current inner cell array
        current_length = size(current_inner_cell_array{1}, 1); % Length of current inner array
        
        % Check the size of the content of the inner cell array
        if current_length < max_inner_length
            % If the length is shorter, pad with NaN values to match the length of the longest array
            concatenated_data(start_idx:start_idx+current_length-1, :) = current_inner_cell_array{1};
        else
            % If the length matches or exceeds the maximum, assign to the concatenated_data directly
            concatenated_data(start_idx:start_idx+max_inner_length-1, :) = current_inner_cell_array{1};
        end
        start_idx = start_idx + current_length;
    end
end






function baseline = identifyBaseline(regionIntensity, gradientThreshold)
    % Calculate the gradient of the intensity data
    gradientIntensity = gradient(double(regionIntensity));
    
    % Define the threshold for the gradient
    gradThr = double(gradientThreshold); % This value will need to be adjusted based on your data
    
    % Identify the peaks: points where the gradient exceeds the threshold
    peakIndices = (gradientIntensity > gradThr);
    
    % Identify the baseline points: all points that are not peaks
    baselineIndices = ~peakIndices;
    
    % Calculate the baseline as the average intensity of the baseline points
    baseline = mean(regionIntensity(baselineIndices), 'all');
end