%% Preamble
clearvars;

%Set initial directroy
inFold = 'C:\\Users\\terdi\\Downloads\\Documents\\UCSB\\Wilson Lab\\Videos\\Exp4';
root = uigetdir(inFold, "Select Videos"); %Ask user for input folder
cd(root); %Change directory

%File Format info for VideoReader function
InfoV = VideoReader.getFileFormats;
ExtList{1} = "Supported Video files:";
for i = 2:length(InfoV)
    ExtList{i} = InfoV(1,i).Extension;
end


%Multiple files selectable
[file,path,indx] = uigetfile({'*.avi';'*.mov';'*.mp4';'*.mpg'; '*.*'},...
                          'File Selector', 'Multiselect', 'on');
%Seperate file info
if isa(file,'char') == 1
    [filepath,name,ext] = fileparts(file);
else
    for i=1:size(file,2)
        [filepath{1,i},name{1,i},ext{1,i}] = fileparts(file{1,i});
    end
end
%Info signs
if isequal(file,0)
   disp('User selected Cancel'); %if user canceled
elseif (indx == 5)
   disp(ExtList); %available data formats
else
   disp(['User selected ', file]); %selected files
end
%% Video loading

%Check for multiple files
[m, n] = size(file);
if m == 1 && isa(file,'char') == 1
    vid = VideoReader(file);
else
%     vid=cell(n);
    for i = 1:n
        vid{i} = VideoReader(file{1,i});
    end
end
%% User Input
dlgtitle = 'Input';
dims = [1 30];
if m == 1 && isa(file,'char') == 1;
    prompt = {'Enter video annotation:','Enter font size:'};
    definput = {name(),'45'};
elseif n == 2
    prompt = {'Enter video1 annotation:','Enter video2 annotation:','Enter font size:'};
    definput = {name{1,1},name{1,2},'45'};
elseif n == 3
    prompt = {'Enter video1 annotation:','Enter video2 annotation:','Enter video3 annotation:','Enter font size:'};
    definput = {name{1,1},name{1,2},name{1,3},'45'};
elseif n == 4
    prompt = {'Enter video1 annotation:','Enter video2 annotation:','Enter video3 annotation:','Enter video4 annotation:','Enter font size:'};
    definput = {name{1,1},name{1,2},name{1,3},name{1,4},'45'};
end
answer = inputdlg(prompt,dlgtitle,dims,definput)

%% Play video

if m == 1 && isa(file,'char') == 1;
        for y = 1:round((vid.Duration - vid.CurrentTime)*vid.FrameRate)
            frameVid{1,y} = readFrame(vid,'native');
            frameVid{1,y} = insertText(frameVid{1,y},[0 0],answer{1,1},'FontSize',str2num(answer{2,1}),'BoxColor','white',...
                            'BoxOpacity',0.8,'TextColor','black');
        end
    else    
    for i = 1:n
        for y = 1:round((vid{1,i}.Duration - vid{1,i}.CurrentTime)*vid{1,i}.FrameRate)
            frameVid{i,y} = readFrame(vid{1,i},'native');
            frameVid{i,y} = insertText(frameVid{i,y},[0 0],answer{i,1},'FontSize',str2num(answer{size(answer,1),1}),'BoxColor','white',...
                            'BoxOpacity',0.8,'TextColor','black');
        end 
    end
end
% create the video writer with frame rate from orig. video
writerObj = VideoWriter('myVideo.avi');
writerObj.FrameRate = vid{1,1}.FrameRate; % frames per second 
% open the video writer
open(writerObj);
% write the frames to the video

for i=1:length(frameVid)
    % convert the image to a frame
    if n > 1 && n == 2
            frame = cat(2,frameVid{1,i},frameVid{2,i});
    elseif n == 3
            empty = zeros(vid{1,1}.Height,vid{1,1}.Width,3,'uint8');
            frame = cat(1, cat(2,frameVid{1,i},frameVid{2,i}), cat(2,frameVid{3,i}, empty)); 
    elseif n == 4
            frame = cat(1, cat(2,frameVid{1,i},frameVid{2,i}), cat(2,frameVid{3,i},frameVid{4,i}));
    else
            frame = frameVid{1,i};
    end
    writeVideo(writerObj, frame);
    prcdone(i,length(frameVid),'Video processing',1)
end
% close the writer object
close(writerObj);

