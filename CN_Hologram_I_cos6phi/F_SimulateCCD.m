%% CCD成像模拟脚本
% 目的：通过傅里叶光学模拟4f系统中CCD平面的光强分布
% 原理：E_CCD = FFT{E_incident * exp(iΦ_final)}，I_CCD = |E_CCD|²
% 作者：Updated for Dewei
% 日期：2025-11-04

clear; close all; clc;

%% ========== 参数选择 ==========

% 选择要模拟的全息图版本
use_gaussian_aperture = true;  % true: 使用高斯光阑, false: 不使用

%% ========== 加载全息图数据 ==========

% 加载全息图数据
if use_gaussian_aperture
    hologram_data = load('data\hologram_data_gaussian.mat');
else
    hologram_data = load('data\hologram_data_no_aperture.mat');
end

% 提取全息图相位
Phi_final = hologram_data.Phi_final;  % 最终相位矩阵 [0, 2π)

% 提取系统参数
SLM_width = hologram_data.SLM_width;      % 1920
SLM_height = hologram_data.SLM_height;    % 1080
pixel_size = hologram_data.pixel_size;    % 8e-6 m
lambda = hologram_data.lambda;            % 633e-9 m
f = hologram_data.f;                      % 300e-3 m
x0 = hologram_data.x0;                    % 2e-3 m
y0 = hologram_data.y0;                    % -2e-3 m

%% ========== 生成坐标网格 ==========

% SLM平面坐标（物理坐标，中心为原点）
[i, j] = meshgrid(0:SLM_width-1, 0:SLM_height-1);
x_SLM = (i - SLM_width/2) * pixel_size;   % SLM x坐标 (m)
y_SLM = (j - SLM_height/2) * pixel_size;  % SLM y坐标 (m)
r_SLM = sqrt(x_SLM.^2 + y_SLM.^2);        % 到中心的距离

%% ========== 生成入射光场 ==========

% 高斯光束参数
w0 = 1e-3;  % 束腰 1 mm

% 入射电场振幅（高斯分布）
E_incident = exp(-r_SLM.^2 / w0^2);

% 归一化
E_incident = E_incident / max(E_incident(:));

%% ========== 应用SLM相位调制 ==========

% SLM调制后的电场
E_SLM = E_incident .* exp(1i * Phi_final);

%% ========== 傅里叶变换到CCD平面 ==========

% 2D FFT（使用 fftshift 将零频移到中心）
E_CCD_raw = fftshift(fft2(ifftshift(E_SLM)));

% CCD平面坐标（频域坐标映射到物理坐标）
% 频域采样间隔：Δf_x = 1/(N_x * Δx), Δf_y = 1/(N_y * Δy)
df_x = 1 / (SLM_width * pixel_size);   % x方向频率间隔 (1/m)
df_y = 1 / (SLM_height * pixel_size);  % y方向频率间隔 (1/m)

% 频域坐标
[freq_i, freq_j] = meshgrid(0:SLM_width-1, 0:SLM_height-1);
f_x = (freq_i - SLM_width/2) * df_x;   % x方向频率 (1/m)
f_y = (freq_j - SLM_height/2) * df_y;  % y方向频率 (1/m)

% 傅里叶光学关系：x_CCD = λ*f*f_x, y_CCD = λ*f*f_y
x_CCD = lambda * f * f_x;  % CCD x坐标 (m)
y_CCD = lambda * f * f_y;  % CCD y坐标 (m)

% 计算CCD光强
I_CCD = abs(E_CCD_raw).^2;

% 归一化
I_CCD = I_CCD / max(I_CCD(:));

%% ========== 提取目标位置ROI ==========

% ROI参数：目标位置 (x0, y0) 附近的窗口
roi_size = 0.5e-3;  % ROI半宽度：±0.5 mm

% 找到最接近目标位置的索引
[~, idx_x0] = min(abs(x_CCD(1,:) - x0));
[~, idx_y0] = min(abs(y_CCD(:,1) - y0));

% 找到ROI边界对应的索引
[~, idx_x_min] = min(abs(x_CCD(1,:) - (x0 - roi_size)));
[~, idx_x_max] = min(abs(x_CCD(1,:) - (x0 + roi_size)));
[~, idx_y_min] = min(abs(y_CCD(:,1) - (y0 - roi_size)));
[~, idx_y_max] = min(abs(y_CCD(:,1) - (y0 + roi_size)));

% 提取ROI
x_ROI = x_CCD(idx_y_min:idx_y_max, idx_x_min:idx_x_max);
y_ROI = y_CCD(idx_y_min:idx_y_max, idx_x_min:idx_x_max);
I_ROI = I_CCD(idx_y_min:idx_y_max, idx_x_min:idx_x_max);

%% ========== 生成理论图案 ==========

% 以目标位置为中心的极坐标
x_rel = x_ROI - x0;  % 相对x坐标
y_rel = y_ROI - y0;  % 相对y坐标
r_ROI = sqrt(x_rel.^2 + y_rel.^2);
theta_ROI = atan2(y_rel, x_rel);

% 理论光强分布：I ∝ cos²(3θ)
I_theory = cos(3 * theta_ROI).^2;

% 添加高斯包络（模拟光斑的有限尺寸）
spot_size = 0.1e-3;  % 光斑特征尺寸 0.1 mm
gaussian_envelope = exp(-r_ROI.^2 / (2 * spot_size^2));
I_theory = I_theory .* gaussian_envelope;

% 归一化
I_theory = I_theory / max(I_theory(:));

%% ========== 可视化 ==========

figure('Name', 'CCD成像模拟', 'Position', [100, 100, 1600, 800]);

% 子图1：完整CCD平面（对数刻度，显示所有衍射级次）
subplot(2,2,1);
% 对数刻度，设置下限突出强度差异
I_CCD_log = log10(I_CCD + 1e-6);  % 添加小量避免log(0)
imagesc(x_CCD(1,:)*1e3, y_CCD(:,1)*1e3, I_CCD_log);
axis equal tight;
colormap(gca, hot);
colorbar;
xlabel('x (mm)');
ylabel('y (mm)');
title('完整CCD平面 (log_{10} I)');
c = colorbar;
c.Label.String = 'log_{10}(归一化强度)';
hold on;
% 标注目标位置
plot(x0*1e3, y0*1e3, 'g+', 'MarkerSize', 20, 'LineWidth', 2);
rectangle('Position', [(x0-roi_size)*1e3, (y0-roi_size)*1e3, 2*roi_size*1e3, 2*roi_size*1e3], ...
          'EdgeColor', 'g', 'LineWidth', 2);
text(x0*1e3+0.5, y0*1e3+0.5, 'Target', 'Color', 'g', 'FontSize', 10);
hold off;

% 子图2：完整CCD平面（线性刻度）
subplot(2,2,2);
imagesc(x_CCD(1,:)*1e3, y_CCD(:,1)*1e3, I_CCD);
axis equal tight;
colormap(gca, hot);
colorbar;
caxis([0, 1]);
xlabel('x (mm)');
ylabel('y (mm)');
title('完整CCD平面 (线性 I)');
c = colorbar;
c.Label.String = '归一化强度';
hold on;
plot(x0*1e3, y0*1e3, 'g+', 'MarkerSize', 20, 'LineWidth', 2);
rectangle('Position', [(x0-roi_size)*1e3, (y0-roi_size)*1e3, 2*roi_size*1e3, 2*roi_size*1e3], ...
          'EdgeColor', 'g', 'LineWidth', 2);
hold off;

% 子图3：目标位置ROI（模拟结果）
subplot(2,2,3);
imagesc(x_ROI(1,:)*1e3, y_ROI(:,1)*1e3, I_ROI);
axis equal tight;
colormap(gca, hot);
colorbar;
caxis([0, 1]);
xlabel('x (mm)');
ylabel('y (mm)');
title(sprintf('ROI 模拟: (%.1f, %.1f) mm', x0*1e3, y0*1e3));
c = colorbar;
c.Label.String = '归一化强度';

% 子图4：目标位置ROI（理论参考）
subplot(2,2,4);
imagesc(x_ROI(1,:)*1e3, y_ROI(:,1)*1e3, I_theory);
axis equal tight;
colormap(gca, hot);
colorbar;
caxis([0, 1]);
xlabel('x (mm)');
ylabel('y (mm)');
title('ROI 理论: I ∝ cos²(3φ)');
c = colorbar;
c.Label.String = '归一化强度';

%% ========== 保存结果 ==========

% 保存图像
if use_gaussian_aperture
    saveas(gcf, 'data\CCD_simulation_gaussian.png');
else
    saveas(gcf, 'data\CCD_simulation_no_aperture.png');
end
