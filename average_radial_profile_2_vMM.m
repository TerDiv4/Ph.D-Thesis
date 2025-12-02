% Find the average radial profile of an image from a center location specified by the user.
% Using accumarray would be a faster method though.

clc;    % Clear the command window.
close all;  % Close all figures (except those of imtool.)
clear;  % Erase all existing variables. Or clearvars if you want.
workspace;  % Make sure the workspace panel is showing.
format long g;
format compact;
fontSize = 20;

%===============================================================================
% Get the name of the demo image the user wants to use.
% Let's let the user select from a list of all the demo images that ship with the Image Processing Toolbox.
%Set initial directroy
inFold = 'E:\\My UCSB\\Streichan Lab\\Images';
folder = uigetdir(inFold, "Select Folder"); %Ask user for input folder
cd(folder); %Change directory
% Determine where demo folder is (works with all versions).
% Demo images have extensions of TIF, PNG, and JPG.  Get a list of all of them.
imageFiles = [dir(fullfile(folder,'*.TIF')); dir(fullfile(folder,'*.PNG')); dir(fullfile(folder,'*.jpg'))];
for k = 1 : length(imageFiles)
% 	fprintf('%d: %s\n', k, files(k).name);
	[~, baseFileName, extension] = fileparts(imageFiles(k).name);
	ca{k} = baseFileName;
end
% celldisp(ca);
button = menu('Use which gray scale demo image?', ca); % Display all image file names in a popup menu.
% Get the base filename.
baseFileName = imageFiles(button).name; % Assign the one on the button that they clicked on.
% Get the full filename, with path prepended.
fullFileName = fullfile(folder, baseFileName);

grayImage = imread(fullFileName);
% Get the dimensions of the image.  
% numberOfColorBands should be = 1.
[rows, columns, numberOfColorChannels] = size(grayImage);
if numberOfColorChannels > 1
	% It's not really gray scale like we expected - it's color.
	grayImage = rgb2gray(grayImage); % Convert to color.
end
% Display the original image.
subplot(2, 2, 1);
imshow(grayImage, []);
axis on;

title('Original Image', 'FontSize', fontSize);
% Set up figure properties:
% Enlarge figure to full screen.
set(gcf, 'Units', 'Normalized', 'OuterPosition', [0 0 1 1]);
% Get rid of tool bar and pulldown menus that are along top of figure.
set(gcf, 'Toolbar', 'none', 'Menu', 'none');
% Give a name to the title bar.
set(gcf, 'Name', 'Demo by ImageAnalyst', 'NumberTitle', 'Off') 
drawnow;

% Locate the center
promptMessage = sprintf('Click at the center (where you want the radial profile to start)');
titleBarCaption = 'Continue?';
buttonText = questdlg(promptMessage, titleBarCaption, 'OK', 'Quit', 'OK');
if strcmpi(buttonText, 'Quit')
	return;
end
[x,y] = ginput(1);

% Find out what the max distance will be by computing the distance to each corner.
distanceToUL = sqrt((1-y)^2 + (1-x)^2)
distanceToUR = sqrt((1-y)^2 + (columns-x)^2)
distanceToLL = sqrt((rows-y)^2 + (1-x)^2)
distanceToLR= sqrt((rows-y)^2 + (columns-x)^2)
maxDistance = ceil(max([distanceToUL, distanceToUR, distanceToLL, distanceToLR]))

% Make another display and put a cross at the center and concentric circles around it.
% Display the original image.
subplot(2, 2, 2);
imshow(grayImage, []);
axis on;
title('With circles along radius gridlines from plot below', 'FontSize', fontSize);
hold on;
line([x, x], [1, rows], 'Color', 'r', 'LineWidth', 2);
line([1, columns], [y, y], 'Color', 'r', 'LineWidth', 2);

% Let's compute and display the histogram.  Just for fun - it's not necessary though.
[pixelCount, grayLevels] = imhist(grayImage);
subplot(2, 2, 3); 
bar(grayLevels, pixelCount);
grid on;
title('Histogram of Original Image', 'FontSize', fontSize);
xlim([0 grayLevels(end)]); % Scale x axis manually.
drawnow; % Force it to paint the screen.

% Allocate an array for the profile
profileSums = zeros(1, maxDistance);
profileCounts = zeros(1, maxDistance);
% Scan the original image getting gray level, and scan edtImage getting distance.
% Then add those values to the profile.
for column = 1 : columns
	for row = 1 : rows
		thisDistance = round(sqrt((row-y)^2 + (column-x)^2));
		if thisDistance <= 0
			continue;
		end
		profileSums(thisDistance) = profileSums(thisDistance) + double(grayImage(row, column));
		profileCounts(thisDistance) = profileCounts(thisDistance) + 1;
	end
end
% Divide the sums by the counts at each distance to get the average profile
averageRadialProfile = profileSums ./ profileCounts;
% Plot it.
subplot(2, 2, 4); 
plot(1:length(averageRadialProfile), averageRadialProfile, 'b-', 'LineWidth', 3);
grid on;
title('Average Radial Profile', 'FontSize', fontSize);
xlabel('Distance from center', 'FontSize', fontSize);
ylabel('Average Gray Level', 'FontSize', fontSize);

% We want to have the circles over the image be at the same distances as the grid lines along the x axis.
% Get the tick marks along the x axis
ax = gca;
xTickNumbers = ax.XTick;
xTickNumbers(xTickNumbers == 0) = [];  % Zero is probably in there, so get rid of it.
radii = xTickNumbers;
centers = repmat([x, y], length(radii), 1);
subplot(2, 2, 2);  % Switch to upper right image.
hold on;
viscircles(centers,radii); % Plot the circles over the image.

