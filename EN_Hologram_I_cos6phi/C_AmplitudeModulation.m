%% SLM Amplitude Modulation Pattern Generation (Checkerboard Encoding)
% Purpose: Implement |cos(3θ)| amplitude modulation using Checkerboard encoding
% Theory: Convert spatially varying amplitude to phase-flip mask using 2×2 block threshold matrix
% Author: David
% Date: 2025-11-03

clear; close all; clc;

%% ========== Parameter Settings ==========

% SLM parameters
SLM_width = 1920;
SLM_height = 1080;
pixel_size = 8e-6;

% Optical system parameters
lambda = 633e-9;
f = 300e-3;
k = 2*pi / lambda;

% Target position
x0 = 2e-3;
y0 = -2e-3;

% Amplitude modulation parameters
m = 3;  % Order of |cos(3θ)|

%% ========== Generate Coordinate Grid ==========

% Pixel coordinates
[i, j] = meshgrid(0:SLM_width-1, 0:SLM_height-1);

% Physical coordinates (origin at center)
x = (i - SLM_width/2) * pixel_size;
y = (j - SLM_height/2) * pixel_size;

% Polar coordinates
theta = atan2(y, x);

%% ========== Step 1: Generate Target Amplitude Matrix ==========

% Calculate |cos(3θ)| - spatially varying amplitude distribution
A_target = abs(cos(m * theta));  % 1920×1080 matrix, values in [0, 1]


%% ========== Step 2: Generate Checkerboard Mask ==========

% Threshold matrix (2×2) - for deterministic encoding
threshold_matrix = [0.125, 0.625; 0.875, 0.375];

% Initialize mask matrix (0 = no flip, π = flip)
amplitude_mask = zeros(SLM_height, SLM_width);

% Process each 2×2 block
for block_i = 0:959  % 960 horizontal blocks
    for block_j = 0:539  % 540 vertical blocks
        % Extract amplitude of 4 pixels in block
        i_range = (2*block_i+1):(2*block_i+2);
        j_range = (2*block_j+1):(2*block_j+2);
        A_block = mean(A_target(j_range, i_range), 'all');
        
        % Calculate duty ratio = (1 + A) / 2
        % A=0 → ratio=0.5 (half flipped)
        % A=1 → ratio=1.0 (no flip)
        ratio = (1 + A_block) / 2;
        
        % Generate mask based on threshold matrix
        for sub_i = 1:2
            for sub_j = 1:2
                if threshold_matrix(sub_j, sub_i) < ratio
                    amplitude_mask(2*block_j+sub_j, 2*block_i+sub_i) = 0;   % Keep phase
                else
                    amplitude_mask(2*block_j+sub_j, 2*block_i+sub_i) = pi;  % Flip phase by π
                end
            end
        end
    end
end

%% ========== Visualization ==========

figure('Name', 'Amplitude Modulation - Checkerboard Encoding', 'Position', [100, 100, 1000, 400]);

% Subplot 1: Target amplitude distribution
subplot(1,2,1);
imagesc(A_target);
colormap(gca, hot);
colorbar;
caxis([0, 1]);
axis equal tight;
title('Target Amplitude |cos(3θ)|');
xlabel('Pixel i');
ylabel('Pixel j');
c = colorbar;
c.Label.String = 'Amplitude';

% Subplot 2: Checkerboard mask (center 200×200 pixels)
subplot(1,2,2);
center_i = round(SLM_width/2);
center_j = round(SLM_height/2);
roi_size = 100;
roi_i = (center_i-roi_size):(center_i+roi_size-1);
roi_j = (center_j-roi_size):(center_j+roi_size-1);
imagesc(roi_i, roi_j, amplitude_mask(roi_j, roi_i)/pi);
colormap(gca, gray(256));
colorbar;
caxis([0, 1]);
axis equal tight;
title('Checkerboard Mask (Center 200×200)');
xlabel('Pixel i');
ylabel('Pixel j');
c = colorbar;
c.Ticks = [0, 1];
c.TickLabels = {'0', 'π'};
c.Label.String = 'Phase Flip';

%% ========== Save Results ==========

% Create data folder (if it doesn't exist)
if ~exist('data', 'dir')
    mkdir('data');
end

% Save mask image (for visualization)
mask_image = uint8(amplitude_mask / pi * 255);  % 0→0, π→255
imwrite(mask_image, 'data\amplitude_mask.png');

% Save data for subsequent use
save('data\amplitude_data.mat', 'amplitude_mask', 'A_target', ...
     'theta', 'm', ...
     'SLM_width', 'SLM_height', 'pixel_size', ...
     'lambda', 'f', 'k', 'x0', 'y0');

