function interactive_tiff_to_sound_general()
% interactive_tiff_to_sound_general()
%
% Displays the first frame of a TIFF stack and allows the user to draw
% a row or column. It then calculates the average pixel value across
% the drawn line for each image in the stack and generates a sound
% with a time axis corresponding to the stack.
% Attempts to use TIFF metadata for general compatibility, with a
% fallback for large ImageJ stacks.
    % --- Load the TIFF stack ---
    [filename, pathname] = uigetfile({'*.tif;*.tiff', 'TIFF Stack Files (*.tif, *.tiff)'}, 'Select a TIFF Stack');
    if isequal(filename, 0)
        disp('User cancelled file selection.');
        return;
    end
    full_path = fullfile(pathname, filename);
    try
        info = imfinfo(full_path);
        num_frames = numel(info);
        if num_frames < 1
            error('TIFF stack contains no images.');
        end
        % Check for potential ImageJ format based on metadata tags
        is_likely_imagej = false;
        imagej_metadata = struct();
        if isfield(info(1), 'ImageDescription') && contains(info(1).ImageDescription, 'ImageJ')
            is_likely_imagej = true;
            % Try to parse ImageJ description for relevant info
            lines = splitlines(info(1).ImageDescription);
            for line = lines
                if startsWith(line, 'width=')
                    imagej_metadata.width = str2double(extractAfter(line, 'width='));
                elseif startsWith(line, 'height=')
                    imagej_metadata.height = str2double(extractAfter(line, 'height='));
                elseif startsWith(line, 'nImages=')
                    imagej_metadata.nImages = str2double(extractAfter(line, 'nImages='));
                elseif startsWith(line, 'offset=')
                    imagej_metadata.offset = str2double(extractAfter(line, 'offset='));
                elseif startsWith(line, 'byteOrder=')
                    imagej_metadata.byteOrder = extractAfter(line, 'byteOrder=');
                elseif startsWith(line, 'type=')
                    imagej_metadata.type = extractAfter(line, 'type=');
                elseif startsWith(line, 'samples=')
                    imagej_metadata.samplesPerPixel = str2double(extractAfter(line, 'samples='));
                end
            end
            if isfield(imagej_metadata, 'width') && isfield(imagej_metadata, 'height') && isfield(imagej_metadata, 'offset')
                % We have enough info to try raw reading
                use_raw_reading = true;
            else
                use_raw_reading = false;
                warning('ImageJ metadata incomplete. Attempting standard imread.');
            end
        elseif num_frames > 1 && ~isfield(info(1), 'StripOffsets') && ~isfield(info(1), 'TileOffsets')
            % Large multi-image TIFF without standard offset info
            use_raw_reading = true;
            warning('Large multi-image TIFF without standard offset info. Attempting raw reading based on first frame properties.');
            imagej_metadata.width = info(1).Width;
            imagej_metadata.height = info(1).Height;
            imagej_metadata.nImages = num_frames;
            imagej_metadata.offset = info(1).Offset; % Might not be correct for all frames
            imagej_metadata.BitDepth = info(1).BitDepth;
            if isfield(info(1), 'SampleFormat') && strcmp(info(1).SampleFormat, 'IEEEFP')
                imagej_metadata.DataType = 'single';
            else
                imagej_metadata.DataType = sprintf('uint%d', info(1).BitDepth);
            end
            imagej_metadata.samplesPerPixel = info(1).SamplesPerPixel;
            % Try to infer type (grayscale or RGB)
            if imagej_metadata.samplesPerPixel == 1
                imagej_metadata.type = 'grayscale';
            elseif imagej_metadata.samplesPerPixel == 3
                imagej_metadata.type = 'rgb';
            end
            imagej_metadata.byteOrder = info(1).ByteOrder;
        else
            use_raw_reading = false;
        end
        % Read the first frame for display
        if use_raw_reading && isfield(imagej_metadata, 'width') && isfield(imagej_metadata, 'height')
            fid = fopen(full_path, 'r');
            if fid == -1
                error('Could not open file: %s', full_path);
            end
            fseek(fid, imagej_metadata.offset, 'bof');
            bytes_per_frame_first = imagej_metadata.width * imagej_metadata.height * imagej_metadata.samplesPerPixel * (info(1).BitDepth / 8);
            frame_data = fread(fid, bytes_per_frame_first, ['*' imagej_metadata.DataType]);
            fclose(fid);
            first_frame = reshape(frame_data, imagej_metadata.width, imagej_metadata.height, imagej_metadata.samplesPerPixel);
            first_frame = permute(first_frame, [2 1 3]); % Adjust dimensions
        else
            first_frame = imread(full_path, 1);
        end
        if size(first_frame, 3) > 1
            first_frame_gray = rgb2gray(first_frame);
        else
            first_frame_gray = first_frame;
        end
        % --- Display the first frame ---
        fig = figure('Name', 'Draw Line for Sound (TIFF Stack)', 'NumberTitle', 'off');
        imshow(first_frame_gray);
        hold on;
        % --- Global variables ---
        global drawn_line_indices;
        drawn_line_indices = [];
        global line_direction;
        line_direction = '';
        global num_stack_frames;
        num_stack_frames = num_frames;
        global tiff_file_path_general;
        tiff_file_path_general = full_path;
        global use_raw_reading_global;
        use_raw_reading_global = use_raw_reading;
        global imagej_metadata_global;
        imagej_metadata_global = imagej_metadata;
        global info_global;
        info_global = info;
        global h_line;
        h_line = [];
        global play_button_handle;
        global stop_button_handle; % Declare new global for stop button

        % --- Buttons ---
        uicontrol('Parent', fig, ...
                  'Style', 'pushbutton', ...
                  'String', 'Draw Row', ...
                  'Position', [20, 20, 80, 30], ...
                  'Callback', @(btn, event) draw_line_callback_general('row', first_frame_gray));
        uicontrol('Parent', fig, ...
                  'Style', 'pushbutton', ...
                  'String', 'Draw Column', ...
                  'Position', [110, 20, 80, 30], ...
                  'Callback', @(btn, event) draw_line_callback_general('column', first_frame_gray));
        
        play_button_handle = uicontrol('Parent', fig, ...
                                       'Style', 'pushbutton', ...
                                       'String', 'Play Sound (Stack)', ...
                                       'Position', [200, 20, 120, 30], ...
                                       'Enable', 'off', ...
                                       'Callback', @(btn, event) play_sound_callback_general());
        
        % NEW: Stop Sound Button
        stop_button_handle = uicontrol('Parent', fig, ...
                                       'Style', 'pushbutton', ...
                                       'String', 'Stop Sound', ...
                                       'Position', [330, 20, 100, 30], ... % Positioned next to Play button
                                       'Enable', 'off', ... % Initially disabled
                                       'Callback', @(btn, event) stop_sound_callback_general()); % NEW callback

        % Make sure play_sound_callback_general is updated to enable stop button
        % And play_sound_callback_general should disable it upon completion
        % And stop_sound_callback_general should disable itself and play button

    catch ME
        errordlg(['Error reading TIFF file: ', ME.message], 'File Error');
        return;
    end
end

function draw_line_callback_general(direction, img)
    global drawn_line_indices;
    global line_direction;
    global h_line;
    global play_button_handle; % Already declared
    global stop_button_handle; % Add global for stop button

    buttons = findobj(gcf, 'Style', 'pushbutton', 'String', {'Draw Row', 'Draw Column'});
    set(buttons, 'Enable', 'off');

    if ~isempty(h_line) && isgraphics(h_line) && isvalid(h_line)
        delete(h_line);
    end

    drawn_line_indices = [];
    line_direction = '';

    width = size(img, 2);
    height = size(img, 1);
    global imagej_metadata_global; % Ensure global is declared here
    global info_global; % Ensure global is declared here

    if isfield(imagej_metadata_global, 'width') && isfield(imagej_metadata_global, 'height')
        width = imagej_metadata_global.width;
        height = imagej_metadata_global.height;
    elseif ~isempty(info_global)
        width = info_global(1).Width;
        height = info_global(1).Height;
    end

    if strcmp(direction, 'row')
        title('Click to select a row.');
        [~, r] = ginput(1);
        r = round(r);
        if r >= 1 && r <= height
            drawn_line_indices = r;
            line_direction = 'row';
            x = [1, width];
            y = [r, r];
            h_line = line(x, y, 'Color', 'r', 'LineWidth', 2);
            title('');
            enable_play_button_general();
        else
            title('Invalid row selection. Please try again.');
        end
    elseif strcmp(direction, 'column')
        title('Click to select a column.');
        [c, ~] = ginput(1);
        c = round(c);
        if c >= 1 && c <= width
            drawn_line_indices = c;
            line_direction = 'column';
            x = [c, c];
            y = [1, height];
            h_line = line(x, y, 'Color', 'r', 'LineWidth', 2);
            title('');
            enable_play_button_general();
        else
            title('Invalid column selection. Please try again.');
        end
    end
    set(buttons, 'Enable', 'on');
    set(stop_button_handle, 'Enable', 'off'); % Ensure stop button is off after drawing
end

function play_sound_callback_general()
    global drawn_line_indices;
    global line_direction;
    global num_stack_frames;
    global tiff_file_path_general;
    global use_raw_reading_global;
    global imagej_metadata_global;
    global info_global;
    global play_button_handle;
    global stop_button_handle;
    
    set(play_button_handle, 'Enable', 'off');
    set(stop_button_handle, 'Enable', 'on');
    
    if isempty(drawn_line_indices) || isempty(line_direction)
        warndlg('Please draw a row or column first.', 'Warning');
        set(play_button_handle, 'Enable', 'on');
        set(stop_button_handle, 'Enable', 'off');
        return;
    end
    
    % --- Parameters for sound generation ---
    sampling_rate = 44100; % Samples per second (standard CD quality)
    min_sound_duration_s = 5; % Minimum 5 seconds for the sound
    min_frequency = 10; % Lower base frequency (Hz)
    max_frequency = 500; % Higher max frequency (Hz)
    min_amplitude = 0.1;
    max_amplitude = 0.2; % Slightly higher max amplitude
    intensity_mapping_power = 2; % Emphasizes higher intensities (spikes)
    
    % --- Parameters for spike detection and signal processing ---
    % Baseline Correction / Detrending
    % This window size should be significantly larger than your spike duration,
    % but smaller than the period of the sharp bleaching resets.
    baseline_window_frames = 200; % Frames for moving median baseline estimation. Tune this!
    
    % Band-pass filter parameters
    % IMPORTANT: Adjust original_data_framerate_Hz to your actual data acquisition rate (frames/sec)!
    original_data_framerate_Hz = 10; % Placeholder: e.g., 10 frames/sec. **VERIFY THIS**
    low_cutoff_Hz = 0.1;  % Low end of the rhythmic frequency range (e.g., 0.05 Hz for slow rhythms)
    high_cutoff_Hz = 2;    % High end of the rhythmic frequency range (e.g., 2 Hz for faster rhythms)
                           
    % Ping sound parameters (these remain for the filtered signal)
    ping_frequency = 3000; % High frequency for spike ping (Hz)
    ping_duration_s = 0.1; % Short duration for the ping (seconds)
    ping_amplitude = 0.9; % Amplitude of the ping
    
    % Threshold for triggering a separate "ping" sound (applied after processing)
    % This threshold will now be on the *processed* (detrended, filtered, normalized) signal.
    % It should typically be a lower value now, as the background is flattened.
    spike_onset_threshold_normalized_processed = 1; % New threshold for *processed* signal 
    spike_onset_min_interval_frames = 5; % Minimum frames between pings
    
    average_pixel_values = zeros(1, num_stack_frames); % Initialize array with zeros
    
    try
        fid = -1;
        if use_raw_reading_global && isfield(imagej_metadata_global, 'width') && isfield(imagej_metadata_global, 'height') && isfield(imagej_metadata_global, 'offset')
            fid = fopen(tiff_file_path_general, 'r');
            if fid == -1
                error('Could not open file for raw reading: %s', tiff_file_path_general);
            end
        end
        
        h_waitbar = waitbar(0, 'Reading TIFF frames...');
        
        for i = 1:num_stack_frames
            frame_to_process = [];
            % ... (file reading logic remains the same) ...
            if use_raw_reading_global && fid ~= -1
                bytes_per_pixel = imagej_metadata_global.samplesPerPixel * (info_global(1).BitDepth / 8);
                bytes_per_frame = imagej_metadata_global.width * imagej_metadata_global.height * bytes_per_pixel;
                
                if isfield(info_global(i), 'Offset') && info_global(i).Offset > 0
                    current_frame_offset = info_global(i).Offset;
                else
                    current_frame_offset = imagej_metadata_global.offset + (i - 1) * bytes_per_frame;
                end
                fseek(fid, current_frame_offset, 'bof');
                
                current_pos = ftell(fid);
                fseek(fid, 0, 'eof');
                file_size = ftell(fid);
                fseek(fid, current_pos, 'bof'); 
                if (file_size - current_pos) < bytes_per_frame
                    warning('TiffToSound:EndOfFile', 'Not enough bytes to read full frame %d. Possibly corrupted or truncated TIFF.', i);
                    frame_data = [];
                else
                    frame_data = fread(fid, imagej_metadata_global.width * imagej_metadata_global.height * imagej_metadata_global.samplesPerPixel, ['*' info_global(1).DataType]);
                end
                
                if isempty(frame_data) || numel(frame_data) ~= (imagej_metadata_global.width * imagej_metadata_global.height * imagej_metadata_global.samplesPerPixel)
                    warning('TiffToSound:ReadError', 'Failed to read raw data for frame %d. Falling back to imread for this frame.', i);
                    frame_to_process = imread(tiff_file_path_general, i);
                else
                    frame_to_process = reshape(frame_data, imagej_metadata_global.width, imagej_metadata_global.height, imagej_metadata_global.samplesPerPixel);
                    frame_to_process = permute(frame_to_process, [2 1 3]);
                end
            else
                frame_to_process = imread(tiff_file_path_general, i);
            end
            if isempty(frame_to_process)
                warning('TiffToSound:EmptyFrame', 'Frame %d could not be read or is empty. Skipping this frame.', i);
                average_pixel_values(i) = NaN;
                continue;
            end
            if size(frame_to_process, 3) > 1
                frame_gray = rgb2gray(frame_to_process);
            else
                frame_gray = frame_to_process;
            end
            
            if isempty(frame_gray) || all(isnan(frame_gray(:)))
                 warning('TiffToSound:InvalidFrameContent', 'Grayscale conversion resulted in empty or NaN frame %d. Skipping.', i);
                 average_pixel_values(i) = NaN;
                 continue;
            end
            if strcmp(line_direction, 'row')
                row_idx = min(max(1, drawn_line_indices), size(frame_gray, 1));
                selected_row = frame_gray(row_idx, :);
                average_pixel_values(i) = mean(double(selected_row(:)));
            elseif strcmp(line_direction, 'column')
                col_idx = min(max(1, drawn_line_indices), size(frame_gray, 2));
                selected_column = frame_gray(:, col_idx);
                average_pixel_values(i) = mean(double(selected_column(:)));
            end
            
            waitbar(i / num_stack_frames, h_waitbar, sprintf('Reading frame %d of %d', i, num_stack_frames));
        end
        
        close(h_waitbar);
        if fid ~= -1
            fclose(fid);
        end
        
        original_frame_indices = 1:num_stack_frames;
        valid_indices = ~isnan(average_pixel_values);
        average_pixel_values_cleaned = average_pixel_values(valid_indices);
        original_frame_indices_cleaned = original_frame_indices(valid_indices);
        
        if isempty(average_pixel_values_cleaned) || length(average_pixel_values_cleaned) < 2
            errordlg('Not enough valid pixel data points to process for sound generation.', 'Sound Error');
            set(play_button_handle, 'Enable', 'on');
            set(stop_button_handle, 'Enable', 'off');
            return;
        end
        
        % --- Signal Processing Steps ---
        % 1. Baseline Correction / Detrending (using moving median)
        % This will remove the slow photobleaching decay.
        % Ensure window size is odd and not larger than the signal itself
        effective_baseline_window = baseline_window_frames;
        if effective_baseline_window > length(average_pixel_values_cleaned)
            effective_baseline_window = length(average_pixel_values_cleaned);
            warning('TiffToSound:WindowAdjusted', 'Baseline window was larger than signal, adjusted to signal length.');
        end
        if mod(effective_baseline_window, 2) == 0
            effective_baseline_window = effective_baseline_window + 1; % Ensure odd for movmedian
        end
        
        if length(average_pixel_values_cleaned) > effective_baseline_window
            baseline_signal = movmedian(average_pixel_values_cleaned, effective_baseline_window);
            detrended_signal = average_pixel_values_cleaned - baseline_signal;
        else
            warning('TiffToSound:ShortSignal', 'Signal too short for robust baseline correction. Skipping detrending.');
            detrended_signal = average_pixel_values_cleaned;
        end
        
        % 2. Band-pass Filtering
        % Design a Butterworth filter (common for biomedical signals)
        nyquist_freq = original_data_framerate_Hz / 2;
        
        % Validate cutoff frequencies
        if low_cutoff_Hz >= nyquist_freq || high_cutoff_Hz >= nyquist_freq || low_cutoff_Hz <= 0 || high_cutoff_Hz <= low_cutoff_Hz
            warning('TiffToSound:FilterInvalid', 'Invalid filter cutoff frequencies for the given data framerate. Skipping filtering.');
            filtered_signal = detrended_signal; % Fallback
        else
            [b, a] = butter(2, [low_cutoff_Hz/nyquist_freq, high_cutoff_Hz/nyquist_freq], 'bandpass');
            
            % Apply the filter. filtfilt is preferred to avoid phase distortion.
            % Handle cases where detrended_signal is too short for filtering
            if length(detrended_signal) > max(length(a), length(b)) && ~all(isnan(detrended_signal))
                filtered_signal = filtfilt(b, a, detrended_signal);
            else
                warning('TiffToSound:ShortSignal', 'Detrended signal too short for robust filtering. Skipping filtering.');
                filtered_signal = detrended_signal; % Use detrended as fallback
            end
        end
        
        % Check for constant values after processing and add noise if necessary
        % This applies to the *filtered_signal* which now drives the sound.
        if max(filtered_signal) == min(filtered_signal)
            if length(filtered_signal) > 1
                 warning('TiffToSound:ConstantProcessedValues', 'Processed signal is constant. Adding small noise for audibility and normalization.');
                 epsilon = 1e-6 * max(abs(filtered_signal));
                 filtered_signal = filtered_signal + epsilon * (rand(size(filtered_signal)) - 0.5);
            else
                errordlg('Processed signal has only one valid point, cannot generate varying sound.', 'Sound Error');
                set(play_button_handle, 'Enable', 'on');
                set(stop_button_handle, 'Enable', 'off');
                return;
            end
        end
        
        % --- Generate sound based on *processed* pixel values ---
        % Normalize the *filtered* signal to the 0-1 range for mapping
        % Using only positive values if the filtered signal has a baseline around zero
        if min(filtered_signal) < 0
            % Shift minimum to zero for normalization if signal goes negative
            normalized_values_processed = (filtered_signal - min(filtered_signal));
            % Avoid division by zero if all values are identical after shifting
            if max(normalized_values_processed) == 0
                normalized_values_processed = zeros(size(normalized_values_processed));
            else
                normalized_values_processed = normalized_values_processed / max(normalized_values_processed);
            end
        else
            % Avoid division by zero if max and min are identical
            if (max(filtered_signal) - min(filtered_signal)) == 0
                normalized_values_processed = zeros(size(filtered_signal));
            else
                normalized_values_processed = (filtered_signal - min(filtered_signal)) / (max(filtered_signal) - min(filtered_signal));
            end
        end
        normalized_values_processed = max(0, min(1, normalized_values_processed)); % Ensure values are within [0, 1]
        
        % Apply non-linear mapping (still relevant for amplifying remaining variations)
        normalized_values_mapped = normalized_values_processed .^ intensity_mapping_power;
        normalized_values_mapped = max(0, min(1, normalized_values_mapped));
        
        frequency_per_frame = min_frequency + normalized_values_mapped * (max_frequency - min_frequency);
        amplitude_per_frame = min_amplitude + normalized_values_mapped * (max_amplitude - min_amplitude);
        
        % --- Sound generation parameters (interpolation) ---
        % The 'points_per_second_in_sound' now translates the *processed data's* time scale
        % to the output sound's time scale. It defines how many of your original
        % (now processed) data points correspond to 1 second of generated sound.
        points_per_second_in_sound = 50; % Example: 10 original data points per second of sound
        
        num_sound_points = length(filtered_signal); % Now based on the length of the filtered signal
        sound_duration_s = max(min_sound_duration_s, num_sound_points / points_per_second_in_sound);
        num_sound_samples = round(sound_duration_s * sampling_rate);
        
        t_sound = (0:num_sound_samples-1) / sampling_rate;
        original_indices_for_interp = linspace(1, num_sound_points, num_sound_points);
        target_indices_for_interp = linspace(1, num_sound_points, num_sound_samples);
        
        interpolated_frequency = interp1(original_indices_for_interp, frequency_per_frame, target_indices_for_interp, 'linear', 'extrap');
        interpolated_amplitude = interp1(original_indices_for_interp, amplitude_per_frame, target_indices_for_interp, 'linear', 'extrap');
        
        interpolated_amplitude = max(min_amplitude, min(max_amplitude, interpolated_amplitude));
        
        % --- Generate base sound wave ---
        phi = cumsum(2 * pi * interpolated_frequency / sampling_rate);
        sound_output = interpolated_amplitude .* sin(phi);
        
        % --- Generate and mix in "ping" sounds for spike onsets ---
        ping_waveform_len = round(ping_duration_s * sampling_rate);
        ping_waveform = (ping_amplitude * sin(2 * pi * ping_frequency * (0:ping_waveform_len-1)/sampling_rate)) .* (hann(ping_waveform_len)');
        
        last_ping_frame_idx = -inf;
        
        % Iterate through *normalized_values_processed* for spike detection
        for k = 2:num_sound_points
            if filtered_signal(k) > spike_onset_threshold_normalized_processed && filtered_signal(k-1) <= spike_onset_threshold_normalized_processed
                
                samples_per_original_frame_interval = num_sound_samples / num_sound_points;
                ping_start_sample = round((original_frame_indices_cleaned(k) - original_frame_indices_cleaned(1)) * samples_per_original_frame_interval);
                if ping_start_sample >= 1 && (original_frame_indices_cleaned(k) - last_ping_frame_idx) >= spike_onset_min_interval_frames
                    
                    ping_end_sample = ping_start_sample + ping_waveform_len - 1;
                    if ping_end_sample <= num_sound_samples
                        sound_output(ping_start_sample : ping_end_sample) = sound_output(ping_start_sample : ping_end_sample) + ping_waveform;
                        last_ping_frame_idx = original_frame_indices_cleaned(k);
                    end
                end
            end
        end
        
        % --- Normalize final sound to prevent clipping ---
        sound_output = sound_output / max(abs(sound_output));
        
        % --- Play the sound ---
        soundsc(sound_output, sampling_rate);
        
        [pathstr, name, ~] = fileparts(tiff_file_path_general);
        output_wav_filename = fullfile(pathstr, [name, '_sound_processed.wav']); % New name
        
        audiowrite(output_wav_filename, sound_output, sampling_rate);
        
        disp(['Processed sound saved to: ', output_wav_filename]);
        
        % --- Display intensity trace and sound waveform in subplots ---
        figure('Name', 'Processed Intensity Trace & Enhanced Sound Waveform', 'NumberTitle', 'off');
        subplot(3, 1, 1); % Now 3 subplots
        plot(original_frame_indices_cleaned, average_pixel_values_cleaned, 'b.-');
        xlabel('Frame Number');
        ylabel('Raw Intensity');
        title('1. Raw Average Pixel Intensity Trace');
        grid on;
        
        subplot(3, 1, 2); % Middle subplot for processed signal
        % Plot both detrended and filtered signals for comparison
        plot(original_frame_indices_cleaned, detrended_signal, 'g.-'); % Detrended signal (movmedian)
        hold on; % Hold the current plot to overlay
        plot(original_frame_indices_cleaned, filtered_signal, 'm-'); % Filtered signal (bandpass)
        plot(original_frame_indices_cleaned, normalized_values_processed, 'b--');
        hold off; % Release hold
        xlabel('Frame Number');
        ylabel('Intensity');
        title('2. Detrended (Green) & Band-pass Filtered (Magenta) Signal'); % Updated title
        legend('Detrended', 'Filtered','Normalized', 'Location', 'best'); % Add legend
        grid on;
        
        subplot(3, 1, 3); % Bottom subplot for sound waveform
        plot(t_sound, sound_output, 'r-');
        xlabel('Time (seconds)');
        ylabel('Sound Amplitude');
        title('3. Generated Sound Waveform (with Ping Overlays)');
        grid on;

        set(gcf, 'Renderer', 'painters')
        saveas(gcf, [full_path, '.png']); 
        % saveas(fig1, [full_path, '.svg']); 
        
        set(play_button_handle, 'Enable', 'on');
        set(stop_button_handle, 'Enable', 'off');
        
    catch ME
        if exist('fid', 'var') && fid ~= -1
            fclose(fid);
        end
        if exist('h_waitbar', 'var') && isvalid(h_waitbar)
            close(h_waitbar);
        end
        errordlg(['Error processing TIFF stack: ', ME.message], 'Processing Error');
        set(play_button_handle, 'Enable', 'on');
        set(stop_button_handle, 'Enable', 'off');
    end
end

% Callback for the Stop Sound button
function stop_sound_callback_general()
    global play_button_handle;
    global stop_button_handle;

    clear sound; % This is the command to stop the currently playing sound

    % Re-enable play button and disable stop button after stopping
    set(play_button_handle, 'Enable', 'on');
    set(stop_button_handle, 'Enable', 'off');
    disp('Sound stopped.');
end

function enable_play_button_general()
    global play_button_handle;
    global stop_button_handle; % Need to disable stop button here too

    set(play_button_handle, 'Enable', 'on');
    set(stop_button_handle, 'Enable', 'off'); % Ensure stop is off when play is enabled
end


% --- Start the interactive function ---
interactive_tiff_to_sound_general();