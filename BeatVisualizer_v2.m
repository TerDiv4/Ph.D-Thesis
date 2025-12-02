%%Matlab script for visualizing Calcium imaging
%
%The script requires individual image files tif or jpg in an seperate
%folder. It outputs an avi video file with (default name out.avi) the intensity values over time as well as a vector map of 
%the intensity value changes over time.
%
%Written by: Markus Merk
%Date: 10 Aug. 2021 

%% Preamble
clearvars;
close all;


%Set initial directroy
inFold = 'E:\\My UCSB\\Streichan Lab\\Images';
root = uigetdir(inFold, "Select Folder"); %Ask user for input folder
cd(root); %Change directory
ds = imageDatastore(root,'FileExtensions',{'.jpg','.tif'});  
img = readall(ds);
maxVal = max(max(img{1,1}));
FileNames = vertcat(ds.Files);
[folder, baseFileNameNoExt, ext] = fileparts(FileNames{1,1});



%% Main Code

videoMod = 1; % Choose 1 or 2 

hfig = figure('visible','off'); 

firstImage = img{1,1};
[x,y]=size(firstImage);
X=1:x;
Y=1:y;
[xx,yy]=meshgrid(Y,X);
sumdz = zeros(size(xx));

    video1 = VideoWriter([baseFileNameNoExt '_Orig.avi'],'Motion JPEG AVI');
    video2 = VideoWriter([baseFileNameNoExt '_Delta.avi'],'Motion JPEG AVI');
tic;
    for i=1:length(img)-1
        cla reset;
        images = img{i,1};
 %  Generates video (avi-file) from animation
    if videoMod == 1 % For visualizing the raw image inputs
          S=mesh(xx,yy,images,'FaceAlpha','0.5','EdgeColor','flat','LineStyle','-'); colorbar;
          drawnow;
          view(-15,70);
          axis([1 x 1 y -100 maxVal]);
          open(video1);
          frame = getframe(hfig);
          writeVideo(video1,frame);
       elseif videoMod == 2 % For visualizing the difference between frames
          dz = images-img{i+1,1};
          dz = double(dz);
          sumdz = sumdz + dz;
          S=mesh(xx,yy,dz,'FaceAlpha','0.5','EdgeColor','flat','LineStyle','-'); colorbar;
          drawnow;
          view(2);
          axis([1 x 1 y 0 maxVal/2]);
          open(video2);
          frame = getframe(hfig);
          writeVideo(video2,frame);
          
    end

    %       hidden off;
%     prcdone(i,length(img),'Video processing',1);
    end
delta=toc;
if  videoMod == 1   
close(video1); %close video object
elseif videoMod == 2
close(video2); %close video object
end
disp([num2str(delta) 'seconds']);
disp('Video processing complete');
%% Quiver plot
figure;
[u,v]=gradient(sumdz);
hold on
contour(xx,yy,sumdz);
% ind = find( abs(u) > 1 & abs(v) > 1 );    % choose only small values
% ii = ind(1:1500:numel(ind));                % reduce quivers
% quiver(xx(ii),yy(ii),u(ii),v(ii));
quiver(xx,yy,u,v)
hold off
saveas(gcf,[baseFileNameNoExt '_Quiverplot.jpeg'])
disp('Image saved');



