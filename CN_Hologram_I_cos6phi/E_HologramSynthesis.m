%% SLM全息图合成
% 目的：将光栅、相位调制、振幅调制三个模块合成为最终的SLM全息图
% 原理：相位叠加 Φ_final = Φ_grating + Φ_phase + Φ_amplitude (mod 2π)
% 作者：David
% 日期：2025-11-04

clear; close all; clc;

%% ========== 参数选择 ==========

% 选择振幅调制版本
use_gaussian_aperture = true;  % true: 使用高斯光阑, false: 不使用

%% ========== 加载数据 ==========
% 1. 加载光栅数据
grating_data = load('data\grating_data.mat');
Phi_grating = grating_data.phase_wrapped;

% 2. 加载相位调制数据
phase_data = load('data\phase_data.mat');
Phi_phase = phase_data.phase_pattern;

% 3. 加载振幅调制数据
if use_gaussian_aperture
    amplitude_data = load('data\amplitude_data_gaussian.mat');
    Phi_amplitude = amplitude_data.amplitude_mask_gaussian;
else
    amplitude_data = load('data\amplitude_data.mat');
    Phi_amplitude = amplitude_data.amplitude_mask;
end

% 提取参数
SLM_width = grating_data.SLM_width;
SLM_height = grating_data.SLM_height;
pixel_size = grating_data.pixel_size;
lambda = grating_data.lambda;
f = grating_data.f;
x0 = grating_data.x0;
y0 = grating_data.y0;

%% ========== 相位叠加 ==========

% 叠加三个相位分量并取模
Phi_final = mod(Phi_grating + Phi_phase + Phi_amplitude, 2*pi);

%% ========== 转换为8-bit图像 ==========


% 将相位 [0, 2π) 映射到灰度 [0, 255]
hologram_image = uint8(Phi_final / (2*pi) * 255);

%% ========== 可视化 ==========

figure('Name', '全息图合成', 'Position', [100, 100, 1200, 500]);

center_i = round(SLM_width/2);
center_j = round(SLM_height/2);
roi_size = 100;
roi_i = (center_i-roi_size):(center_i+roi_size-1);
roi_j = (center_j-roi_size):(center_j+roi_size-1);

% 子图1：最终全息图（完整）
subplot(1,2,1);
imagesc(Phi_final);
colormap(gca, gray(256));
colorbar;
caxis([0, 2*pi]);
axis equal tight;
if use_gaussian_aperture
    title('最终全息图 Φ_{final} (带高斯光阑)');
else
    title('最终全息图 Φ_{final} (无光阑)');
end
xlabel('像素 i');
ylabel('像素 j');
c = colorbar;
c.Label.String = '相位 (rad)';
c.Ticks = [0, pi/2, pi, 3*pi/2, 2*pi];
c.TickLabels = {'0', 'π/2', 'π', '3π/2', '2π'};

% 子图2：最终全息图（中心放大）
subplot(1,2,2);
imagesc(roi_i, roi_j, Phi_final(roi_j, roi_i));
colormap(gca, gray(256));
colorbar;
caxis([0, 2*pi]);
axis equal tight;
title('最终全息图 Φ_{final} (中心200×200)');
xlabel('像素 i');
ylabel('像素 j');
c = colorbar;
c.Label.String = '相位 (rad)';
c.Ticks = [0, pi/2, pi, 3*pi/2, 2*pi];
c.TickLabels = {'0', 'π/2', 'π', '3π/2', '2π'};

%% ========== 保存结果 ==========
% 创建data文件夹（如果不存在）
if ~exist('data', 'dir')
    mkdir('data');
end

% 确定文件名后缀
if use_gaussian_aperture
    suffix = '_gaussian';
else
    suffix = '_no_aperture';
end

% 保存全息图图像
filename_image = ['data\hologram_final', suffix, '.png'];
imwrite(hologram_image, filename_image);

% 保存数据
filename_data = ['data\hologram_data', suffix, '.mat'];
save(filename_data, 'Phi_final', 'hologram_image', ...
     'Phi_grating', 'Phi_phase', 'Phi_amplitude', ...
     'use_gaussian_aperture', ...
     'SLM_width', 'SLM_height', 'pixel_size', ...
     'lambda', 'f', 'x0', 'y0');
