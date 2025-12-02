%% Preamble
clearvars;
% close all;

inFold = 'E:\\My UCSB\\Streichan Lab\\Images';
[file, path] = uigetfile('.csv', "Select File"); %Ask user for input folder
cd(path); %Change directory
data = xlsread(file);
%%

% set the number of positions
numpos = 6;

x = data(:,1);
xMat = repmat(x,1,numpos);

y = 1:1:numpos;
yMat = repmat(y, numel(x),1);

zMat = data(:,2:numpos+1);

% 
 %% Plot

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
Legend=cell(7,1)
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
Legend=cell(7,1)
 for iter=1:7
%    Legend{count}=strcat( num2str(iter),' h');
   Legend{count}=strcat('Pos ', num2str(iter));
   count = count +1;
 end
legend(Legend);

figure(3)
pos = 1;
fig3 = plot(xMat(timeInt,pos),zMat(timeInt,pos),'-o','MarkerSize', 2)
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
Legend=cell(7,1)
 for iter=1:7
%    Legend{count}=strcat( num2str(iter),' h');
   Legend{count}=strcat('Pos ', num2str(iter));
   count = count +1;
 end
legend(Legend);

%% 
figure;

% Set color map
cmap = cool(numpos);

% Set the peak amplitude threshold
min_peak_prominence_threshold = 50;
% Set the peak distance threshold
min_peak_distance_threshold = 10;

% Initialize matrices to store frequency and amplitude data
freqMat = zeros(1, numpos);
ampMat = zeros(1,numpos);

% Loop over each column
for i = 1:numpos
    ydata = zMat(:,i);
    xdata = xMat(:,i);
    
    % Find peaks
    [pks,locs,w,prom] = findpeaks(ydata, xdata, 'MinPeakProminence', min_peak_prominence_threshold, 'MinPeakDistance', min_peak_distance_threshold);
    
    findpeaks(ydata,xdata);
    text(locs+.02,pks,num2str((1:numel(pks))'));
    
    % Calculate frequency as number of peaks per unit time
    freqMat(i) = numel(pks) / (max(xdata) - min(xdata));
    
    % Store amplitude data
    ampMat(i) = mean(pks);
end

%% 
% Define the imaging intervals (in hours)
% imaging_intervals = 0:4:(4*(numpos-1));
imaging_intervals = 1:1:numpos;

% Set color map
cmap = cool(numpos);

% Plot frequency
figure(6);
hold on;
for i = 1:numpos
    plot(imaging_intervals(i), freqMat(:, i), 'o', 'Color', cmap(i, :), 'MarkerFaceColor', cmap(i, :));
end
% title('Frequency over Imaging Intervals');
title('Frequency of ROI positions')
xlabel('ROI positions');
ylabel('Frequency (Hz)');
xticks(1:1:max(numpos));
hold off;

% Plot amplitude
figure(7);
ampMat(isnan(ampMat)) = 0;
% For each column, plot the amplitudes at the corresponding imaging interval
hold on;
for i = 1:numpos
    plot(imaging_intervals(i), ampMat(:, i), 'o', 'Color', cmap(i, :), 'MarkerFaceColor', cmap(i, :));
end
% title('Amplitude over Imaging Intervals');
title('Amplitude of ROI positions')
xlabel('ROI positions');
ylabel('Amplitude');
xticks(1:1:max(numpos));
hold off;

figure (8);

% Create box plots
subplot(1,2,1);
h = boxplot(freqMat);
hold on;
% Change the color of boxes, whiskers, caps, and outliers to black
set(h,{'linew'},{1}, 'Color', 'k');
% Change the color of the median line to white
set(findobj(gca, 'Tag', 'Median'), 'Color', 'k');
% Overlay with scatter plot
for i = 1:numpos
scatter(ones(size(freqMat)).*(1+(1+rand(size(numpos))-0.5)/10), freqMat(i), 'filled','o','MarkerFaceColor',cmap(i,:), 'jitter', 'on', 'jitterAmount', 0.15);
end
% title('Frequency over Imaging Intervals');
ylabel('Frequency (Hz)');
xticklabels('Average');
hold off

subplot(1,2,2);
h = boxplot(ampMat);
hold on;
% Change the color of boxes, whiskers, caps, and outliers to black
set(h,{'linew'},{1}, 'Color', 'k');
% Change the color of the median line to white
set(findobj(gca, 'Tag', 'Median'), 'Color', 'k');
% Overlay with scatter plot
for i = 1:numpos
scatter(ones(size(ampMat)).*(1+(1+rand(size(numpos))-0.5)/10), ampMat(i), 'filled','o','MarkerFaceColor',cmap(i,:), 'jitter', 'on', 'jitterAmount', 0.15);
end
% title('Amplitude over Imaging Intervals');
ylabel('Amplitude')
xticklabels('Average');
hold off


%% Save Data
figHandles = findall(0,'Type','figure'); 

% Prompt the user to enter a file name
fileName = input('Please enter the file name: ', 's');


for i=1:numel(figHandles)
    fileNameFig = strcat(fileName,"_Fig"+i,".jpg");
    fileNameFig = strcat(path,fileNameFig);
    exportgraphics(figHandles(i),fileNameFig);
end

fileNameData = strcat(fileName,'_Data.mat'); % ads the Data.mat extension 
fileNameData = strcat(path,fileNameData);
save(fileNameData, 'xMat','yMat','zMat','freqMat','ampMat');

%% Load All data files

dataFolder = uigetdir(cd, "Select Data folder"); %Ask user for input folder

% Get a list of all the data.mat files in the directory
dataFiles = dir(fullfile(dataFolder, '*.mat'));
% Extract the folder name without the path
[path, folderName, ~] = fileparts(dataFolder);
path = strcat(path,'\',folderName);


% Initialize an empty cell array to store the data
allData = {};

% Loop over all the data files
for i = 1:length(dataFiles)
    % Load the data from the .mat file
    data = load(fullfile(dataFolder, dataFiles(i).name));
    
    % Store the file name in the first row of the i-th column
    allData{1, i} = dataFiles(i).name;
    
    % Store the data in the subsequent rows of the i-th column
    allData{2, i} = data.xMat;
    allData{3, i} = data.yMat;
    allData{4, i} = data.zMat;
    allData{5, i} = data.freqMat;
    allData{6, i} = data.ampMat;
end
%%  Plot combined data
numpos = 7;

% Define the imaging intervals (in hours)
imaging_intervals = 0:3:(3*(numpos-1));

% Define the colors and line styles
colors = {'r', 'g', 'b', 'c', 'm', 'y', 'k'};  % Red, green, blue, cyan, magenta, yellow, black
lineStyles = {'*-', '*--', '*:', '*-.'};  % Solid, dashed, dotted, dash-dot


% Initialize figures
figure(8);
hold on;
figure(9);
hold on;
% Loop over all the data files
for i = 1:size(allData, 2)
    % Extract the data from the i-th column
    % xMat = allData{2, i};
    % yMat = allData{3, i};
    % zMat = allData{4, i};
    freqMat = allData{5, i};
    ampMat = allData{6, i};

    % Choose the color and line style for this data file
    % color = colors{mod(i-1, length(colors)) + 1};
    color = colors{3+i};
    lineStyle = lineStyles{mod(i-1, length(lineStyles)) + 1};
    
    % Plot frequency
    figure(8);
    plot(imaging_intervals, freqMat(1,1:numpos), [color,lineStyle]);
    
    % Plot amplitude
    figure(9);
    ampMat(isnan(ampMat)) = 0;
    plot(imaging_intervals, ampMat(:,1:numpos), [color,lineStyle]);
    
end

% Add titles and labels to the frequency plot
figure(8);
title('Frequency over Imaging Intervals');
xlabel('Imaging Interval (hours)');
ylabel('Frequency (Hz)');
hold off;
% Add titles and labels to the amplitude plot
figure(9);
title('Amplitude over Imaging Intervals');
xlabel('Imaging Interval (hours)');
ylabel('Amplitude');
hold off;

%% Save Data
figHandles = findall(0,'Type','figure'); 

% Prompt the user to enter a file name
fileName = input('Please enter the file name: ', 's');


for i=1:numel(figHandles)
    fileNameFig = strcat(fileName,"_Fig"+i,".jpg");
    fileNameFig = strcat(path,fileNameFig);
    exportgraphics(figHandles(i),fileNameFig);
end