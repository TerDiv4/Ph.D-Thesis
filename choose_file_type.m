function [file_type] = choose_file_type(FolderPath,Title)

fig = uifigure('Position',[500 500 325 150],'Name','Choose your file type');
uilabel(fig, 'Text', Title, 'Position', [25 110 260 30]);

% Create the buttons
 uibutton(fig,'push','Text','Image Stack','Position',[25 50 125 40],'ButtonPushedFcn',@(stack_button,event) stack_button_callback());
 uibutton(fig,'push','Text','Image Sequence','Position',[175 50 125 40],'ButtonPushedFcn',@(seq_button,event) seq_button_callback());

% Initialize file type variable
file_type = [];

   % wait for the user to select a button
    uiwait(fig);

    % close the figure
    close(fig);

    function seq_button_callback()
    root = uigetdir(FolderPath, "Select Mask folder"); %Ask user for input folder
    cd(root); %Change directory
    ds = imageDatastore(root,'FileExtensions',{'.tif','.tiff'});  
    file_type = readall(ds);
    uiresume(fig);
    end

    function stack_button_callback()
    [MaskFile,MaskPath,~] = uigetfile({'*.tif','*.tiff'}, 'Select the Mask Image stack');
    cd(MaskPath); %Change directory
    file_type = tiffreadVolume(MaskFile);
    uiresume(fig);
    end


end