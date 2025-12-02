%     This function takes an image, a filter option (‘fft’, ‘laplacian’, or
%     arolling balln), a radius and a sigma value for gaussion blurring as inputs. It returns the
%     background-subtracted image according to the chosen filter option.
%     Please replace image with your actual image variable when you use
%     this function. Also, ensure that the Image Processing Toolbox is
%     installed and loaded in your MATLAB environment as this function uses
%     functions from that toolbox.

function [image_BS_filt] = background_subtraction(image, filter_option, radius, sigmaGrad)
    % Initialize output
    image_BS = zeros(size(image));
    
    % Determine the number of slices
    num_slices = size(image, 3);
    
    % Loop over each slice
    for i = 1:num_slices
        slice = image(:, :, i);
        
        % Compute background subtraction using FFT and keep only high-frequency components
        if strcmp(filter_option, 'fft')
            image_fft = fft2(slice);
            high_pass_filter = 1 - fspecial('gaussian', size(slice), radius);
            image_fft_filtered = image_fft .* fftshift(high_pass_filter);
            image_filtered = ifft2(ifftshift(image_fft_filtered));
            image_filtered = abs(image_filtered);
            image_BS(:, :, i) = double(slice) - image_filtered;
        % Compute Laplacian filter
        elseif strcmp(filter_option, 'laplacian')
            Gaussian = fspecial('gaussian', 5, 1);
            Lap = [0 -1 0; -1 4 -1; 0 -1 0];
            image_Gaus_filt = imfilter(slice, Gaussian, 'symmetric', 'conv');
            image_Lap_filtered = imfilter(image_Gaus_filt, Lap, 'symmetric', 'conv');
            image_BS(:, :, i) = slice - image_Lap_filtered;
        % Rolling ball filter
        elseif strcmp(filter_option, 'rolling ball')
            se = strel('disk',radius);
            slice_filt = imgaussfilt(slice,2);
            slice_BG = imbothat(slice_filt,se);
            slice_BS = imsubtract(slice_filt,slice_BG);
            slice_Enh = imadd(slice_BS,imtophat(slice_filt,se));
            image_BS(:, :, i) = slice_Enh;
        else
            error('Invalid filter option. Choose either fft, laplacian, or rolling ball.')
        end
    end
    
    % Apply Gaussian filtering to background-subtracted image
    image_BS_filt = imgaussfilt(image_BS, sigmaGrad);
end
