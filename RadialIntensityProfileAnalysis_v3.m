%% Preamble
clearvars;
close all;

% Set initial directroy
inFold = 'E:\\My UCSB\\Streichan Lab\\Images';
dataFolder = uigetdir(inFold, "Select Data folder"); %Ask user for input folder


%  Use the attached 'choose_binary'-function to choose the color output of
%  the output figures
figColorChoice = choose_binary('Set background color for output figures','Black','White');
if figColorChoice == 1
    % Set figure color for output
figColor = 'black';
figColorOp = 'white';
elseif figColorChoice == 0
    figColor = 'white';
figColorOp = 'black';
end

% Get a list of all the data.mat files in the directory
dataFiles = dir(fullfile(dataFolder, '*.mat'));
% Load the first .mat file for number of timePoints and bin size
data = load(fullfile(dataFolder, dataFiles(1).name));
timePoints = data.timePoints;
num_bins = data.num_bins;

% Initialize arrays to store the variables for each position
maxPositions = length(timePoints);  % Set the maximum possible number of positions
area = NaN(maxPositions, length(dataFiles));
circularity = NaN(maxPositions, length(dataFiles));
orientation = NaN(maxPositions, length(dataFiles));
% eccentricity = NaN(maxPositions, length(dataFiles));
IntmeanTPCor = NaN(maxPositions, length(dataFiles));
Intstd = NaN(maxPositions, length(dataFiles));
GradIntmeanTP = NaN(maxPositions, length(dataFiles));
circularity_Int = NaN(maxPositions, length(dataFiles));
orientation_Int = NaN(maxPositions, length(dataFiles));
eccentricity_Int = NaN(maxPositions, length(dataFiles));

% Initialize a cell array to store raw intensity mean data
intensity_mean = {1, length(dataFiles)};

% Initialize a cell array to store the legend entries
legendEntries = {1, length(dataFiles)};


% Loop through each data file
for i = 1:length(dataFiles)
    % Load the data from the file
    data = load(fullfile(dataFolder, dataFiles(i).name));
    
    % Check if the variables exist in the loaded data
    if ~isfield(data, 'circularity') || ~isfield(data, 'orientation') ...
            || ~isfield(data, 'IntmeanTPCor') || ~isfield(data, 'Intstd')...
            || ~isfield(data, 'area') || ~isfield(data, 'GradIntmeanTP')...
            || ~isfield(data, 'circularity_Int') || ~isfield(data, 'orientation_Int')...
            || ~isfield(data, 'eccentricity_Int') || ~isfield(data, 'intensity_mean')...
%             || ~isfield(data, 'eccentricity')
        error('One or more expected variables not found in file %s', dataFiles(i).name);
    end

    % Get the number of time points  in the current data
    numPositions = size(circularity, 1);
    
    % Append the variables for this position to the arrays
    area(1:numPositions, i) = data.area;
    circularity(1:numPositions, i) = data.circularity;
    orientation(1:numPositions, i) = data.orientation;
%     eccentricity(1:numPositions, i) = data.eccentricity;
    IntmeanTPCor(1:numPositions, i) = data.IntmeanTPCor;
    Intstd(1:numPositions, i) = data.Intstd;
    GradIntmeanTP(1:numPositions, i) = data.GradIntmeanTP;
    circularity_Int(1:numPositions, i) = data.circularity_Int;
    orientation_Int(1:numPositions, i) = data.orientation_Int;
    eccentricity_Int(1:numPositions, i) = data.eccentricity_Int;
    
    intensity_mean{1,i} = data.intensity_mean;

    % Extract the file name without the '_data.mat' extension
    fileName = erase(dataFiles(i).name, '_data.mat');
    
    % Extract the common part of the file names to use for legend entries
    parts = strsplit(fileName, '_');
    legendEntry = strcat(parts{1},parts{2},parts{4}); % adjust as needed
    legendEntries{i} = legendEntry;

end

% Compute the mean and standard deviation of each variable
mean_area = mean(area,2);
std_area = std(area,0,2);

mean_circularity = mean(circularity,2);
std_circularity = std(circularity,0,2);

mean_orientation = mean(orientation,2);
std_orientation = std(orientation,0,2);


% mean_eccentricity = mean(eccentricity,2);
% std_eccentricity = std(eccentricity,0,2);

mean_IntmeanTP = mean(IntmeanTPCor,2);
std_IntmeanTP = std(IntmeanTPCor,0,2);

mean_Inststd = mean(Intstd,2);
std_Inststd = std(Intstd,0,2);

mean_GradIntmeanTP = mean(GradIntmeanTP,2);
std_GradIntmeanTP = std(GradIntmeanTP,0,2);

mean_circularity_Int = mean(circularity_Int,2);
std_circularity_Int = std(circularity_Int,0,2);

mean_orientation_Int = mean(orientation_Int,2);
std_orientation_Int = std(orientation_Int,0,2);

mean_eccentricity_Int = mean(eccentricity_Int,2);
std_eccentricity_Int = std(eccentricity_Int,0,2);
%% 

%!!! Important set number of timepoints that you want to plot !!!
xMaxlimit = 31;
xMinlimit = 2;

% Analyse Gradient data to find time of greatest change in intensity
[maxValAll, maxIndAll] = findpeaks(mean_GradIntmeanTP(xMinlimit:xMaxlimit)); % Find peaks

% Find the absolute maximum value within specified limits
[maxVal, maxInd] = max(mean_GradIntmeanTP(xMinlimit:xMaxlimit));

% Check if greatest change is significant aka 2 or 3 STD away from mean
meanMaxValAll = mean(maxValAll);
stdMaxValAll = std(maxValAll);

% Sort the peaks in descending order (based only on their values)
[sortmaxValAll, sortedIndices] = sort(maxValAll, 'descend');

secmaxID = sortedIndices(2);
% Initialize variables for max and second max time points
maxGradIntmeanTP = NaN;
secmaxTP = NaN;

% Check significance of the highest peak
if length(sortmaxValAll) >= 1 && sortmaxValAll(1) > (meanMaxValAll + 2 * stdMaxValAll)
    % Highest peak is significant
    maxInd = find(mean_GradIntmeanTP(xMinlimit:xMaxlimit) == sortmaxValAll(1));
    maxGradIntmeanTP = timePoints(maxInd + xMinlimit - 1);
    
    % Check significance of the second peak
    if length(sortmaxValAll) >= 2
        % If second peak exists
        secmaxVal = sortmaxValAll(2);
        secmaxID = sortedIndices(2);
        
        % Check if second peak is also significant
        if secmaxVal > (meanMaxValAll + 2 * stdMaxValAll)
            secmaxTP = timePoints(maxIndAll(secmaxID));
        else
            fprintf('Second peak is not statistically significant\n');
        end
    end
else
    % Not significantly different from other peaks
    maxInd = 1;
    fprintf('Maximum gradient is not statistically significant\n');
end

% Final correction for max time point indexing
if ~isnan(maxGradIntmeanTP)
    maxGradIntmeanTP = timePoints(maxInd + xMinlimit - 1);
end
%% % Initialize arrays to store individual peak information
individualMaxGradIntmeanTP = NaN(1, length(dataFiles));
individualSecMaxGradIntmeanTP = NaN(1, length(dataFiles));

% Initialize arrays to store peak details for each data file
individualMaxValAll = cell(1, length(dataFiles));
individualMaxIndAll = cell(1, length(dataFiles));

% Loop through each data file to find peaks
for i = 1:length(dataFiles)
    % Extract the current file's GradIntmeanTP data
    currentGradIntmeanTP = GradIntmeanTP(xMinlimit:xMaxlimit, i);
    
    % Find peaks for this specific data file
    [maxValAll, maxIndAll] = findpeaks(currentGradIntmeanTP);
    
    % Store peak information for this file
    individualMaxValAll{i} = maxValAll;
    individualMaxIndAll{i} = maxIndAll;
    
    % Find the absolute maximum value
    [maxVal, maxInd] = max(currentGradIntmeanTP);
    
    % Calculate mean and standard deviation of peaks for this file
    if ~isempty(maxValAll)
        meanMaxValAll = mean(maxValAll);
        stdMaxValAll = std(maxValAll);
        
        % Significance check
        if maxVal > (meanMaxValAll + 2 * stdMaxValAll)
            % Get the time point of maximum gradient change
            individualMaxGradIntmeanTP(i) = timePoints(maxInd + xMinlimit - 1);
            
            % Sort peaks in descending order
            [sortmaxValAll, sortedIndices] = sort(maxValAll, 'descend');
            
            % Check if there's a second peak
            if length(sortmaxValAll) >= 2
                % Get the second-highest peak's time point
                secmaxID = sortedIndices(2);
                individualSecMaxGradIntmeanTP(i) = timePoints(maxIndAll(secmaxID) + xMinlimit - 1);
            else
                individualSecMaxGradIntmeanTP(i) = NaN;
            end
        else
            % Not significantly different
            individualMaxGradIntmeanTP(i) = NaN;
            individualSecMaxGradIntmeanTP(i) = NaN;
            fprintf('Maximum gradient for file %s is not statistically significant\n', dataFiles(i).name);
        end
    else
        % No peaks found
        individualMaxGradIntmeanTP(i) = NaN;
        individualSecMaxGradIntmeanTP(i) = NaN;
        fprintf('No peaks found for file %s\n', dataFiles(i).name);
    end
end

%% 

% Define edges of intensity measurements
bin_edges = linspace(-180, 180, num_bins+1);
bin_centers = bin_edges(1:end-1) + diff(bin_edges)/2;



%% 

% Plot the distribution of each variable
fig1 = figure;
subplot(2,2,1);
histogram(circularity);
xlabel('Circularity');
ylabel('Frequency');

subplot(2,2,2);
histogram(orientation);
xlabel('Orientation');
ylabel('Frequency');

subplot(2,2,3);
histogram(area);
xlabel('Area');
ylabel('Frequency');

subplot(2,2,4);
histogram(Intstd);
xlabel('Intstd');
ylabel('Frequency');

% Plot the results

curve1 = mean_circularity(xMinlimit:xMaxlimit) + std_circularity(xMinlimit:xMaxlimit);
curve2 = mean_circularity(xMinlimit:xMaxlimit) - std_circularity(xMinlimit:xMaxlimit);
xAxis = timePoints(xMinlimit:xMaxlimit);

fig2 = figure;
subplot(2,2,1);
hold on
shade(xAxis,curve1 ,'--k',xAxis,curve2,'--k','FillType',[1 2;2 1],'FillAlpha',0.3,'FillColor','k');
plot(xAxis,mean_circularity(xMinlimit:xMaxlimit),'-m');
xlabel('Time [h]');
ylabel('Circularity');
% legend(legendEntries);
hold off

curve1 = mean_orientation(xMinlimit:xMaxlimit) + std_orientation(xMinlimit:xMaxlimit);
curve2 = mean_orientation(xMinlimit:xMaxlimit) - std_orientation(xMinlimit:xMaxlimit);

subplot(2,2,2);
hold on
shade(xAxis,curve1 ,'--k',xAxis,curve2,'--k','FillType',[1 2;2 1],'FillAlpha',0.3,'FillColor','k');
plot(xAxis,mean_orientation(xMinlimit:xMaxlimit),'-m');
xlabel('Time [h]');
ylabel('Orientation');
% legend(legendEntries);
hold off

curve1 = mean_IntmeanTP(xMinlimit:xMaxlimit) + std_IntmeanTP(xMinlimit:xMaxlimit);
curve2 = mean_IntmeanTP(xMinlimit:xMaxlimit) - std_IntmeanTP(xMinlimit:xMaxlimit);

subplot(2,2,3);
hold on
shade(xAxis,curve1 ,'--k',xAxis,curve2,'--k','FillType',[1 2;2 1],'FillAlpha',0.3,'FillColor','k');
plot(xAxis,mean_IntmeanTP(xMinlimit:xMaxlimit),'-m');
xlabel('Time [h]');
ylabel('IntmeanTP');
% legend(legendEntries);
hold off

curve1 = mean_area(xMinlimit:xMaxlimit) + std_area(xMinlimit:xMaxlimit);
curve2 = mean_area(xMinlimit:xMaxlimit) - std_area(xMinlimit:xMaxlimit);

subplot(2,2,4);
hold on
shade(xAxis,curve1 ,'--k',xAxis,curve2,'--k','FillType',[1 2;2 1],'FillAlpha',0.3,'FillColor','k');
plot(xAxis,mean_area(xMinlimit:xMaxlimit),'-m');
xlabel('Time [h]');
ylabel('Mask area');
% legend(legendEntries);
hold off

% 
%% 
% Create color map
cmap = colormap(cool(length(dataFiles)));

% Create figure
fig3 = figure('Position', [100, 100, 1000, 800]);

% Intensity Mean Subplot
subplot(2,1,1);
hold on

% Shade area for mean +/- standard deviation
curve1 = mean_IntmeanTP(xMinlimit:xMaxlimit) + std_IntmeanTP(xMinlimit:xMaxlimit);
curve2 = mean_IntmeanTP(xMinlimit:xMaxlimit) - std_IntmeanTP(xMinlimit:xMaxlimit);
xAxis = timePoints(xMinlimit:xMaxlimit);

% Plot shaded area and mean line
shade(xAxis, curve1, '--k', xAxis, curve2, '--k', 'FillType', [1 2;2 1], 'FillAlpha', 0.3, 'FillColor', 'k');
plot(xAxis, mean_IntmeanTP(xMinlimit:xMaxlimit), '-k', 'LineWidth', 2);

% Plot overall maximum points
plot(maxGradIntmeanTP, max(curve1)+2, 'vr', 'LineWidth', 2, 'MarkerSize', 10);
plot(secmaxTP, max(curve1)+2, 'r*', 'MarkerSize', 10);

% Plot individual lines and their max points
for i = 1:length(dataFiles)
    % Plot individual line
    h = plot(xAxis, IntmeanTPCor(xMinlimit:xMaxlimit, i), 'Color', cmap(i,:), 'LineWidth', 1.5);
    
    % Check if max gradient time point exists for this file
    if ~isnan(individualMaxGradIntmeanTP(i))
        % Find the index of the max point
        maxIdx = find(timePoints == individualMaxGradIntmeanTP(i));
        
        % Plot max point with same color as line
        plot(individualMaxGradIntmeanTP(i), IntmeanTPCor(maxIdx, i), 'o', 'Color', cmap(i,:), 'MarkerSize', 8, 'LineWidth', 2);
        
        % Annotate max point with color-coded text
        text(individualMaxGradIntmeanTP(i), IntmeanTPCor(maxIdx, i), ...
            sprintf(' Max: %.2f', IntmeanTPCor(maxIdx, i)), ...
            'Color', cmap(i,:), 'VerticalAlignment', 'bottom');
    end
    
    % Check if second max gradient time point exists for this file
    if ~isnan(individualSecMaxGradIntmeanTP(i))
        % Find the index of the second max point
        secMaxIdx = find(timePoints == individualSecMaxGradIntmeanTP(i));
        
        % Plot second max point with same color as line
        plot(individualSecMaxGradIntmeanTP(i), IntmeanTPCor(secMaxIdx, i), '*', 'Color', cmap(i,:), 'MarkerSize', 8, 'LineWidth', 2);
        
        % Annotate second max point with color-coded text
        text(individualSecMaxGradIntmeanTP(i), IntmeanTPCor(secMaxIdx, i), ...
            sprintf(' 2nd Max: %.2f', IntmeanTPCor(secMaxIdx, i)), ...
            'Color', cmap(i,:), 'VerticalAlignment', 'top');
    end
end

% Add vertical line for overall max point
xline(maxGradIntmeanTP, '--r', 'LineWidth', 1);

xlabel('Time [h]');
ylabel('Mean Intensity [a.u.]');
title('Individual Intensity Mean Traces');
hold off

% Gradient of Mean Intensity Subplot
subplot(2,1,2);
hold on

% Shade area for mean +/- standard deviation
curve1 = mean_GradIntmeanTP(xMinlimit:xMaxlimit) + std_GradIntmeanTP(xMinlimit:xMaxlimit);
curve2 = mean_GradIntmeanTP(xMinlimit:xMaxlimit) - std_GradIntmeanTP(xMinlimit:xMaxlimit);

% Plot shaded area and mean line
shade(xAxis, curve1, '--k', xAxis, curve2, '--k', 'FillType', [1 2;2 1], 'FillAlpha', 0.3, 'FillColor', 'k');
plot(xAxis, mean_GradIntmeanTP(xMinlimit:xMaxlimit), '-k', 'LineWidth', 2);

% Plot overall maximum points
plot(maxGradIntmeanTP, maxVal+std_GradIntmeanTP(maxInd)+.5, 'vr', 'LineWidth', 2, 'MarkerSize', 10);
plot(secmaxTP, maxVal+std_GradIntmeanTP(secmaxID)+.5, 'r*', 'MarkerSize', 10);

% Plot individual lines and their max points for gradient
for i = 1:length(dataFiles)
    % Plot individual line
    plot(xAxis, GradIntmeanTP(xMinlimit:xMaxlimit, i), 'Color', cmap(i,:), 'LineWidth', 1.5);
    
    % Check if max gradient time point exists for this file
    if ~isnan(individualMaxGradIntmeanTP(i))
        % Find the index of the max point
        maxIdx = find(timePoints == individualMaxGradIntmeanTP(i));
        
        % Plot max point with same color as line
        plot(individualMaxGradIntmeanTP(i), GradIntmeanTP(maxIdx, i), 'o', 'Color', cmap(i,:), 'MarkerSize', 8, 'LineWidth', 2);
        
        % Annotate max point with color-coded text
        text(individualMaxGradIntmeanTP(i), GradIntmeanTP(maxIdx, i), ...
            sprintf(' Max: %.2f', GradIntmeanTP(maxIdx, i)), ...
            'Color', cmap(i,:), 'VerticalAlignment', 'bottom');
    end
    
    % Check if second max gradient time point exists for this file
    if ~isnan(individualSecMaxGradIntmeanTP(i))
        % Find the index of the second max point
        secMaxIdx = find(timePoints == individualSecMaxGradIntmeanTP(i));
        
        % Plot second max point with same color as line
        plot(individualSecMaxGradIntmeanTP(i), GradIntmeanTP(secMaxIdx, i), '*', 'Color', cmap(i,:), 'MarkerSize', 8, 'LineWidth', 2);
        
        % Annotate second max point with color-coded text
        text(individualSecMaxGradIntmeanTP(i), GradIntmeanTP(secMaxIdx, i), ...
            sprintf(' 2nd Max: %.2f', GradIntmeanTP(secMaxIdx, i)), ...
            'Color', cmap(i,:), 'VerticalAlignment', 'top');
    end
end

% Add vertical line for overall max point
xline(maxGradIntmeanTP, '--r', 'LineWidth', 1);

xlabel('Time [h]');
ylabel('Gradient of Mean Intensity [a.u.]');
title('Individual Gradient of Mean Intensity Traces');
hold off

% Adjust figure properties
set(fig3, 'Color', 'white');

%% 


fig4 = figure;

curve1 = mean_circularity_Int(xMinlimit:xMaxlimit) + std_circularity_Int(xMinlimit:xMaxlimit);
curve2 = mean_circularity_Int(xMinlimit:xMaxlimit) - std_circularity_Int(xMinlimit:xMaxlimit);
xAxis = timePoints(xMinlimit:xMaxlimit);


subplot(2,2,1);
hold on
shade(xAxis,curve1 ,'--k',xAxis,curve2,'--k','FillType',[1 2;2 1],'FillAlpha',0.3,'FillColor','k');
plot(xAxis,mean_circularity_Int(xMinlimit:xMaxlimit),'-m');
xlabel('Time [h]');
ylabel('Circularity of Mean Intensity');
% legend(legendEntries);
hold off

curve1 = mean_orientation_Int(xMinlimit:xMaxlimit)  + std_orientation_Int(xMinlimit:xMaxlimit);
curve2 = mean_orientation_Int(xMinlimit:xMaxlimit) - std_orientation_Int(xMinlimit:xMaxlimit);

subplot(2,2,2);
hold on
shade(xAxis,curve1 ,'--k',xAxis,curve2,'--k','FillType',[1 2;2 1],'FillAlpha',0.3,'FillColor','k');
plot(xAxis,mean_orientation_Int(xMinlimit:xMaxlimit),'-m');
xlabel('Time [h]');
ylabel('Orientation of Mean Intensity');
% legend(legendEntries);
hold off

curve1 = mean_eccentricity_Int(xMinlimit:xMaxlimit) + std_eccentricity_Int(xMinlimit:xMaxlimit);
curve2 = mean_eccentricity_Int(xMinlimit:xMaxlimit) - std_eccentricity_Int(xMinlimit:xMaxlimit);

subplot(2,2,3);
hold on
shade(xAxis,curve1 ,'--k',xAxis,curve2,'--k','FillType',[1 2;2 1],'FillAlpha',0.3,'FillColor','k');
plot(xAxis,mean_eccentricity_Int(xMinlimit:xMaxlimit),'-m');
xlabel('Time [h]');
ylabel('Eccentricity of Mean Intensity');
% legend(legendEntries);
hold off

subplot(2,2,4);
p = polyfit(mean_eccentricity_Int(xMinlimit:xMaxlimit),mean_IntmeanTP(xMinlimit:xMaxlimit),1);
f = polyval(p,mean_eccentricity_Int(xMinlimit:xMaxlimit));
R = corrcoef(mean_eccentricity_Int(xMinlimit:xMaxlimit),f);
hold on
plot(mean_eccentricity_Int(xMinlimit:xMaxlimit),mean_IntmeanTP(xMinlimit:xMaxlimit),'+m',mean_eccentricity_Int(xMinlimit:xMaxlimit),f,'--k');
xlabel('Eccentricity of Mean Intensity');
ylabel('Mean Intensity');
str=sprintf('r= %1.2f',R(1,2));
T = text(min(get(gca, 'xlim')), max(get(gca, 'ylim')), str); 
set(T, 'fontsize', 12, 'verticalalignment', 'top', 'horizontalalignment', 'left');
hold off
%%  Figure 5 and 6:


% Plot the endtimepoint radial intensity values across all positions
fig5 = figure;
% floor(linspace(1,256,length(dataFiles)
cmap = colormap(cool(length(dataFiles)));
polarplot(bin_centers*pi/180, intensity_mean{1,1}(:,numPositions),'Color',cmap(1,:));
hold on
legend(legendEntries{1,1});
for j=2:length(dataFiles)-1
    polarplot(bin_centers*pi/180, intensity_mean{1,j}(:,numPositions),'Color',cmap(j,:));
end
legend(legendEntries{1,2:end});
hold Off

% Plot radial intensity values of one position (i.e. intensity_mean{1,pos}(...)) across all timepoints
fig6 = figure;
cmap2 = colormap(cool(length(timePoints)));
ax = polaraxes(fig6);
for i=1:length(timePoints)
    hold on
    polarplot(ax,bin_centers*pi/180, intensity_mean{1,3}(:,i),'Color',cmap2(i,:));
    % polarplot(ax,[180,0; 180,0]*pi/180,[0,0; 1,1]*max(intensity_mean{1,1}(:,i)),'--r');
end
hold off
% %% Plot all intensity polar plots 
% max_value = max(cellfun(@(x) max(x(:)), intensity_mean)); % Find the maximum value across all timePoints
% 
% 
% for i = 1:length(timePoints)
%     fig = figure;
%     ax = polaraxes(fig); % Create polar axes in the figure
%     polarplot(ax, bin_centers*pi/180, intensity_mean{1,3}(:,i), 'Color', cmap2(i,:));
%     rlim([0, max_value-2]); % Set the radial axis limits
% end

%% Save Figures

figs = {fig1, fig2, fig3, fig4, fig5, fig6};

for i = 1:length(figs)
    % Adjust the filename and export each figure
    fileName = sprintf('%s\\_%s_%s_fig%d.png', dataFolder, parts{3}, parts{4}, i);
    exportgraphics(figs{i}, fileName, 'BackgroundColor', figColor);
    saveas(figs{i},sprintf('%s\\_%s_%s_fig%d.fig', dataFolder, parts{3}, parts{4},i))
    saveas(figs{i},sprintf('%s\\_%s_%s_fig%d.svg', dataFolder, parts{3}, parts{4},i))
end


% Create a name for the .mat data file
fileNameData = sprintf('%s\\data.mat', dataFolder);

% Save all relevant variables into the .mat file
save(fileNameData,'intensity_mean','GradIntmeanTP','maxGradIntmeanTP', 'IntmeanTPCor', 'Intstd','mean_area', 'std_area', ...
    'mean_circularity','std_circularity', 'mean_circularity_Int', 'std_circularity_Int','mean_eccentricity_Int', 'std_eccentricity_Int', 'mean_GradIntmeanTP', ...
    'std_GradIntmeanTP','mean_Inststd', 'std_Inststd','mean_IntmeanTP', 'std_IntmeanTP', 'mean_orientation',...
    'std_orientation','mean_orientation_Int','std_orientation_Int','timePoints','maxValAll','maxIndAll');

