% This function combines centroids in either X, Z or X and Z dimensions
% based on the assigned thresholds
% Additionally, it assigns unique labels for the combined centroids
% An additional argument mode that allows the user to choose the combination mode. The combination modes are:
% mode = 'x': Combine centroids in X dimension only.
% mode = 'z': Combine centroids in Z dimension only.
% mode = 'xz': Combine centroids in both X and Z dimensions.
function [combinedCentroids, clusterLabels] = combineCentroids(centroids, thresholdX, thresholdZ, mode)
    
    if mode == 'x'
        centroids = sortrows(centroids,1);
    elseif mode == 'z'
        centroids = sortrows(centroids,2);
    end
    combinedCentroids = centroids(1, :); 

    % Initialize cluster labels for the chosen mode
    clusterLabels = zeros(size(centroids, 1), 1);

    FirstCount = 1;

    % Iterate through centroids
    for i = 2:size(centroids, 1)
        newCentroid = true;

        % Check centroids based on the chosen mode
        switch mode
            case 'x'
                        
                % Check centroids in X dimension only
                for j = 1:size(combinedCentroids, 1)
                    % Calculate distance in X dimension only
                    distX = abs(centroids(i, 1) - combinedCentroids(j, 1));
                    
                    % Check if centroids are close in X dimension only
                    if distX < thresholdX
                        % Combine centroids
                        combinedCentroids(j, :) = centroids(FirstCount, :);
                        newCentroid = false;
                        % Set cluster label
                        clusterLabels(i) = j;
                        break;
                    end
                end
                
            case 'z'

                % Check centroids in Z dimension only
                for j = 1:size(combinedCentroids, 1)
                    % Calculate distance in Z dimension only
                    distZ = abs(centroids(i, 2) - combinedCentroids(j, 2));
                    
                    % Check if centroids are close in Z dimension only
                    if distZ < thresholdZ
                        % Combine centroids
                        combinedCentroids(j, :) = centroids(FirstCount, :);
                        newCentroid = false;
                        % Set cluster label
                        clusterLabels(i) = j;
                        break;
                    end
                end
                
            case 'xz'
           
                % Check centroids in both X and Z dimensions
                for j = 1:size(combinedCentroids, 1)
                    % Calculate distance in X dimension
                    distX = abs(centroids(i, 1) - combinedCentroids(j, 1));
                    % Calculate distance in Z dimension
                    distZ = abs(centroids(i, 2) - combinedCentroids(j, 2));

                    % Check if centroids are close in both X and Z dimensions
                    if distX < thresholdX && distZ < thresholdZ
                        % Combine centroids
                        combinedCentroids(j, :) = mean([centroids(i, :); combinedCentroids(j, :)], 1);
                        newCentroid = false;
                        % Set cluster label
                        clusterLabels(i) = j;
                        break;
                    end
                end
        end

        % If centroid is not combined, add it as a new centroid
        if newCentroid
            combinedCentroids = [combinedCentroids; centroids(i, :)];
            % Set cluster label for new centroid
            clusterLabels(i) = size(combinedCentroids, 1);
            FirstCount = i;
        end
    end
end
