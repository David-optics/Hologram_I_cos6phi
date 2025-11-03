%% SLM光栅图生成脚本
% 目的：生成线性相位光栅，将光斑衍射到CCD目标位置 (2, -2) mm
% 原理：使用波矢表示 phi = kx*x' + ky*y'，并进行像素化优化
% 作者：David
% 日期：2025-11-03

clear; close all; clc;

%% ========== 参数设置 ==========

% SLM参数
SLM_width = 1920;           % 像素
SLM_height = 1080;          % 像素
pixel_size = 8e-6;          % 像素尺寸 (m)
bit_depth = 8;              % 8-bit灰度
gray_levels = 2^bit_depth;  % 256

% 光学系统参数
lambda = 633e-9;            % 波长 (m) - He-Ne激光
f = 300e-3;                 % 透镜焦距 (m)
k = 2*pi / lambda;          % 波数 (rad/m)

% 目标位置（CCD上）
x0 = 2e-3;                  % 目标x位置 (m) = 2 mm
y0 = -2e-3;                 % 目标y位置 (m) = -2 mm

%% ========== 计算光栅参数 ==========

% 理论波矢分量 (rad/m)
kx_theory = k * x0 / f;
ky_theory = k * y0 / f;

% 理论周期
Tx_theory = 2*pi / abs(kx_theory);
Ty_theory = 2*pi / abs(ky_theory);
Tx_pixel_theory = Tx_theory / pixel_size;
Ty_pixel_theory = Ty_theory / pixel_size;

%% ========== 像素化优化 ==========

% 使用最接近的整数周期
Tx_pixel = round(Tx_pixel_theory);
Ty_pixel = round(Ty_pixel_theory);

% 实际波矢分量（考虑像素化）
kx_actual = 2*pi / (Tx_pixel * pixel_size);
ky_actual = -2*pi / (Ty_pixel * pixel_size);  % 注意负号

% 实际光斑位置
x_actual = (kx_actual / k) * f;
y_actual = (ky_actual / k) * f;

% 检查采样定理
min_period_pixels = min([Tx_pixel, Ty_pixel]);
if min_period_pixels < 2
    warning('光栅周期 < 2像素，违反采样定理！');
elseif min_period_pixels < 4
    warning('光栅周期较小(%d像素)，可能影响衍射效率。', min_period_pixels);
end

%% ========== 生成坐标网格 ==========

% 生成像素坐标 (0 to N-1)
[i, j] = meshgrid(0:SLM_width-1, 0:SLM_height-1);

% 转换为物理坐标 (m)，中心为原点
x = (i - SLM_width/2) * pixel_size;
y = (j - SLM_height/2) * pixel_size;

%% ========== 生成光栅相位 ==========

% 使用物理坐标生成线性相位光栅: phi(x,y) = kx*x + ky*y
phase_grating = kx_actual * x + ky_actual * y;
phase_wrapped = mod(phase_grating, 2*pi);

% 转换为灰度值 [0, 255]
phase_normalized = phase_wrapped / (2*pi);
gray_float = phase_normalized * 255;
gray_float = min(max(gray_float, 0), 255);
grating_image = uint8(round(gray_float));

% 额外生成理论版本（仅用于保存比较）
phase_theory = kx_theory * x + ky_theory * y;
phase_theory_wrapped = mod(phase_theory, 2*pi);
grating_theory = uint8(round(phase_theory_wrapped / (2*pi) * 255));

%% ========== 可视化 ==========

figure('Name', 'SLM光栅图', 'Position', [100, 100, 1000, 400]);

% 子图1：完整光栅图
subplot(1,2,1);
imagesc(grating_image);
colormap(gray(256));
colorbar;
caxis([0, 255]);
axis equal tight;
title(sprintf('完整光栅图 (%dx%d)', SLM_width, SLM_height));
xlabel('像素 i');
ylabel('像素 j');
% 设置colorbar标签为相位
c = colorbar;
c.Ticks = [0, 127.5, 255];
c.TickLabels = {'0', 'π', '2π'};
c.Label.String = '相位';

% 子图2：中心区域放大
subplot(1,2,2);
center_size = 100;  % 显示中心±100像素
i_center = round(SLM_width/2);
j_center = round(SLM_height/2);
roi_i = max(1, i_center-center_size):min(SLM_width, i_center+center_size);
roi_j = max(1, j_center-center_size):min(SLM_height, j_center+center_size);
imagesc(roi_i, roi_j, grating_image(roi_j, roi_i));
colormap(gray(256));
colorbar;
caxis([0, 255]);
axis equal tight;
title('中心区域放大 (200x200像素)');
xlabel('像素 i');
ylabel('像素 j');
% 设置colorbar标签为相位
c = colorbar;
c.Ticks = [0, 127.5, 255];
c.TickLabels = {'0', 'π', '2π'};
c.Label.String = '相位';
% 标注周期
hold on;
plot([i_center, i_center+Tx_pixel], [j_center, j_center], 'r-', 'LineWidth', 2);
text(i_center+Tx_pixel/2, j_center-10, sprintf('T=%d pix', Tx_pixel), ...
     'Color', 'r', 'FontSize', 10, 'HorizontalAlignment', 'center', 'BackgroundColor', 'w');
hold off;

%% ========== 保存结果 ==========

% 保存图像
imwrite(grating_image, 'data\grating_actual.png');
imwrite(grating_theory, 'data\grating_theory.png');

% 保存数据供后续使用
save('data\grating_data.mat', 'phase_wrapped', 'grating_image', ...
     'kx_actual', 'ky_actual', 'x', 'y', ...
     'SLM_width', 'SLM_height', 'pixel_size', ...
     'lambda', 'f', 'k', 'x0', 'y0');
