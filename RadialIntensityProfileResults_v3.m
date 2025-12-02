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
numFiles = length(dataFiles);

% Initialize structure to store data with varying dimensions
data_collection = struct();

% Loop over all the data files and load each one
for i = 1:numFiles
    % Load the data from the .mat file
    data = load(fullfile(dataFolder, dataFiles(i).name));
    
    % Store the original file data
    data_collection(i).filename = dataFiles(i).name;
    data_collection(i).IntmeanTPCor = data.IntmeanTPCor;
    data_collection(i).GradIntmeanTP = data.GradIntmeanTP;
    data_collection(i).Intstd = data.Intstd;
    data_collection(i).intensity_mean = data.intensity_mean;
    data_collection(i).maxGradIntmeanTP = data.maxGradIntmeanTP;
    data_collection(i).mean_GradIntmeanTP = data.mean_GradIntmeanTP;
    data_collection(i).std_GradIntmeanTP = data.std_GradIntmeanTP;
    data_collection(i).mean_Intstd = data.mean_Inststd;
    data_collection(i).std_Intstd = data.std_Inststd;
    data_collection(i).mean_IntmeanTP = data.mean_IntmeanTP;
    data_collection(i).std_IntmeanTP = data.std_IntmeanTP;
    data_collection(i).mean_area = data.mean_area;
    data_collection(i).std_area = data.std_area;
    data_collection(i).mean_circularity = data.mean_circularity;
    data_collection(i).std_circularity = data.std_circularity;
    data_collection(i).mean_circularity_Int = data.mean_circularity_Int;
    data_collection(i).std_circularity_Int = data.std_circularity_Int;
    data_collection(i).mean_eccentricity_Int = data.mean_eccentricity_Int;
    data_collection(i).std_eccentricity_Int = data.std_eccentricity_Int;
    data_collection(i).mean_orientation = data.mean_orientation;
    data_collection(i).std_orientation = data.std_orientation;
    data_collection(i).mean_orientation_Int = data.mean_orientation_Int;
    data_collection(i).std_orientation_Int = data.std_orientation_Int;
    data_collection(i).timePoints = data.timePoints;
    data_collection(i).maxValAll = data.maxValAll;
    data_collection(i).maxIndAll = data.maxIndAll;
    
    
    % Store the dimensions for later use
    [rows, cols] = size(data.IntmeanTPCor);
    data_collection(i).num_columns = cols;
end

% Create arrays for the data that has consistent sizes across files
numTimePoints = length(data_collection(1).timePoints);

% Preallocate arrays for consistent data
combined_mean_IntmeanTP = zeros(numTimePoints, numFiles);
combined_std_IntmeanTP = zeros(numTimePoints, numFiles);
combined_mean_GradIntmeanTP = zeros(numTimePoints, numFiles);
combined_maxGradIntmeanTP = zeros(1, numFiles);
combined_timePoints = zeros(numTimePoints, numFiles);
combined_std_GradIntmeanTP = zeros(numTimePoints, numFiles);

% Fill the arrays
for i = 1:numFiles
    combined_mean_IntmeanTP(:, i) = data_collection(i).mean_IntmeanTP;
    combined_std_IntmeanTP(:, i) = data_collection(i).std_IntmeanTP;
    combined_maxGradIntmeanTP(i) = data_collection(i).maxGradIntmeanTP;
    combined_timePoints(:, i) = data_collection(i).timePoints';  % Transpose to make column vector
    combined_mean_GradIntmeanTP(:, i) = data_collection(i).mean_GradIntmeanTP;
    combined_std_GradIntmeanTP(:, i) = data_collection(i).std_GradIntmeanTP;
end

% Calculate means and standard deviations across all files
avg_mean_IntmeanTP = mean(combined_mean_IntmeanTP, 2);
avg_std_IntmeanTP = mean(combined_std_IntmeanTP, 2);
mean_maxGradIntmeanTP = mean(combined_maxGradIntmeanTP);

% Use the timePoints from the first file
timePoints = combined_timePoints(:, 1);

% Define a function to extract relevant parts of the file name by splitting on underscores
extract_label = @(filename) strsplit(filename, '_');  % Split by '_'

% Generate x_labels using only parts of the file names
x_labels_parts = cellfun(@(x) extract_label(erase(x, '.mat')), {dataFiles.name}, 'UniformOutput', false);
x_labels = cellfun(@(x) strcat(x{1}, '_', x{2}), x_labels_parts, 'UniformOutput', false);  % Concatenate parts
%% 

% Set the xMin and xMax limits for plotting
xMinlimit = 1;
xMaxlimit = 30;
% xMaxlimit = length(timePoints);

combined_secmaxVal= zeros(1, numFiles);
combined_secmaxTP= zeros(1, numFiles);

for i = 1:numFiles
    % Sort the peaks in descending order (based only on their values)
    [sortmaxValAll, sortedIndices] = sort(data_collection(i).maxValAll, 'descend');
    
    % Get the second-highest peak value and its time
    combined_secmaxVal(i) = sortmaxValAll(2);  % Second-highest peak value
    combined_secmaxTP(i) = timePoints(data_collection(i).maxIndAll(sortedIndices(2))); % Corresponding time
end

%% 

% Create figure for individual treatment means and standard deviations
fig = figure('Position', [100, 100, 1000, 600]);
cmap = colormap(cool(numFiles));
hold on

% Define xAxis for plotting
xAxis = timePoints(xMinlimit:xMaxlimit);

% Plot each treatment individually with its own mean and standard deviation
for i = 1:numFiles
    % Get the color for this treatment
    treatmentColor = cmap(i,:);
    
    % Get initial value (at timePoint 1 or 0)
    initialValue = combined_mean_IntmeanTP(xMinlimit, i);
    
    % Calculate relative values (compared to initial value)
    relative_mean = combined_mean_IntmeanTP(xMinlimit:xMaxlimit, i) / initialValue;
    relative_std = combined_std_IntmeanTP(xMinlimit:xMaxlimit, i) / initialValue;
    
    % Calculate curves for shading for this treatment
    curve1 = relative_mean + relative_std;
    curve2 = relative_mean - relative_std;
    
    % Create shaded area for std dev for this treatment
    try
        % Use the same color for both the outline and fill, varying the alpha
        shade(xAxis, curve1, '--', 'Color', treatmentColor, xAxis, curve2, '--', 'Color', treatmentColor, ...
            'FillType', [1 2;2 1], 'FillAlpha', 0.2, 'FillColor', treatmentColor);
    catch
        % Alternative if shade function is unavailable
        x2 = [xAxis; flipud(xAxis)];
        inBetween = [curve1; flipud(curve2)];
        h = fill(x2, inBetween, treatmentColor, 'FaceAlpha', 0.2);
        % Set the edge color to match the treatment color
        set(h, 'EdgeColor', treatmentColor);
    end
    
    % Plot mean line for this treatment
    plot(xAxis, relative_mean, 'Color', treatmentColor, 'LineWidth', 2);
    
    % Plot maxGradient marker for this treatment
    plot(combined_maxGradIntmeanTP(i), max(curve1)+0.1, 'v', 'Color', treatmentColor, 'LineWidth', 1.5, 'MarkerSize', 8);
    plot(combined_secmaxTP(i), max(curve1)+0.1,'*', 'Color', treatmentColor, 'LineWidth', 1.5, 'MarkerSize', 8)
    
    % Add vertical line at maxGradient for this treatment
    xline(combined_maxGradIntmeanTP(i), '--', 'Color', treatmentColor, 'LineWidth', 1);
end

% Add labels
xlabel('Time [h]');
ylabel('Relative Intensity (normalized to initial value)');
title('Individual Treatment Relative Intensity over Time');

% Add legend with file names
legend(x_labels, 'Location', 'eastoutside');

% Add horizontal line at y=1 to show baseline
% yline(1, 'k--', 'Initial value', 'LineWidth', 1);

hold off

% Save the figure
saveas(fig, 'Individual_Treatments_Relative_Analysis.png');
saveas(fig, 'Individual_Treatments_Relative_Analysis.fig');
saveas(fig, 'Individual_Treatments_Relative_Analysis.svg');

%% 

% Create figure for individual treatment means and standard deviations
fig = figure('Position', [100, 100, 1000, 600]);
cmap = colormap(cool(numFiles));


% Define xAxis for plotting
xAxis = timePoints(xMinlimit:xMaxlimit);

% Hold on for multiple plots
hold on

% Plot each treatment individually with its own mean and standard deviation
for i = 1:numFiles
    % Get the color for this treatment
    treatmentColor = cmap(i,:);
    
    % Use actual mean values
    mean_values = combined_mean_GradIntmeanTP(xMinlimit:xMaxlimit, i);
    std_values = combined_std_GradIntmeanTP(xMinlimit:xMaxlimit, i);
    
    % Calculate curves for shading for this treatment
    curve1 = mean_values + std_values;
    curve2 = mean_values - std_values;
    
    % Create shaded area for std dev for this treatment
    try
        % Use the same color for both the outline and fill, varying the alpha
        shade(xAxis, curve1, '--', 'Color', treatmentColor, ...
              xAxis, curve2, '--', 'Color', treatmentColor, ...
              'FillType', [1 2;2 1], 'FillAlpha', 0.2, 'FillColor', treatmentColor);
    catch
        % Alternative if shade function is unavailable
        x2 = [xAxis; flipud(xAxis)];
        inBetween = [curve1; flipud(curve2)];
        h = fill(x2, inBetween, treatmentColor, 'FaceAlpha', 0.2);
        set(h, 'EdgeColor', treatmentColor);
    end
    
    % Plot mean line for this treatment
    plot(xAxis, mean_values, 'Color', treatmentColor, 'LineWidth', 2);
    
    % Plot maxGradient marker for this treatment
    plot(combined_maxGradIntmeanTP(i), max(curve1)+0.1, 'v', ...
         'Color', treatmentColor, 'LineWidth', 1.5, 'MarkerSize', 8);
    
    % Add vertical line at maxGradient for this treatment
    xline(combined_maxGradIntmeanTP(i), '--', ...
          'Color', treatmentColor, 'LineWidth', 1);
end

% Add labels and title
xlabel('Time [h]');
ylabel('Mean Intensity [a.u.]');
title('Individual Treatment Mean Intensity over Time');

% Add legend with file labels
legend(x_labels, 'Location', 'eastoutside');

% Finalize plot
hold off

% Save the figure in multiple formats
saveas(fig, 'Individual_Treatments_Mean_Intensity_Analysis.png');
saveas(fig, 'Individual_Treatments_Mean_Intensity_Analysis.fig');
saveas(fig, 'Individual_Treatments_Mean_Intensity_Analysis.svg');

%% 


% Create separate figures for each file's IntmeanTPCor data
for i = 1:numFiles
    % Get the current file's data
    current_data = data_collection(i);
    numCols = current_data.num_columns;
    


    % Create figure
    fig_regions = figure('Position', [150, 150, 1000, 800]);
    sgtitle(['Regions Data for ' x_labels{i}]);
    
    % Calculate subplot grid size
    if numCols <= 3
        nRows = 1;
        nCols = numCols;
    elseif numCols <= 6
        nRows = 2;
        nCols = ceil(numCols/2);
    elseif numCols <= 12
        nRows = 3;
        nCols = ceil(numCols/3);
    else
        nRows = 4;
        nCols = ceil(numCols/4);
    end
    
    % Plot each column in IntmeanTPCor
    for col = 1:numCols
        subplot(nRows, nCols, col);
        hold on
        
        % Plot the data
        plot(xAxis, current_data.IntmeanTPCor(xMinlimit:xMaxlimit, col), 'b', 'LineWidth', 1.5);
        
        % Add vertical line at maxGradient
        xline(current_data.maxGradIntmeanTP, '--r', 'LineWidth', 1);
        plot(combined_secmaxTP(i),max(curve1)+1,'r*',MarkerSize=10)

        
        % Add labels
        xlabel('Time [h]');
        ylabel('Intensity [a.u.]');
        title(['Region ' num2str(col)]);
        hold off
    end
    
    % Save the figure
    saveas(fig_regions, ['Regions_' x_labels{i} '.png']);
    saveas(fig_regions, ['Regions_' x_labels{i} '.fig']);
    saveas(fig_regions, ['Regions_' x_labels{i} '.svg']);
end
%% 

% Create a composite figure that shows metrics with standard deviation for each treatment
fig_metrics = figure('Position', [200, 200, 900, 600]);
% Setup for a 2x2 subplot grid for different metrics
subplot(2, 2, 1);
hold on
for i = 1:numFiles
    % Get the color for this treatment
    treatmentColor = cmap(i,:);
    
    % For circularity
    mean_values = data_collection(i).mean_circularity(xMinlimit:xMaxlimit);
    std_values = data_collection(i).std_circularity(xMinlimit:xMaxlimit);
    
    % Calculate curves for shading
    curve1 = mean_values + std_values;
    curve2 = mean_values - std_values;
    
    % Create shaded area for std dev
    try
        shade(xAxis, curve1, '--', 'Color', treatmentColor, xAxis, curve2, '--', 'Color', treatmentColor, ...
            'FillType', [1 2;2 1], 'FillAlpha', 0.2, 'FillColor', treatmentColor);
    catch
        x2 = [xAxis; flipud(xAxis)];
        inBetween = [curve1; flipud(curve2)];
        h = fill(x2, inBetween, treatmentColor, 'FaceAlpha', 0.2);
        set(h, 'EdgeColor', treatmentColor);
    end
    
    % Plot mean line
    plot(xAxis, mean_values, 'Color', treatmentColor, 'LineWidth', 1.5);
end
xlabel('Time [h]');
ylabel('Mean Circularity');
title('Circularity over Time');
legend(x_labels, 'Location', 'best');
hold off

subplot(2, 2, 2);
hold on
for i = 1:numFiles
    % Get the color for this treatment
    treatmentColor = cmap(i,:);
    
    % For area
    mean_values = data_collection(i).mean_area(xMinlimit:xMaxlimit);
    std_values = data_collection(i).std_area(xMinlimit:xMaxlimit);
    
    % Calculate curves for shading
    curve1 = mean_values + std_values;
    curve2 = mean_values - std_values;
    
    % Create shaded area for std dev
    try
        shade(xAxis, curve1, '--', 'Color', treatmentColor, xAxis, curve2, '--', 'Color', treatmentColor, ...
            'FillType', [1 2;2 1], 'FillAlpha', 0.2, 'FillColor', treatmentColor);
    catch
        x2 = [xAxis; flipud(xAxis)];
        inBetween = [curve1; flipud(curve2)];
        h = fill(x2, inBetween, treatmentColor, 'FaceAlpha', 0.2);
        set(h, 'EdgeColor', treatmentColor);
    end
    
    % Plot mean line
    plot(xAxis, mean_values, 'Color', treatmentColor, 'LineWidth', 1.5);
end
xlabel('Time [h]');
ylabel('Mean Area');
title('Area over Time');
hold off

subplot(2, 2, 3);
hold on
for i = 1:numFiles
    % Get the color for this treatment
    treatmentColor = cmap(i,:);
    
    % For eccentricity
    mean_values = data_collection(i).mean_eccentricity_Int(xMinlimit:xMaxlimit);
    std_values = data_collection(i).std_eccentricity_Int(xMinlimit:xMaxlimit);
    
    % Calculate curves for shading
    curve1 = mean_values + std_values;
    curve2 = mean_values - std_values;
    
    % Create shaded area for std dev
    try
        shade(xAxis, curve1, '--', 'Color', treatmentColor, xAxis, curve2, '--', 'Color', treatmentColor, ...
            'FillType', [1 2;2 1], 'FillAlpha', 0.2, 'FillColor', treatmentColor);
    catch
        x2 = [xAxis; flipud(xAxis)];
        inBetween = [curve1; flipud(curve2)];
        h = fill(x2, inBetween, treatmentColor, 'FaceAlpha', 0.2);
        set(h, 'EdgeColor', treatmentColor);
    end
    
    % Plot mean line
    plot(xAxis, mean_values, 'Color', treatmentColor, 'LineWidth', 1.5);
end
xlabel('Time [h]');
ylabel('Mean Eccentricity');
title('Eccentricity over Time');
hold off

subplot(2, 2, 4);
hold on
for i = 1:numFiles
    % Get the color for this treatment
    treatmentColor = cmap(i,:);
    
    % For intensity std
    mean_values = data_collection(i).mean_Intstd(xMinlimit:xMaxlimit);
    std_values = data_collection(i).std_Intstd(xMinlimit:xMaxlimit);
    
    % Calculate curves for shading
    curve1 = mean_values + std_values;
    curve2 = mean_values - std_values;
    
    % Create shaded area for std dev
    try
        shade(xAxis, curve1, '--', 'Color', treatmentColor, xAxis, curve2, '--', 'Color', treatmentColor, ...
            'FillType', [1 2;2 1], 'FillAlpha', 0.2, 'FillColor', treatmentColor);
    catch
        x2 = [xAxis; flipud(xAxis)];
        inBetween = [curve1; flipud(curve2)];
        h = fill(x2, inBetween, treatmentColor, 'FaceAlpha', 0.2);
        set(h, 'EdgeColor', treatmentColor);
    end
    
    % Plot mean line
    plot(xAxis, mean_values, 'Color', treatmentColor, 'LineWidth', 1.5);
end
xlabel('Time [h]');
ylabel('Mean Intensity Std');
title('Intensity Variation over Time');
hold off

% Save the metrics figure
saveas(fig_metrics, 'Combined_Metrics_with_StdDev.png');
saveas(fig_metrics, 'Combined_Metrics_with_StdDev.fig');
saveas(fig_metrics, 'Combined_Metrics_with_StdDev.svg');


%% 
% Create a combined shape metrics figure
fig_shape_metrics = figure('Position', [200, 200, 900, 800]);

% Circularity plot (top-left)
subplot(2, 2, 1);
hold on

% Calculate average and std across all files for circularity
avg_circularity = zeros(length(xAxis), 1);
std_circularity = zeros(length(xAxis), 1);

for t = 1:length(xAxis)
    % Collect values for this time point across all treatments
    circularity_values = zeros(numFiles, 1);
    for i = 1:numFiles
        circularity_values(i) = data_collection(i).mean_circularity(t + xMinlimit - 1);
    end
    avg_circularity(t) = mean(circularity_values);
    std_circularity(t) = std(circularity_values);
end

% Plot mean and std for circularity
curve1 = avg_circularity + std_circularity;
curve2 = avg_circularity - std_circularity;

try
    shade(xAxis, curve1, '--k', xAxis, curve2, '--k', 'FillType', [1 2;2 1], 'FillAlpha', 0.3, 'FillColor', [0.7 0.7 0.7]);
catch
    x2 = [xAxis; flipud(xAxis)];
    inBetween = [curve1; flipud(curve2)];
    h = fill(x2, inBetween, [0.7 0.7 0.7], 'FaceAlpha', 0.5);
    set(h, 'EdgeColor', [0.5 0.5 0.5]);
end

% Plot the mean line
plot(xAxis, avg_circularity, '-', 'Color', [1 0 1], 'LineWidth', 2);

xlabel('Time [h]');
ylabel('Circularity of Mean Intensity');
title('Circularity over Time');
hold off

% Orientation plot (top-right)
subplot(2, 2, 2);
hold on

% Calculate average and std across all files for orientation
avg_orientation = zeros(length(xAxis), 1);
std_orientation = zeros(length(xAxis), 1);

for t = 1:length(xAxis)
    % Collect values for this time point across all treatments
    orientation_values = zeros(numFiles, 1);
    for i = 1:numFiles
        orientation_values(i) = data_collection(i).mean_orientation_Int(t + xMinlimit - 1);
    end
    avg_orientation(t) = mean(orientation_values);
    std_orientation(t) = std(orientation_values);
end

% Plot mean and std for orientation
curve1 = avg_orientation + std_orientation;
curve2 = avg_orientation - std_orientation;

try
    shade(xAxis, curve1, '--k', xAxis, curve2, '--k', 'FillType', [1 2;2 1], 'FillAlpha', 0.3, 'FillColor', [0.7 0.7 0.7]);
catch
    x2 = [xAxis; flipud(xAxis)];
    inBetween = [curve1; flipud(curve2)];
    h = fill(x2, inBetween, [0.7 0.7 0.7], 'FaceAlpha', 0.5);
    set(h, 'EdgeColor', [0.5 0.5 0.5]);
end

% Plot the mean line
plot(xAxis, avg_orientation, '-', 'Color', [1 0 1], 'LineWidth', 2);

xlabel('Time [h]');
ylabel('Orientation of Mean Intensity');
title('Orientation over Time');
hold off

% Eccentricity plot (bottom-left)
subplot(2, 2, 3);
hold on

% Calculate average and std across all files for eccentricity
avg_eccentricity = zeros(length(xAxis), 1);
std_eccentricity = zeros(length(xAxis), 1);

for t = 1:length(xAxis)
    % Collect values for this time point across all treatments
    eccentricity_values = zeros(numFiles, 1);
    for i = 1:numFiles
        eccentricity_values(i) = data_collection(i).mean_eccentricity_Int(t + xMinlimit - 1);
    end
    avg_eccentricity(t) = mean(eccentricity_values);
    std_eccentricity(t) = std(eccentricity_values);
end

% Plot mean and std for eccentricity
curve1 = avg_eccentricity + std_eccentricity;
curve2 = avg_eccentricity - std_eccentricity;

try
    shade(xAxis, curve1, '--k', xAxis, curve2, '--k', 'FillType', [1 2;2 1], 'FillAlpha', 0.3, 'FillColor', [0.7 0.7 0.7]);
catch
    x2 = [xAxis; flipud(xAxis)];
    inBetween = [curve1; flipud(curve2)];
    h = fill(x2, inBetween, [0.7 0.7 0.7], 'FaceAlpha', 0.5);
    set(h, 'EdgeColor', [0.5 0.5 0.5]);
end

% Plot the mean line
plot(xAxis, avg_eccentricity, '-', 'Color', [1 0 1], 'LineWidth', 2);

xlabel('Time [h]');
ylabel('Eccentricity of Mean Intensity');
title('Eccentricity over Time');
hold off

% Correlation plot (bottom-right)
subplot(2, 2, 4);
hold on

% Collect all the eccentricity and mean intensity values across all timepoints and files
all_eccentricity = [];
all_intensity = [];

for i = 1:numFiles
    all_eccentricity = [all_eccentricity; data_collection(i).mean_eccentricity_Int(xMinlimit:xMaxlimit)];
    all_intensity = [all_intensity; data_collection(i).mean_IntmeanTP(xMinlimit:xMaxlimit)];
end

% Plot scatter of eccentricity vs intensity
scatter(all_eccentricity, all_intensity, 50, '+', 'MarkerEdgeColor', [1 0 1]);

% Calculate and plot linear regression
coeffs = polyfit(all_eccentricity, all_intensity, 1);
x_fit = linspace(min(all_eccentricity), max(all_eccentricity), 100);
y_fit = polyval(coeffs, x_fit);
plot(x_fit, y_fit, '--k', 'LineWidth', 1.5);

% Calculate correlation coefficient
r = corrcoef(all_eccentricity, all_intensity);
r_value = r(1,2);

% Add correlation coefficient to plot
text(min(all_eccentricity) + 0.1*(max(all_eccentricity)-min(all_eccentricity)), ...
     max(all_intensity) - 0.1*(max(all_intensity)-min(all_intensity)), ...
     ['r = ' num2str(r_value, '%.2f')], 'FontSize', 12);

xlabel('Eccentricity of Mean Intensity');
ylabel('Mean Intensity');
title('Correlation: Eccentricity vs. Intensity');
hold off

% Adjust the figure layout
sgtitle('Combined Shape Metrics Analysis', 'FontSize', 14);

% Save the figure
saveas(fig_shape_metrics, 'Combined_Shape_Metrics.png');
saveas(fig_shape_metrics, 'Combined_Shape_Metrics.fig');
saveas(fig_shape_metrics, 'Combined_Shape_Metrics.svg');

%% % Create a figure showing all treatment groups in each subplot
fig_all_treatments = figure('Position', [200, 200, 900, 800]);
cmap = colormap(cool(numFiles));

% Circularity plot (top-left)
subplot(2, 2, 1);
hold on

% Plot each treatment with its std dev
for i = 1:numFiles
    % Get the color for this treatment
    treatmentColor = cmap(i,:);
    
    % Get data for this treatment
    mean_values = data_collection(i).mean_circularity(xMinlimit:xMaxlimit);
    std_values = data_collection(i).std_circularity(xMinlimit:xMaxlimit);
    
    % Calculate curves for shading
    curve1 = mean_values + std_values;
    curve2 = mean_values - std_values;
    
    % Create shaded area for std dev
    try
        shade(xAxis, curve1, '--', 'Color', treatmentColor, xAxis, curve2, '--', 'Color', treatmentColor, ...
            'FillType', [1 2;2 1], 'FillAlpha', 0.2, 'FillColor', treatmentColor);
    catch
        x2 = [xAxis; flipud(xAxis)];
        inBetween = [curve1; flipud(curve2)];
        h = fill(x2, inBetween, treatmentColor, 'FaceAlpha', 0.2);
        set(h, 'EdgeColor', treatmentColor);
    end
    
    % Plot mean line
    plot(xAxis, mean_values, 'Color', treatmentColor, 'LineWidth', 1.5);
end

xlabel('Time [h]');
ylabel('Circularity of Mean Intensity');
title('Circularity over Time');
hold off

% Orientation plot (top-right)
subplot(2, 2, 2);
hold on

% Plot each treatment with its std dev
for i = 1:numFiles
    % Get the color for this treatment
    treatmentColor = cmap(i,:);
    
    % Get data for this treatment
    mean_values = data_collection(i).mean_orientation_Int(xMinlimit:xMaxlimit);
    std_values = data_collection(i).std_orientation_Int(xMinlimit:xMaxlimit);
    
    % Calculate curves for shading
    curve1 = mean_values + std_values;
    curve2 = mean_values - std_values;
    
    % Create shaded area for std dev
    try
        shade(xAxis, curve1, '--', 'Color', treatmentColor, xAxis, curve2, '--', 'Color', treatmentColor, ...
            'FillType', [1 2;2 1], 'FillAlpha', 0.2, 'FillColor', treatmentColor);
    catch
        x2 = [xAxis; flipud(xAxis)];
        inBetween = [curve1; flipud(curve2)];
        h = fill(x2, inBetween, treatmentColor, 'FaceAlpha', 0.2);
        set(h, 'EdgeColor', treatmentColor);
    end
    
    % Plot mean line
    plot(xAxis, mean_values, 'Color', treatmentColor, 'LineWidth', 1.5);
end

xlabel('Time [h]');
ylabel('Orientation of Mean Intensity');
title('Orientation over Time');
hold off

% Eccentricity plot (bottom-left)
subplot(2, 2, 3);
hold on

% Plot each treatment with its std dev
for i = 1:numFiles
    % Get the color for this treatment
    treatmentColor = cmap(i,:);
    
    % Get data for this treatment
    mean_values = data_collection(i).mean_eccentricity_Int(xMinlimit:xMaxlimit);
    std_values = data_collection(i).std_eccentricity_Int(xMinlimit:xMaxlimit);
    
    % Calculate curves for shading
    curve1 = mean_values + std_values;
    curve2 = mean_values - std_values;
    
    % Create shaded area for std dev
    try
        shade(xAxis, curve1, '--', 'Color', treatmentColor, xAxis, curve2, '--', 'Color', treatmentColor, ...
            'FillType', [1 2;2 1], 'FillAlpha', 0.2, 'FillColor', treatmentColor);
    catch
        x2 = [xAxis; flipud(xAxis)];
        inBetween = [curve1; flipud(curve2)];
        h = fill(x2, inBetween, treatmentColor, 'FaceAlpha', 0.2);
        set(h, 'EdgeColor', treatmentColor);
    end
    
    % Plot mean line
    plot(xAxis, mean_values, 'Color', treatmentColor, 'LineWidth', 1.5);
end

xlabel('Time [h]');
ylabel('Eccentricity of Mean Intensity');
title('Eccentricity over Time');
hold off

% Area plot (bottom-right)
subplot(2, 2, 4);
hold on

% Plot each treatment with its std dev
for i = 1:numFiles
    % Get the color for this treatment
    treatmentColor = cmap(i,:);
    
    % Get data for this treatment
    mean_values = data_collection(i).mean_area(xMinlimit:xMaxlimit);
    std_values = data_collection(i).std_area(xMinlimit:xMaxlimit);
    
    % Calculate curves for shading
    curve1 = mean_values + std_values;
    curve2 = mean_values - std_values;
    
    % Create shaded area for std dev
    try
        shade(xAxis, curve1, '--', 'Color', treatmentColor, xAxis, curve2, '--', 'Color', treatmentColor, ...
            'FillType', [1 2;2 1], 'FillAlpha', 0.2, 'FillColor', treatmentColor);
    catch
        x2 = [xAxis; flipud(xAxis)];
        inBetween = [curve1; flipud(curve2)];
        h = fill(x2, inBetween, treatmentColor, 'FaceAlpha', 0.2);
        set(h, 'EdgeColor', treatmentColor);
    end
    
    % Plot mean line
    plot(xAxis, mean_values, 'Color', treatmentColor, 'LineWidth', 1.5);
end

xlabel('Time [h]');
ylabel('Area');
title('Area over Time');
hold off

% Add a common legend for all subplots
% Create a new subplot for the legend
subplot(2, 2, 4);
h = zeros(numFiles, 1);
for i = 1:numFiles
    h(i) = plot(NaN, NaN, 'Color', cmap(i,:), 'LineWidth', 2);
    hold on;
end
legend(h, x_labels, 'Location', 'best');

% Adjust the figure layout
sgtitle('Shape Metrics by Treatment Group', 'FontSize', 14);

% Save the figure
saveas(fig_all_treatments, 'Shape_Metrics_By_Treatment.png');
saveas(fig_all_treatments, 'Shape_Metrics_By_Treatment.fig');
saveas(fig_all_treatments, 'Shape_Metrics_By_Treatment.svg');


%% 

% Save the combined data
save('Combined_Data.mat', 'data_collection', 'avg_mean_IntmeanTP', 'avg_std_IntmeanTP', 'timePoints', 'mean_maxGradIntmeanTP', 'x_labels');