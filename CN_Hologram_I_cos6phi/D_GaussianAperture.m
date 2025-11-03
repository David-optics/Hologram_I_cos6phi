%% SLM高斯光阑
% 目的：为已有的振幅调制添加高斯光阑，限制SLM的有效工作区域
% 原理：直接在已生成的 Checkerboard 掩膜上乘以高斯光阑（作为额外的相位调制）
% 说明：不重新编码，而是通过叠加高斯相位调制来实现软边界
% 作者：David
% 日期：2025-11-03

clear; close all; clc;

%% ========== 加载之前的数据 ==========
data = load('data\amplitude_data.mat');
amplitude_mask_no_aperture = data.amplitude_mask;  % 无光阑的掩膜
A_target_no_aperture = data.A_target;  % 无光阑的振幅

% 参数（从数据文件加载）
SLM_width = data.SLM_width;
SLM_height = data.SLM_height;
pixel_size = data.pixel_size;
lambda = data.lambda;
f = data.f;
k = data.k;
x0 = data.x0;
y0 = data.y0;
m = data.m;

% 高斯光阑参数
w0 = 1e-3;  % 束腰 (m)

%% ========== 生成坐标网格 ==========

% 像素坐标
[i, j] = meshgrid(0:SLM_width-1, 0:SLM_height-1);

% 物理坐标（中心为原点）
x = (i - SLM_width/2) * pixel_size;
y = (j - SLM_height/2) * pixel_size;

% 极坐标
r = sqrt(x.^2 + y.^2);
theta = atan2(y, x);

%% ========== 生成高斯光阑 ==========

% 高斯光阑函数（强度衰减）
gaussian_aperture = exp(-r.^2 / w0^2);

% 用于可视化的目标振幅（加光阑后）
A_target_with_aperture = A_target_no_aperture .* gaussian_aperture;

%% ========== 应用高斯光阑（直接对掩膜操作）==========

% 方法：在边缘区域（高斯衰减明显处）将掩膜清零
% 定义有效区域阈值（保留高斯光阑 > threshold 的区域）
aperture_threshold = 0.01;  % 保留 1% 以上强度的区域

% 生成带光阑的掩膜（边缘清零）
amplitude_mask_gaussian = amplitude_mask_no_aperture;  % 复制原掩膜
amplitude_mask_gaussian(gaussian_aperture < aperture_threshold) = 0;  % 边缘清零

% 统计有效像素数
valid_pixels = sum(gaussian_aperture(:) >= aperture_threshold);
total_pixels = numel(gaussian_aperture);

%% ========== 可视化 ==========

figure('Name', '高斯光阑 + 振幅调制', 'Position', [100, 100, 1200, 400]);

center_i = round(SLM_width/2);
center_j = round(SLM_height/2);

% 子图1：高斯光阑
subplot(1,2,1);
imagesc(gaussian_aperture);
colormap(gca, hot);
colorbar;
caxis([0, 1]);
axis equal tight;
title(sprintf('高斯光阑 (w₀=%.1f mm, 阈值=%.1f%%)', w0*1e3, aperture_threshold*100));
xlabel('像素 i');
ylabel('像素 j');
% 标注等高线
hold on;
contour(gaussian_aperture, [aperture_threshold, aperture_threshold], 'b-', 'LineWidth', 2);  % 阈值线
contour(gaussian_aperture, [0.37, 0.37], 'w--', 'LineWidth', 1.5);  % 1/e² 线
legend('阈值边界 (1%)', '1/e² (37%)', 'Location', 'southeast');
hold off;

% 子图2：Checkerboard掩膜（含高斯光阑，中心放大）
subplot(1,2,2);
roi_size = 100;
roi_i = (center_i-roi_size):(center_i+roi_size-1);
roi_j = (center_j-roi_size):(center_j+roi_size-1);
imagesc(roi_i, roi_j, amplitude_mask_gaussian(roi_j, roi_i)/pi);
colormap(gca, gray(256));
colorbar;
caxis([0, 1]);
axis equal tight;
title(sprintf('Checkerboard掩膜（中心200×200）\n有效像素: %.1f%%', valid_pixels/total_pixels*100));
xlabel('像素 i');
ylabel('像素 j');
c = colorbar;
c.Ticks = [0, 1];
c.TickLabels = {'0', 'π'};

%% ========== 保存结果 ==========

% 创建data文件夹（如果不存在）
if ~exist('data', 'dir')
    mkdir('data');
end

% 保存掩膜图像
mask_image = uint8(amplitude_mask_gaussian / pi * 255);
imwrite(mask_image, 'data\amplitude_mask_gaussian.png');

% 保存数据
save('data\amplitude_data_gaussian.mat', 'amplitude_mask_gaussian', 'A_target_with_aperture', ...
     'gaussian_aperture', 'w0', 'aperture_threshold', ...
     'amplitude_mask_no_aperture', 'A_target_no_aperture', ...  % 保留原始数据
     'SLM_width', 'SLM_height', 'pixel_size', ...
     'lambda', 'f', 'k', 'x0', 'y0', 'm');