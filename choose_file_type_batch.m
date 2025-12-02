function [file_type] = choose_file_type_batch(FolderPath, Title)

    fig = uifigure('Position',[500 500 425 150],'Name','Choose your file type');
    uilabel(fig, 'Text', Title, 'Position', [25 110 360 30]);

    % Create the buttons
    uibutton(fig,'push','Text','Image Stack Folder','Position',[25 50 175 40],'ButtonPushedFcn',@(stack_button,event) stack_button_callback());
    uibutton(fig,'push','Text','Image Sequence Folder','Position',[225 50 175 40],'ButtonPushedFcn',@(seq_folder_button,event) seq_folder_button_callback());


    % wait for the user to select a button
    uiwait(fig);

    % close the figure
    close(fig);

    function seq_folder_button_callback()
        root = uigetdir(FolderPath, "Select folder containing image sequence folders"); %Ask user for input folder
        cd(root)
        image_folders = dir('*Pos*') ; %Assuming all image sequences folder have 'Pos' in their name
        file_type = cell(2, length(image_folders)); % Initialize cell array
        for i = 1:length(image_folders)
            folder_path = fullfile(root, image_folders(i).name);
            ds = imageDatastore(folder_path,'FileExtensions',{'.tif','.tiff'});
            file_type{1,i} = readall(ds);
            file_type{2,i} = ds.Files;
            file_type{3,i} = folder_path;
        end
        uiresume(fig);
    end

  function stack_button_callback()
    folder_path = uigetdir('.', 'Select the folder containing the image stacks');
		if folder_path == 0 % User clicked cancel
			return;
		end
    cd(folder_path); % Change to the selected folder
    
    % Get a list of all .tif and .tiff files in the folder
    tif_files = dir('*.tif');
    tiff_files = dir('*.tiff');
    all_files = [tif_files; tiff_files]; % Combine the lists
    
    file_type = cell(3, length(all_files)); % Initialize cell array
		for i = 1:length(all_files)
			file_type{1,i} = tiffreadVolume(all_files(i).name);
			file_type{2,i} = all_files(i).name;
			file_type{3,i} = folder_path;
		end
    uiresume(fig);
end

end
