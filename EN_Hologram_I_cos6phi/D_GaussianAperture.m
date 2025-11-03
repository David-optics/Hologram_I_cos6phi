%% SLM Gaussian Aperture
% Purpose: Add a Gaussian aperture to existing amplitude modulation to limit SLM's effective working area
% Theory: Directly multiply Gaussian aperture with existing Checkerboard mask (as additional phase modulation)
% Note: Implement soft boundaries through superimposed Gaussian phase modulation instead of re-encoding
% Author: David
% Date: 2025-11-03

clear; close all; clc;

%% ========== Load Previous Data ==========
data = load('data\amplitude_data.mat');
amplitude_mask_no_aperture = data.amplitude_mask;  % Mask without aperture
A_target_no_aperture = data.A_target;  % Amplitude without aperture

% Parameters (loaded from data file)
SLM_width = data.SLM_width;
SLM_height = data.SLM_height;
pixel_size = data.pixel_size;
lambda = data.lambda;
f = data.f;
k = data.k;
x0 = data.x0;
y0 = data.y0;
m = data.m;

% Gaussian aperture parameters
w0 = 1e-3;  % Beam waist (m)

%% ========== Generate Coordinate Grid ==========

% Pixel coordinates
[i, j] = meshgrid(0:SLM_width-1, 0:SLM_height-1);

% Physical coordinates (origin at center)
x = (i - SLM_width/2) * pixel_size;
y = (j - SLM_height/2) * pixel_size;

% Polar coordinates
r = sqrt(x.^2 + y.^2);
theta = atan2(y, x);

%% ========== Generate Gaussian Aperture ==========

% Gaussian aperture function (intensity attenuation)
gaussian_aperture = exp(-r.^2 / w0^2);

% Target amplitude for visualization (with aperture)
A_target_with_aperture = A_target_no_aperture .* gaussian_aperture;

%% ========== Apply Gaussian Aperture (Direct Mask Operation) ==========

% Method: Set mask to zero in edge regions (where Gaussian attenuation is significant)
% Define effective region threshold (keep areas where Gaussian aperture > threshold)
aperture_threshold = 0.01;  % Keep regions with intensity above 1%

% Generate mask with aperture (zero at edges)
amplitude_mask_gaussian = amplitude_mask_no_aperture;  % Copy original mask
amplitude_mask_gaussian(gaussian_aperture < aperture_threshold) = 0;  % Clear edges

% Count valid pixels
valid_pixels = sum(gaussian_aperture(:) >= aperture_threshold);
total_pixels = numel(gaussian_aperture);

%% ========== Visualization ==========

figure('Name', 'Gaussian Aperture + Amplitude Modulation', 'Position', [100, 100, 1200, 400]);

center_i = round(SLM_width/2);
center_j = round(SLM_height/2);

% Subplot 1: Gaussian aperture
subplot(1,2,1);
imagesc(gaussian_aperture);
colormap(gca, hot);
colorbar;
caxis([0, 1]);
axis equal tight;
title(sprintf('Gaussian Aperture (w₀=%.1f mm, Threshold=%.1f%%)', w0*1e3, aperture_threshold*100));
xlabel('Pixel i');
ylabel('Pixel j');
% Add contours
hold on;
contour(gaussian_aperture, [aperture_threshold, aperture_threshold], 'b-', 'LineWidth', 2);  % Threshold line
contour(gaussian_aperture, [0.37, 0.37], 'w--', 'LineWidth', 1.5);  % 1/e² line
legend('Threshold Boundary (1%)', '1/e² (37%)', 'Location', 'southeast');
hold off;

% Subplot 2: Checkerboard mask (with Gaussian aperture, center magnified)
subplot(1,2,2);
roi_size = 100;
roi_i = (center_i-roi_size):(center_i+roi_size-1);
roi_j = (center_j-roi_size):(center_j+roi_size-1);
imagesc(roi_i, roi_j, amplitude_mask_gaussian(roi_j, roi_i)/pi);
colormap(gca, gray(256));
colorbar;
caxis([0, 1]);
axis equal tight;
title(sprintf('Checkerboard Mask (Center 200×200)\nValid Pixels: %.1f%%', valid_pixels/total_pixels*100));
xlabel('Pixel i');
ylabel('Pixel j');
c = colorbar;
c.Ticks = [0, 1];
c.TickLabels = {'0', 'π'};

%% ========== Save Results ==========

% Create data folder (if it doesn't exist)
if ~exist('data', 'dir')
    mkdir('data');
end

% Save mask image
mask_image = uint8(amplitude_mask_gaussian / pi * 255);
imwrite(mask_image, 'data\amplitude_mask_gaussian.png');

% Save data for subsequent use
save('data\amplitude_data_gaussian.mat', 'amplitude_mask_gaussian', 'A_target_with_aperture', ...
     'gaussian_aperture', 'w0', 'aperture_threshold', ...
     'amplitude_mask_no_aperture', 'A_target_no_aperture', ...  % Keep original data
     'SLM_width', 'SLM_height', 'pixel_size', ...
     'lambda', 'f', 'k', 'x0', 'y0', 'm');