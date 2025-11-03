%% CCD Imaging Simulation Script
% Purpose: Simulate intensity distribution at CCD plane in 4f system using Fourier optics
% Theory: E_CCD = FFT{E_incident * exp(iΦ_final)}, I_CCD = |E_CCD|²
% Author: Updated for Dewei
% Date: 2025-11-04

clear; close all; clc;

%% ========== Parameter Selection ==========

% Select hologram version to simulate
use_gaussian_aperture = true;  % true: use Gaussian aperture, false: without aperture

%% ========== Load Hologram Data ==========

% Load hologram data
if use_gaussian_aperture
    hologram_data = load('data\hologram_data_gaussian.mat');
else
    hologram_data = load('data\hologram_data_no_aperture.mat');
end

% Extract hologram phase
Phi_final = hologram_data.Phi_final;  % Final phase matrix [0, 2π)

% Extract system parameters
SLM_width = hologram_data.SLM_width;      % 1920
SLM_height = hologram_data.SLM_height;    % 1080
pixel_size = hologram_data.pixel_size;    % 8e-6 m
lambda = hologram_data.lambda;            % 633e-9 m
f = hologram_data.f;                      % 300e-3 m
x0 = hologram_data.x0;                    % 2e-3 m
y0 = hologram_data.y0;                    % -2e-3 m

%% ========== Generate Coordinate Grid ==========

% SLM plane coordinates (physical coordinates, origin at center)
[i, j] = meshgrid(0:SLM_width-1, 0:SLM_height-1);
x_SLM = (i - SLM_width/2) * pixel_size;   % SLM x coordinate (m)
y_SLM = (j - SLM_height/2) * pixel_size;  % SLM y coordinate (m)
r_SLM = sqrt(x_SLM.^2 + y_SLM.^2);        % Distance from center

%% ========== Generate Incident Field ==========

% Gaussian beam parameters
w0 = 1e-3;  % Beam waist 1 mm

% Incident field amplitude (Gaussian distribution)
E_incident = exp(-r_SLM.^2 / w0^2);

% Normalize
E_incident = E_incident / max(E_incident(:));

%% ========== Apply SLM Phase Modulation ==========

% Field after SLM modulation
E_SLM = E_incident .* exp(1i * Phi_final);

%% ========== Fourier Transform to CCD Plane ==========

% 2D FFT (using fftshift to center zero frequency)
E_CCD_raw = fftshift(fft2(ifftshift(E_SLM)));

% CCD plane coordinates (mapping frequency domain to physical coordinates)
% Frequency sampling intervals: Δf_x = 1/(N_x * Δx), Δf_y = 1/(N_y * Δy)
df_x = 1 / (SLM_width * pixel_size);   % Frequency spacing in x (1/m)
df_y = 1 / (SLM_height * pixel_size);  % Frequency spacing in y (1/m)

% Frequency coordinates
[freq_i, freq_j] = meshgrid(0:SLM_width-1, 0:SLM_height-1);
f_x = (freq_i - SLM_width/2) * df_x;   % x-direction frequency (1/m)
f_y = (freq_j - SLM_height/2) * df_y;  % y-direction frequency (1/m)

% Fourier optics relation: x_CCD = λ*f*f_x, y_CCD = λ*f*f_y
x_CCD = lambda * f * f_x;  % CCD x coordinate (m)
y_CCD = lambda * f * f_y;  % CCD y coordinate (m)

% Calculate CCD intensity
I_CCD = abs(E_CCD_raw).^2;

% Normalize
I_CCD = I_CCD / max(I_CCD(:));

%% ========== Extract Target Position ROI ==========

% ROI parameters: window around target position (x0, y0)
roi_size = 0.5e-3;  % ROI half-width: ±0.5 mm

% Find indices closest to target position
[~, idx_x0] = min(abs(x_CCD(1,:) - x0));
[~, idx_y0] = min(abs(y_CCD(:,1) - y0));

% Find indices corresponding to ROI boundaries
[~, idx_x_min] = min(abs(x_CCD(1,:) - (x0 - roi_size)));
[~, idx_x_max] = min(abs(x_CCD(1,:) - (x0 + roi_size)));
[~, idx_y_min] = min(abs(y_CCD(:,1) - (y0 - roi_size)));
[~, idx_y_max] = min(abs(y_CCD(:,1) - (y0 + roi_size)));

% Extract ROI
x_ROI = x_CCD(idx_y_min:idx_y_max, idx_x_min:idx_x_max);
y_ROI = y_CCD(idx_y_min:idx_y_max, idx_x_min:idx_x_max);
I_ROI = I_CCD(idx_y_min:idx_y_max, idx_x_min:idx_x_max);

%% ========== Generate Theoretical Pattern ==========

% Polar coordinates centered at target position
x_rel = x_ROI - x0;  % Relative x coordinate
y_rel = y_ROI - y0;  % Relative y coordinate
r_ROI = sqrt(x_rel.^2 + y_rel.^2);
theta_ROI = atan2(y_rel, x_rel);

% Theoretical intensity distribution: I ∝ cos²(3θ)
I_theory = cos(3 * theta_ROI).^2;

% Add Gaussian envelope (simulate finite spot size)
spot_size = 0.1e-3;  % Characteristic spot size 0.1 mm
gaussian_envelope = exp(-r_ROI.^2 / (2 * spot_size^2));
I_theory = I_theory .* gaussian_envelope;

% Normalize
I_theory = I_theory / max(I_theory(:));

%% ========== Visualization ==========

figure('Name', 'CCD Imaging Simulation', 'Position', [100, 100, 1600, 800]);

% Subplot 1: Complete CCD plane (logarithmic scale, showing all diffraction orders)
subplot(2,2,1);
% Log scale, set lower limit to enhance intensity differences
I_CCD_log = log10(I_CCD + 1e-6);  % Add small value to avoid log(0)
imagesc(x_CCD(1,:)*1e3, y_CCD(:,1)*1e3, I_CCD_log);
axis equal tight;
colormap(gca, hot);
colorbar;
xlabel('x (mm)');
ylabel('y (mm)');
title('Complete CCD Plane (log_{10} I)');
c = colorbar;
c.Label.String = 'log_{10}(Normalized Intensity)';
hold on;
% Mark target position
plot(x0*1e3, y0*1e3, 'g+', 'MarkerSize', 20, 'LineWidth', 2);
rectangle('Position', [(x0-roi_size)*1e3, (y0-roi_size)*1e3, 2*roi_size*1e3, 2*roi_size*1e3], ...
          'EdgeColor', 'g', 'LineWidth', 2);
text(x0*1e3+0.5, y0*1e3+0.5, 'Target', 'Color', 'g', 'FontSize', 10);
hold off;

% Subplot 2: Complete CCD plane (linear scale)
subplot(2,2,2);
imagesc(x_CCD(1,:)*1e3, y_CCD(:,1)*1e3, I_CCD);
axis equal tight;
colormap(gca, hot);
colorbar;
caxis([0, 1]);
xlabel('x (mm)');
ylabel('y (mm)');
title('Complete CCD Plane (linear I)');
c = colorbar;
c.Label.String = 'Normalized Intensity';
hold on;
plot(x0*1e3, y0*1e3, 'g+', 'MarkerSize', 20, 'LineWidth', 2);
rectangle('Position', [(x0-roi_size)*1e3, (y0-roi_size)*1e3, 2*roi_size*1e3, 2*roi_size*1e3], ...
          'EdgeColor', 'g', 'LineWidth', 2);
hold off;

% Subplot 3: Target position ROI (simulation result)
subplot(2,2,3);
imagesc(x_ROI(1,:)*1e3, y_ROI(:,1)*1e3, I_ROI);
axis equal tight;
colormap(gca, hot);
colorbar;
caxis([0, 1]);
xlabel('x (mm)');
ylabel('y (mm)');
title(sprintf('ROI Simulation: (%.1f, %.1f) mm', x0*1e3, y0*1e3));
c = colorbar;
c.Label.String = 'Normalized Intensity';

% Subplot 4: Target position ROI (theoretical reference)
subplot(2,2,4);
imagesc(x_ROI(1,:)*1e3, y_ROI(:,1)*1e3, I_theory);
axis equal tight;
colormap(gca, hot);
colorbar;
caxis([0, 1]);
xlabel('x (mm)');
ylabel('y (mm)');
title('ROI Theory: I ∝ cos²(3φ)');
c = colorbar;
c.Label.String = 'Normalized Intensity';

%% ========== Save Results ==========

% Save image
if use_gaussian_aperture
    saveas(gcf, 'data\CCD_simulation_gaussian.png');
else
    saveas(gcf, 'data\CCD_simulation_no_aperture.png');
end
