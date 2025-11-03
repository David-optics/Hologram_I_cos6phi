%% SLM Hologram Synthesis
% Purpose: Synthesize final SLM hologram by combining grating, phase modulation, and amplitude modulation
% Theory: Phase superposition Φ_final = Φ_grating + Φ_phase + Φ_amplitude (mod 2π)
% Author: David
% Date: 2025-11-04

clear; close all; clc;

%% ========== Parameter Selection ==========

% Select amplitude modulation version
use_gaussian_aperture = true;  % true: use Gaussian aperture, false: without aperture

%% ========== Load Data ==========
% 1. Load grating data
grating_data = load('data\grating_data.mat');
Phi_grating = grating_data.phase_wrapped;

% 2. Load phase modulation data
phase_data = load('data\phase_data.mat');
Phi_phase = phase_data.phase_pattern;

% 3. Load amplitude modulation data
if use_gaussian_aperture
    amplitude_data = load('data\amplitude_data_gaussian.mat');
    Phi_amplitude = amplitude_data.amplitude_mask_gaussian;
else
    amplitude_data = load('data\amplitude_data.mat');
    Phi_amplitude = amplitude_data.amplitude_mask;
end

% Parameters (loaded from data file)
SLM_width = grating_data.SLM_width;
SLM_height = grating_data.SLM_height;
pixel_size = grating_data.pixel_size;
lambda = grating_data.lambda;
f = grating_data.f;
x0 = grating_data.x0;
y0 = grating_data.y0;

%% ========== Phase Superposition ==========

% Combine three phase components and take modulo
Phi_final = mod(Phi_grating + Phi_phase + Phi_amplitude, 2*pi);

%% ========== Convert to 8-bit Image ==========


% Map phase [0, 2π) to grayscale [0, 255]
hologram_image = uint8(Phi_final / (2*pi) * 255);

%% ========== Visualization ==========

figure('Name', 'Hologram Synthesis', 'Position', [100, 100, 1200, 500]);

center_i = round(SLM_width/2);
center_j = round(SLM_height/2);
roi_size = 100;
roi_i = (center_i-roi_size):(center_i+roi_size-1);
roi_j = (center_j-roi_size):(center_j+roi_size-1);

% Subplot 1: Final hologram (complete)
subplot(1,2,1);
imagesc(Phi_final);
colormap(gca, gray(256));
colorbar;
caxis([0, 2*pi]);
axis equal tight;
if use_gaussian_aperture
    title('Final Hologram Φ_{final} (with Gaussian Aperture)');
else
    title('Final Hologram Φ_{final} (without Aperture)');
end
xlabel('Pixel i');
ylabel('Pixel j');
c = colorbar;
c.Label.String = 'Phase (rad)';
c.Ticks = [0, pi/2, pi, 3*pi/2, 2*pi];
c.TickLabels = {'0', 'π/2', 'π', '3π/2', '2π'};

% Subplot 2: Final hologram (center magnified)
subplot(1,2,2);
imagesc(roi_i, roi_j, Phi_final(roi_j, roi_i));
colormap(gca, gray(256));
colorbar;
caxis([0, 2*pi]);
axis equal tight;
title('Final Hologram Φ_{final} (Center 200×200)');
xlabel('Pixel i');
ylabel('Pixel j');
c = colorbar;
c.Label.String = 'Phase (rad)';
c.Ticks = [0, pi/2, pi, 3*pi/2, 2*pi];
c.TickLabels = {'0', 'π/2', 'π', '3π/2', '2π'};

%% ========== Save Results ==========
% Create data folder (if it doesn't exist)
if ~exist('data', 'dir')
    mkdir('data');
end

% Determine file name suffix
if use_gaussian_aperture
    suffix = '_gaussian';
else
    suffix = '_no_aperture';
end

% Save hologram image
filename_image = ['data\hologram_final', suffix, '.png'];
imwrite(hologram_image, filename_image);

% Save data
filename_data = ['data\hologram_data', suffix, '.mat'];
save(filename_data, 'Phi_final', 'hologram_image', ...
     'Phi_grating', 'Phi_phase', 'Phi_amplitude', ...
     'use_gaussian_aperture', ...
     'SLM_width', 'SLM_height', 'pixel_size', ...
     'lambda', 'f', 'x0', 'y0');
