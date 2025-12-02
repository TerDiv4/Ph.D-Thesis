%% Preamble
clearvars;
close all;

% Set home directroy
inFold = 'E:\\My UCSB\\Streichan Lab\\Images';

% !!!! ADJUST TO YOUR EXPERIMENTAL CONDITIONS BEFORE RUNNING !!!!!
% Set Time resolution of Experiment
num_time_points = 34; % Choose number of time points
Timeinterval = 2; % Choose your time intervals


% Define number of hours based on user manual input
timePoints = 1 : Timeinterval : num_time_points*Timeinterval;

 % Define angular bins basically the spatial resolution of the intensity
 % measurements. Higher numbers will take longer to run.
 num_bins = 100;


 BatchChoice = choose_binary('Do you want to batch process multiple files?','Yes','No');
 if BatchChoice == 1
     BatchProcess = 1;
 else
    BatchProcess = 0;
 end

%  Use the attached 'choose_binary'-function to choose the color output of
%  the output figures
VideoOut = choose_binary('Do you want to generate a video?','Yes','No');
if VideoOut == 1
    VideoMod = 1; 
elseif VideoOut == 0
    VideoMod = 0;
end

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

if BatchProcess == 1
regionstackBatch = choose_file_type_batch(inFold,'Please select the mask file type for batch processing:');
elseif BatchProcess == 0
% Use the attached 'choose_file_type'-function to select the mask files
% either from stack or from image sequence returns the image sequence
region_stack = choose_file_type(inFold,'Please select the mask file type:');
end

if BatchProcess == 1
    imagestackBatch = choose_file_type_batch(inFold,'Please select the fluorescent signal file type for batch processing:');
    BatchFolder = imagestackBatch{3,:};
else
    % Select the multi-time point Fluorescent TIFF stack image
    [ImageFile,ImagePath,~] = uigetfile({'*.tif'}, 'Select the Fluorescent Image stack');
    cd(ImagePath); %Change directory
    % Load the multi-time point TIFF stack image
    image_stack = tiffreadVolume(ImageFile);
    df = imageDatastore(ImagePath,'FileExtensions',{'.tif'}); 
    num_time_points = size(image_stack, 3);
    [folder, baseFileNameNoExt, ext] = fileparts(df.Files);
    % check for single char file in baseFileNameNoExt and stores in cell array
    % otherwise problems with the saveas function
    if ischar(baseFileNameNoExt)
        baseFileNameNoExt = {baseFileNameNoExt};
        folder = {folder};
        ext = {ext};
    end
    % Create new folder with the name "Results"
    date = char(datetime('now','TimeZone','local','Format','yyMMdd_'));
    FolderName = append(date,'Results');
    mkdir(FolderName); 
    cd(fullfile(folder{1,1},FolderName));
end


%% Main Section
if BatchProcess == 0
    num_batch_files = 1;
    
else
    set(groot, 'DefaultFigureVisible', 'off'); % turns figure visability off for current Matlab session
    WaitFig = waitbar(0,'Please wait...'); % creates a waitbar window
    num_batch_files = size(imagestackBatch,2); % variable for number of files to be processed
    pat = caseInsensitivePattern(("_tiff"|"_tif"|"_tiff_mip")); % pattern condition for removing file parts
    BatchFolderName = erase(fileparts(BatchFolder),pat); % removing the strings defined in the pattern condition from the folder path name
    BatchFolderName = append(BatchFolderName,'_results');
    if exist("BatchFolderName","dir")
        cd(BatchFolderName);
    else
        mkdir(BatchFolderName);
        cd(BatchFolderName);
    end
end
tic;
for i = 1:num_batch_files
    
    if BatchProcess == 1
        cd(BatchFolderName)     
        baseFileNameNoExt = extractBefore(imagestackBatch{2,i},'.');
        date = char(datetime('now','TimeZone','local','Format','yyMMdd_'));
        FolderName = append(date,'Results_Pos', num2str(i));
        if exist("FolderName","dir")
            cd (FolderName);
        else
            mkdir(FolderName); 
            cd (FolderName);
        end
    else
        cd(fullfile(folder{1,1},FolderName));
    end

    % Define edges of intensity measurements
    bin_edges = linspace(-180, 180, num_bins+1);
    bin_centers = bin_edges(1:end-1) + diff(bin_edges)/2;

    % Structuring element neighborhood for imerode function, specified as a matrix of 0s and 1s.
    nhood =  [0 1 0; 1 1 1; 0 1 0];

    % create storage for mean intensity values and center points
    intensity_mean = zeros(num_bins, num_time_points);     
    center = zeros(num_time_points, 2);
    if BatchProcess == 1
        region_stack = regionstackBatch{1,i};
        image_stack = imagestackBatch{1,i};
    end

        
        for t = 1:num_time_points
            if iscell(region_stack)
                mask = imbinarize(region_stack{t,1}); % Convert the region image to a binary mask
                else
                    mask = imbinarize(region_stack(:,:,t)); % Convert the region image to a binary mask
            end
            
        
            mask = imerode(mask,nhood);
            mask = bwareafilt(mask,1); % Extract largest blob (in case there is more than 1)
            mask_stack(:,:,t) = mask; % store the binary mask
            props = regionprops(mask, "Centroid","Circularity","Orientation","Eccentricity","Area");
        
            % Compute the center of the region for each time point
            center(t,:) = props.Centroid;
            area(t,:) = props.Area;
            circularity(t,:) = props.Circularity;
            orientation(t,:) = props.Orientation;
            eccentricity(t,:) = props.Eccentricity;
        
            % Create boundary from the mask image
            boundaries = bwboundaries(mask);
            boundary = boundaries{1};
            
            % padd boundary so it fits into a double
            padFac = 15; % arbitrary number to scale the padding of the array if it runs out of space it will generate an error
            boundary_padded = padarray(boundary, max([size(mask,1)*padFac-size(boundary,1), 0]), 'post');
            boundary_stack(:,:,t) = boundary_padded;
            
             % Get the coordinates of non-zero pixels in the mask at time t
            [Y, X] = ind2sub(size(mask_stack(:,:,t)), find(mask_stack(:,:,t)));
             % Calculate the distance from each pixel to the centroid at time t
            d = sqrt((X-center(t,1)).^2 + (Y-center(t,2)).^2);
            % Calculate the angle of each pixel relative to the centroid at time t
            theta_t{t} = atan2(Y-center(t,2), X-center(t,1)) * 180 / pi;
             % Correct for orientation
            theta_t_cor{t} = theta_t{t}+orientation(t);
            % Find values greater than 180 and less than -180
            idx_greater = theta_t_cor{t} > 180;
            idx_less = theta_t_cor{t} < -180;
            % Correct values greater than 180 and less than -180
            theta_t_cor{t}(idx_greater) = theta_t_cor{t}(idx_greater) - 360;
            theta_t_cor{t}(idx_less) = theta_t_cor{t}(idx_less) + 360;
        
            % Compute the intensity values at each pixel in the mask
            image = image_stack(:,:,t);
            intensity_values{t} = image(mask);
            
            
            % Compute the radial intensity profile for each time point
            for j = 1:num_bins
                bin_mask = (theta_t_cor{t} >= bin_edges(j)) & (theta_t_cor{t} < bin_edges(j+1));
                intensity_val = intensity_values{t};
                bin_intensity = intensity_val(bin_mask);
                if ~isempty(bin_intensity)
                    intensity_mean(j,t) = mean(bin_intensity);
                  
                end
            end
         
        end
        %% Post Processing Intensity_mean values
        IntmeanTP = mean(intensity_mean(:,1:num_time_points), 1); % compute mean along the columns
        Intstd = std(intensity_mean(:,1:num_time_points), 0, 1); % compute std along the columns
        
        % Find outliers (values outside 5 standard deviations from mean)
        outliers = intensity_mean > (IntmeanTP + 5*Intstd) | intensity_mean < (IntmeanTP - 5*Intstd);
        
        % Replace outliers with mean value
        IntmeanCor = repmat(IntmeanTP,  num_bins,1);
        intensity_mean(outliers) = IntmeanCor(outliers);
        
        % If outliers are detected, display a warning message
        if any(outliers)
            warningMsg = sprintf('Outliers detected in intensity mean!\n\nClick OK to continue or Cancel to abort.');
            choice = warndlg(warningMsg, 'Warning', 'modal');
            if strcmp(choice, 'cancel')
                error('Operation aborted by user.');
            end
        end
        
        IntmeanTPCor = mean(intensity_mean(:,1:num_time_points), 1); % compute mean along the columns with corrected values
        % Create gradient of Intensity mean values over time to detect the onset of
        % Signal
        GradIntmeanTP = gradient(IntmeanTPCor);
        [maxValAll, maxIndAll] = findpeaks(GradIntmeanTP);
        [maxVal, maxInd] = max(GradIntmeanTP);
        maxGradIntmeanTP = timePoints(maxInd);
        %% 
        % Convert the polar intensity values to cartesian coordinate system
        Theta_Int = bin_centers*pi/180;
        Theta_IntTP = repmat(Theta_Int,num_time_points,1);
        [x,y] = pol2cart(Theta_IntTP',intensity_mean);
        
        % Create image dimensions
        img_dimension = [500 500]; % [width height]
        
        % Create the interpolated line
        num_points =num_bins*10; % Set the number of points for interpolation
        
         Mask_Stack_Int = zeros(img_dimension(1),img_dimension(2),num_time_points,'logical'); % initialize cell array
        
        % Loop through each time point and create the corresponding mask
        for t = 1:num_time_points
            interpolated_points = interparc(num_points, x(:,t), y(:,t), 'linear');
            
            % Convert the interpolated line to a polygon
            poly_x = [interpolated_points(:,1); interpolated_points(end,1); interpolated_points(1,1)];
            poly_y = [interpolated_points(:,2); interpolated_points(end,2); interpolated_points(1,2)];
            
            % convert x-y in range of image coordinates
            xt = floor(rescale(poly_x, 1, img_dimension(2)));
            yt = floor(rescale(poly_y, 1, img_dimension(1)));
            % Create the binary mask
            Mask_Stack_Int(:,:,t) = poly2mask(xt, yt, img_dimension(1), img_dimension(2));
            Mask_Int = Mask_Stack_Int(:,:,t); % store the binary mask
            props = regionprops(Mask_Int, "Circularity","Orientation","Eccentricity");
        
            % Compute the center of the region for each time point
            circularity_Int(t,:) = props.Circularity;
            orientation_Int(t,:) = props.Orientation;
            eccentricity_Int(t,:) = props.Eccentricity;
        
        end
        
        %% Figure plotting and Saving 
        
        %Figure01
        
        % Plot the radial intensity profile over time
        [XX,YY] = meshgrid(1:3:(num_time_points*3), bin_centers);
        fig1 = figure;
        ax0 = axes(fig1);
        surf(XX, YY, intensity_mean);
        view(-75,35);
        xlabel('Time [h]');
        ylabel('Distance away from major axis [a.u.]');
        zlabel('Average Intensity [a.u.]');
        title('3D Surface Plot of Radial Intensity Profile over Time','Color',figColorOp);
        set(ax0,'color',figColor);
        ax0.XColor = figColorOp;
        ax0.YColor = figColorOp;
        ax0.ZColor = figColorOp;
        ax0.GridColor = figColorOp';
        

        set(gcf, 'Renderer', 'painters')
        % saveas(fig1, [baseFileNameNoExt{1,1}, '_surfplot.png']); 
        saveas(fig1, [baseFileNameNoExt{1,1}, '_surfplot.svg']); 
%% 


        %Figure02
        
        % Plot the average intensity over all time points as a polar plot
        fig2 = figure;
        ax1 = subplot(2,1,1,polaraxes);
        cmap = colormap(winter(num_time_points));
        polarplot(ax1,bin_centers*pi/180, intensity_mean(:,1),'Color',cmap(1,:));
        hold on
        for t=2:num_time_points-1
        polarplot(ax1,bin_centers*pi/180, intensity_mean(:,t),'Color',cmap(t,:));
        end
        polarplot(ax1,[180,0; 180,0]*pi/180,[0,0; 1,1]*max(intensity_mean(:,num_time_points)),'--r')
        hold off
        ax1.ThetaZeroLocation = 'left';
        title(ax1,'Average radial intensity','Color',figColorOp);
        ax2 = subplot(2,1,2,polaraxes);
        ColorMap = timePoints;
        polarscatter(ax2,deg2rad(orientation),timePoints,20,ColorMap,'filled');
        thetalim([-90 90]);
        ax2.ThetaZeroLocation = 'top';
        colormap(ax2,'winter');
        title(ax2,'Orientation in respect to major axis','Color',figColorOp);
        h = axes(fig2,'visible','off'); 
        hcb = colorbar(h,'Position',[0.83 0.168 0.022 0.7]);
        clim([1 120]);
        hcb.Label.String = "hours";
        hcb.Label.Color = figColorOp;
        hcb.Color = figColorOp;
        %  set(fig2,'color', 'white');
         set(ax1,'color', figColor);
         set(ax2,'color', figColor);
         ax1.ThetaColor = figColorOp;
         ax1.RColor = figColorOp;
         ax1.GridColor = figColorOp';
         ax2.ThetaColor = figColorOp;
         ax2.RColor = figColorOp;
         ax2.GridColor = figColorOp';
         
        % export_fig(fig2,fileName,"-transparent"); % external export function see: https://github.com/altmany/export_fig
        % saveas(fig2,[baseFileNameNoExt{1,1}, '_polarplot.png']); 
        saveas(fig2, [baseFileNameNoExt{1,1}, '_polarplot.svg']); 



        %Figure03
        fig3 = figure;
        ax3 = subplot(2,1,1);
        plot(timePoints,IntmeanTP,'Color','magenta','LineWidth',1.5);
        xlabel('Time [h]');
        ylabel('Average intensity [a.u.]');
        title('Average Radial Intensity Profile over Time','Color',figColorOp);
        ax4 = subplot(2,1,2);
        xlabel('Time [h]');
        ylabel('Average intensity Gradient [a.u.]');
        title('Average Radial Intensity Gradient over Time','Color',figColorOp);
        plot(timePoints,GradIntmeanTP,'Color','cyan','LineWidth',1.5);
        set(ax3,'color',figColor);
        ax3.XColor = figColorOp;
        ax3.YColor = figColorOp;
        ax3.ZColor = figColorOp;
        ax3.GridColor = figColorOp';
        set(ax4,'color',figColor);
        ax4.XColor = figColorOp;
        ax4.YColor = figColorOp;
        ax4.ZColor = figColorOp;
        ax4.GridColor = figColorOp';

        saveas(fig3, [baseFileNameNoExt{1,1}, '_IntensityProfile.svg']); 
         
        
        %% Video Mode Set in Preamble if Video should be generetad or not
        if VideoMod == 1
            % Initialize the video writer
%           cd(fullfile(ImagePath, FolderName));
            v = VideoWriter('output_video.avi');
            v.FrameRate = 2; % Set the frame rate to 2 fps
            open(v);
            Vid1 = figure('units','pixels','position',[0 0 1024 1024]);
            Vid1.Visible ="off";
            Vid1.Color = figColor;
            hsgt = sgtitle(Vid1,'Radial Intensity Profile of Cardiac Organoid');
            hsgt.Color = figColorOp;
        
            L = length(mask)*(1/2); % define length for orientation lineplot
            x1=center(:,1)+(L*cosd(orientation-90));
            y1=center(:,2)+(L*sind(orientation-90));
            x2=center(:,1)+(L*cosd(orientation+90));
            y2=center(:,2)+(L*sind(orientation+90));
                 
            % Overlay the region outline and center on the first image and create a video
        for t = 1:num_time_points
            axv1= subplot(1,2,1);
            title(axv1,{"Raw Intensity Values [8bit]",strcat(sprintf('Time: %d', t*3)," hours")},'Color',figColorOp);
            ImageT = image_stack(:,:,t);
            adjImageT = imadjust(ImageT, stretchlim(ImageT), []);
            imshow(adjImageT);
            hold on
%             imshow(imfuse(mask_stack(:,:,t),image_stack(:,:,t),'blend'));
            plot(axv1,center(t,1), center(t,2), 'rx', 'MarkerSize', 10, 'LineWidth', 1);
            plot(axv1,[x1(t) x2(t)],[y1(t) y2(t)],'r--','LineWidth', 2);
            isNZ=(~boundary_stack(:,1,t)==0); 
            plot(axv1,boundary_stack(isNZ,2,t), boundary_stack(isNZ,1,t), 'r--', 'LineWidth', 2);
            hold off
            axv2 = subplot(1,2,2,polaraxes);
            hold on;
            polarplot(axv2,bin_centers*pi/180, intensity_mean(:,t),'Color',cmap(t,:));
            polarplot(axv2,[180,0; 180,0]*pi/180,[0,0; 1,1]*max(intensity_mean(:,num_time_points)),'--r');
            hold off
            title(axv2,'Average Radial Intensity','Color',figColorOp);
            axv2.ThetaZeroLocation = 'left';
            set(axv1,'color',figColor);
            set(axv2,'color', figColor);
            axv1.XColor = figColorOp;
            axv1.YColor = figColorOp;
            axv1.ZColor = figColorOp;
            axv1.GridColor = figColorOp';
            axv2.ThetaColor = figColorOp;
            axv2.RColor = figColorOp;
            axv2.GridColor = figColorOp';
            frame = getframe(Vid1);
            writeVideo(v,frame);
            
        end
            close(v); % Close the video file
            close(Vid1);
        end
          
         %% Save variables to .mat file

        if ischar(baseFileNameNoExt)
        baseFileNameNoExt = {baseFileNameNoExt};
%         folder = {folder};
%         ext = {ext};
        end

        fileName = [baseFileNameNoExt{1,1}, '_surfplot.png'];
        exportgraphics(fig1,fileName,'BackgroundColor', figColor);
        fileName2 = [baseFileNameNoExt{1,1}, '_polarplot.png'];
        exportgraphics(fig2,fileName2,'BackgroundColor', figColor);
        fileName3 = [baseFileNameNoExt{1,1}, '_AverageIntensity.png'];
        exportgraphics(fig3,fileName3,'BackgroundColor', figColor);

        
        % Save the variables to a Matlab file
        fileName4 = [baseFileNameNoExt{1,1}, '_data.mat'];
        save(fileName4, 'timePoints','circularity', 'orientation','eccentricity', 'IntmeanTPCor', 'Intstd','GradIntmeanTP','num_bins', ...
            'area','intensity_mean','circularity_Int',"orientation_Int","eccentricity_Int")
        
        % Add annotations to the saved variables
        info.timePoints = 'Number of time points defined by the number of images per time interval';
        info.circularity = 'Circularity over time';
        info.orientation = 'Orientation over time';
        info.eccentricity = 'Eccentricity over time';
        info.IntmeanTPCor = 'Outlier corrected mean intensity over time';
        info.Intstd = 'Standard deviation of intensity over time';
        info.GradIntmeanTP = 'Gradient of the Mean intensity over time';
        info.num_bins = 'Number of Radial bins for intensity measurements basically the spatial resolution';
        info.area = 'Area of image mask over time';
        info.intensity_mean = 'Raw radial binned mean intensity values over time';
        info.circularity_Int = 'Circularity of mean intensity over time';
        info.orientation_Int = 'Orientation of mean intensity over time';
        info.eccentricity_Int = 'Eccentricity of mean intensity over time';
        
        % Save the annotations to the same file
        save(fileName4, 'info', '-append');
        if BatchProcess == 1
        waitbar(i/num_batch_files,WaitFig);
        end
        close all;
   
    delta=toc;
    disp([num2str(delta) 'seconds']);
    disp('Hurray Finished!');
    if BatchProcess == 1
    close(WaitFig);
    end
end
