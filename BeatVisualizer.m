%% Preamble
clearvars;
close all;

videoMod = 2;


%Set initial directroy
inFold = 'E:\\My UCSB\\Streichan Lab\\Images';
root = uigetdir(inFold, "Select Folder"); %Ask user for input folder
cd(root); %Change directory
ds = imageDatastore(root,'FileExtensions',{'.jpg','.tif'});  
img = readimage(ds,1);
maxVal = max(max(img));
FileNames = vertcat(ds.Files);
[folder, baseFileNameNoExt, ext] = fileparts(FileNames{1,1});

%% Main Code

hfig = figure('visible','off'); 
i=1;

tic;
if videoMod == 1
    video1 = VideoWriter(baseFileNameNoExt+'_Out.avi','Motion JPEG AVI');
    while hasdata(ds)
        cla reset;
        images = read(ds);
        dz=img-images;
        [x,y]=size(images);
        X=1:x;
        Y=1:y;
        [xx,yy]=meshgrid(Y,X);
        S=mesh(xx,yy,images,'FaceAlpha','0.5','EdgeColor','flat','LineStyle','-'); colorbar;
            drawnow;
        axis([1 x 1 y 0 maxVal/2]);
        view(-45,45);
    %       hidden off;
    %   Generates video (avi-file) from animation
          open(video1);
          frame = getframe(hfig);
          writeVideo(video1,frame);
       prcdone(i,length(ds.Files),'Video1 processing',1);
       i=i+1;
       img = images;

    end
close(video1); %close video object
delta=toc;
disp([num2str(delta) 'seconds']);
disp('Video 1 complete');
elseif videoMod == 2
    video2 = VideoWriter('Delta.avi','Motion JPEG AVI');
    while hasdata(ds)
        cla reset;
        S=mesh(xx,yy,dz,'FaceAlpha','0.5','EdgeColor','flat','LineStyle','-'); colorbar;
            drawnow;
        axis([1 x 1 y 0 maxVal/2]);
        view(-45,45);
    %       hidden off;
    %   Generates video (avi-file) from animation
          open(video2);
          frame = getframe(hfig);
          writeVideo(video2,frame);
       prcdone(i,length(ds.Files),'Video2 processing',1);
       i=i+1;
       img = images;

    end
close(video2); %close video object
delta=toc;
disp([num2str(delta) 'seconds']);
disp('Video 2 complete');
end