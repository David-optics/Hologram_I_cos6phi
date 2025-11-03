%% SLM Grating Pattern Generation Script
% Purpose: Generate linear phase grating to diffract light spot to CCD target position (2, -2) mm
% Theory: Using wave vector representation phi = kx*x' + ky*y' with pixel optimization
% Author: David
% Date: 2025-11-03

clear; close all; clc;

%% ========== Parameter Setup ==========

% SLM Parameters
SLM_width = 1920;           % pixels
SLM_height = 1080;          % pixels
pixel_size = 8e-6;          % pixel size (m)
bit_depth = 8;              % 8-bit grayscale
gray_levels = 2^bit_depth;  % 256

% Optical System Parameters
lambda = 633e-9;            % wavelength (m) - He-Ne laser
f = 300e-3;                 % lens focal length (m)
k = 2*pi / lambda;          % wave number (rad/m)

% Target Position (on CCD)
x0 = 2e-3;                  % target x position (m) = 2 mm
y0 = -2e-3;                 % target y position (m) = -2 mm

%% ========== Grating Parameter Calculation ==========

% Theoretical wave vector components (rad/m)
kx_theory = k * x0 / f;
ky_theory = k * y0 / f;

% Theoretical periods
Tx_theory = 2*pi / abs(kx_theory);
Ty_theory = 2*pi / abs(ky_theory);
Tx_pixel_theory = Tx_theory / pixel_size;
Ty_pixel_theory = Ty_theory / pixel_size;

%% ========== Pixelization Optimization ==========

% Use nearest integer period
Tx_pixel = round(Tx_pixel_theory);
Ty_pixel = round(Ty_pixel_theory);

% Actual wave vector components (considering pixelization)
kx_actual = 2*pi / (Tx_pixel * pixel_size);
ky_actual = -2*pi / (Ty_pixel * pixel_size);  % Note the negative sign

% Actual spot position
x_actual = (kx_actual / k) * f;
y_actual = (ky_actual / k) * f;

% Check sampling theorem
min_period_pixels = min([Tx_pixel, Ty_pixel]);
if min_period_pixels < 2
    warning('Grating period < 2 pixels, violates sampling theorem!');
elseif min_period_pixels < 4
    warning('Grating period too small (%d pixels), may affect diffraction efficiency.', min_period_pixels);
end

%% ========== Generate Coordinate Grid ==========

% Generate pixel coordinates (0 to N-1)
[i, j] = meshgrid(0:SLM_width-1, 0:SLM_height-1);

% Convert to physical coordinates (m), center at origin
x = (i - SLM_width/2) * pixel_size;
y = (j - SLM_height/2) * pixel_size;

%% ========== Generate Grating Phase ==========

% Generate linear phase grating using physical coordinates: phi(x,y) = kx*x + ky*y
phase_grating = kx_actual * x + ky_actual * y;
phase_wrapped = mod(phase_grating, 2*pi);

% Convert to grayscale values [0, 255]
phase_normalized = phase_wrapped / (2*pi);
gray_float = phase_normalized * 255;
gray_float = min(max(gray_float, 0), 255);
grating_image = uint8(round(gray_float));

% Generate theoretical version (for comparison only)
phase_theory = kx_theory * x + ky_theory * y;
phase_theory_wrapped = mod(phase_theory, 2*pi);
grating_theory = uint8(round(phase_theory_wrapped / (2*pi) * 255));

%% ========== Visualization ==========

figure('Name', 'SLM Grating Pattern', 'Position', [100, 100, 1000, 400]);

% Subplot 1: Full grating pattern
subplot(1,2,1);
imagesc(grating_image);
colormap(gray(256));
colorbar;
caxis([0, 255]);
axis equal tight;
title(sprintf('Full Grating Pattern (%dx%d)', SLM_width, SLM_height));
xlabel('Pixel i');
ylabel('Pixel j');
% Set colorbar labels to phase
c = colorbar;
c.Ticks = [0, 127.5, 255];
c.TickLabels = {'0', 'π', '2π'};
c.Label.String = 'Phase';

% Subplot 2: Center region zoom
subplot(1,2,2);
center_size = 100;  % Display center ±100 pixels
i_center = round(SLM_width/2);
j_center = round(SLM_height/2);
roi_i = max(1, i_center-center_size):min(SLM_width, i_center+center_size);
roi_j = max(1, j_center-center_size):min(SLM_height, j_center+center_size);
imagesc(roi_i, roi_j, grating_image(roi_j, roi_i));
colormap(gray(256));
colorbar;
caxis([0, 255]);
axis equal tight;
title('Center Region Zoom (200x200 pixels)');
xlabel('Pixel i');
ylabel('Pixel j');
% Set colorbar labels to phase
c = colorbar;
c.Ticks = [0, 127.5, 255];
c.TickLabels = {'0', 'π', '2π'};
c.Label.String = 'Phase';
% Mark period
hold on;
plot([i_center, i_center+Tx_pixel], [j_center, j_center], 'r-', 'LineWidth', 2);
text(i_center+Tx_pixel/2, j_center-10, sprintf('T=%d pix', Tx_pixel), ...
     'Color', 'r', 'FontSize', 10, 'HorizontalAlignment', 'center', 'BackgroundColor', 'w');
hold off;

%% ========== Save Results ==========

% Save images
imwrite(grating_image, 'data\grating_actual.png');
imwrite(grating_theory, 'data\grating_theory.png');

% Save data for subsequent use
save('data\grating_data.mat', 'phase_wrapped', 'grating_image', ...
     'kx_actual', 'ky_actual', 'x', 'y', ...
     'SLM_width', 'SLM_height', 'pixel_size', ...
     'lambda', 'f', 'k', 'x0', 'y0');
