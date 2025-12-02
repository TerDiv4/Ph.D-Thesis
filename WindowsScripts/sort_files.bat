@echo off
setlocal enabledelayedexpansion

rem Ask the user to navigate to the desired folder
echo Please navigate to the folder containing the files you want to move.
set /p "source_folder=Folder path: "

rem Ask the user to enter the folder names
set /p "folder_names=Enter folder names (comma-separated): "

rem Split the folder names into an array
set "i=0"
for %%a in (%folder_names%) do (
    set /a "i+=1"
    set "folder_name[!i!]=%%a"
)

rem Set the number of folders to the size of the array
set "num_folders=!i!"

rem Set the number of files per folder
set /p "num_files_per_folder=Enter the number of files per folder: "

rem Initialize the folder index
set /a folder_index=1

rem Loop through all files in the source folder
for %%f in ("%source_folder%\*") do (
    rem Get the file name and extension
    set "file_name=%%~nf"
    set "file_ext=%%~xf"

    rem Create the folder path
    set "folder_path=%source_folder%\!folder_name[%folder_index%]!"

    rem Create the folder if it doesn't exist
    if not exist "!folder_path!" mkdir "!folder_path!"

    rem Move the file to the folder
    move "%%f" "!folder_path!\%%~nxf"

    rem Increment the folder index
    set /a folder_index+=1

    rem Check if we need to reset the folder index
    if !folder_index! gtr !num_folders! (
        set /a folder_index=1
    )
)

exit /b
