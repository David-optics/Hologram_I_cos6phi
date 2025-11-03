%% SLM振幅调制图生成（Checkerboard编码）
% 目的：使用Checkerboard编码实现 |cos(3θ)| 振幅调制
% 原理：通过2×2块的阈值矩阵编码，将空间变化的振幅转换为相位翻转掩膜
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

% 振幅调制参数
m = 3;  % |cos(3θ)| 的阶数

%% ========== 生成坐标网格 ==========

% 像素坐标
[i, j] = meshgrid(0:SLM_width-1, 0:SLM_height-1);

% 物理坐标（中心为原点）
x = (i - SLM_width/2) * pixel_size;
y = (j - SLM_height/2) * pixel_size;

% 极坐标
theta = atan2(y, x);

%% ========== Step 1: 生成目标振幅矩阵 ==========

% 计算 |cos(3θ)| - 空间变化的振幅分布
A_target = abs(cos(m * theta));  % 1920×1080 矩阵，值在 [0, 1]


%% ========== Step 2: 生成Checkerboard掩膜 ==========

% 阈值矩阵（2×2）- 用于确定性编码
threshold_matrix = [0.125, 0.625; 0.875, 0.375];

% 初始化掩膜矩阵（0 = 不翻转，π = 翻转）
amplitude_mask = zeros(SLM_height, SLM_width);

% 对每个2×2块进行处理
for block_i = 0:959  % 960 个水平块
    for block_j = 0:539  % 540 个垂直块
        % 提取块内4个像素的振幅
        i_range = (2*block_i+1):(2*block_i+2);
        j_range = (2*block_j+1):(2*block_j+2);
        A_block = mean(A_target(j_range, i_range), 'all');
        
        % 计算占空比 ratio = (1 + A) / 2
        % A=0 → ratio=0.5（一半翻转）
        % A=1 → ratio=1.0（全不翻转）
        ratio = (1 + A_block) / 2;
        
        % 根据阈值矩阵生成掩膜
        for sub_i = 1:2
            for sub_j = 1:2
                if threshold_matrix(sub_j, sub_i) < ratio
                    amplitude_mask(2*block_j+sub_j, 2*block_i+sub_i) = 0;   % 保持相位
                else
                    amplitude_mask(2*block_j+sub_j, 2*block_i+sub_i) = pi;  % 翻转π
                end
            end
        end
    end
end

%% ========== 可视化 ==========

figure('Name', '振幅调制 - Checkerboard编码', 'Position', [100, 100, 1000, 400]);

% 子图1：目标振幅分布
subplot(1,2,1);
imagesc(A_target);
colormap(gca, hot);
colorbar;
caxis([0, 1]);
axis equal tight;
title('目标振幅 |cos(3θ)|');
xlabel('像素 i');
ylabel('像素 j');
c = colorbar;
c.Label.String = '振幅';

% 子图2：Checkerboard掩膜（中心放大200×200像素）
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
title('Checkerboard掩膜（中心200×200）');
xlabel('像素 i');
ylabel('像素 j');
c = colorbar;
c.Ticks = [0, 1];
c.TickLabels = {'0', 'π'};
c.Label.String = '相位翻转';

%% ========== 保存结果 ==========

% 创建data文件夹（如果不存在）
if ~exist('data', 'dir')
    mkdir('data');
end

% 保存掩膜图像（用于可视化）
mask_image = uint8(amplitude_mask / pi * 255);  % 0→0, π→255
imwrite(mask_image, 'data\amplitude_mask.png');

% 保存数据供后续使用
save('data\amplitude_data.mat', 'amplitude_mask', 'A_target', ...
     'theta', 'm', ...
     'SLM_width', 'SLM_height', 'pixel_size', ...
     'lambda', 'f', 'k', 'x0', 'y0');

