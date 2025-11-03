%% SLM相位调制图生成
% 目的：生成六瓣相位调制图案 cos(3θ)，并与光栅叠加
% 原理：二值相位 (0 或 π) 表示电场的正负符号
% 作者：David
% 日期：2025-11-03

clear; close all; clc;

%% ========== 参数设置 ==========

% SLM参数
SLM_width = 1920;
SLM_height = 1080;
pixel_size = 8e-6;

% 光学系统参数
lambda = 633e-9;
f = 300e-3;
k = 2*pi / lambda;

% 目标位置
x0 = 2e-3;
y0 = -2e-3;

% 相位调制参数
m = 3;  % cos(3θ) 的阶数（六瓣）

%% ========== 加载光栅数据 ==========

% 加载 Grating.m 生成的数据
load('data\grating_data.mat', 'phase_wrapped', 'grating_image', 'x', 'y');

% 极坐标
r = sqrt(x.^2 + y.^2);
theta = atan2(y, x);  % 范围 [-π, π]

%% ========== 生成相位调制图案 ==========

% 计算 cos(3θ)
cos_3theta = cos(m * theta);

% 生成二值相位调制：sign(cos(3θ))
% cos(3θ) ≥ 0 → 相位 = 0
% cos(3θ) < 0  → 相位 = π
phase_pattern = zeros(size(theta));
phase_pattern(cos_3theta < 0) = pi;

% 转换为灰度值 [0, 255]
phase_pattern_normalized = phase_pattern / (2*pi);
pattern_image = uint8(phase_pattern_normalized * 255);

%% ========== 叠加：光栅 + 相位调制 ==========

phase_combined = mod(phase_wrapped + phase_pattern, 2*pi);
combined_image = uint8(phase_combined / (2*pi) * 255);

%% ========== 可视化 ==========

figure('Name', '相位调制图案', 'Position', [100, 100, 1000, 400]);

% 子图1：相位调制图案（0或π）
subplot(1,2,1);
imagesc(pattern_image);
colormap(gca, gray(256));
colorbar;
caxis([0, 255]);
axis equal tight;
title('相位调制图案');
xlabel('像素 i');
ylabel('像素 j');
c = colorbar;
c.Ticks = [0, 127.5, 255];
c.TickLabels = {'0', 'π', '2π'};
c.Label.String = '相位';

% 子图2：叠加后的全息图
subplot(1,2,2);
imagesc(combined_image);
colormap(gca, gray(256));
colorbar;
caxis([0, 255]);
axis equal tight;
title('光栅 + 相位调制');
xlabel('像素 i');
ylabel('像素 j');
c = colorbar;
c.Ticks = [0, 127.5, 255];
c.TickLabels = {'0', 'π', '2π'};
c.Label.String = '相位';

%% ========== 保存结果 ==========

% 创建data文件夹（如果不存在）
if ~exist('data', 'dir')
    mkdir('data');
end

% 保存图像
imwrite(pattern_image, 'data\phase_pattern_only.png');
imwrite(combined_image, 'data\phase_pattern_combined.png');

% 保存数据供后续使用
save('data\phase_data.mat', 'phase_pattern', 'pattern_image', ...
     'phase_combined', 'combined_image', ...
     'theta', 'cos_3theta', 'm', ...
     'SLM_width', 'SLM_height', 'pixel_size', ...
     'lambda', 'f', 'k', 'x0', 'y0');
