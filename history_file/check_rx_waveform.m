%% 接收端物理空口波形显微镜 (Check_Rx_Waveform.m)
clear; clc; close all;

% 1. 加载接收到的脏数据
disp('正在加载接收端数据...');
load('rx_from_usrp.mat', 'rcvdSignal');

% 2. 生成本地大同步序列，用于寻找真正的起点
large_zc_len = 211; 
gen_zc = @(N, u) exp(-1j * pi * u * (0:N-1) .* (1:N) / N).';
large_zc = gen_zc(large_zc_len, 1);

% 3. 互相关寻找绝对起点
disp('正在定位数据包起点...');
[corr_large, lags_large] = xcorr(rcvdSignal, large_zc);
[~, max_idx_large] = max(abs(corr_large));
sync_start_idx = lags_large(max_idx_large) + 1;

% 4. 截取观察窗：往前看 500 个点（看底噪），往后看 2000 个点（看包头）
observe_start = max(1, sync_start_idx - 500);
observe_end   = min(length(rcvdSignal), sync_start_idx + 2000);
rx_segment    = rcvdSignal(observe_start:observe_end);

% 为了方便画图，将横坐标对齐，把真正的起点设为 x=0
x_axis = (observe_start:observe_end) - sync_start_idx;

%% 5. 开始画图诊断
figure('Name', '接收端物理波形诊断显微镜', 'Position', [100, 100, 1000, 800]);

% --- 图 1：时域幅度包络 (对应你写的检查代码) ---
subplot(2,1,1);
plot(x_axis, abs(rx_segment), 'b', 'LineWidth', 1.2);
hold on;
% 标出起点和关键区域
xline(0, 'r--', '大同步起点 (ZC 211)', 'LineWidth', 1.5, 'LabelOrientation', 'horizontal');
xline(211, 'g--', '保护间隔起点', 'LineWidth', 1.5, 'LabelOrientation', 'horizontal');
xline(311, 'm--', '小同步起点 (ZC 71)', 'LineWidth', 1.5, 'LabelOrientation', 'horizontal');
xline(382, 'k--', '有效数据起点', 'LineWidth', 1.5, 'LabelOrientation', 'horizontal');

title('接收信号时域幅度 (Abs) - 观察 ZC 恒模特性与噪声');
xlabel('相对采样点 (0为真正的起点)'); ylabel('幅度');
grid on;
xlim([-500, 2000]);

% --- 图 2：I路和Q路实数波形 (用于检查直流偏置和削顶) ---
subplot(2,1,2);
plot(x_axis, real(rx_segment), 'Color', [0 0.4470 0.7410], 'LineWidth', 1);
hold on;
plot(x_axis, imag(rx_segment), 'Color', [0.8500 0.3250 0.0980], 'LineWidth', 1);
xline(0, 'r--', 'LineWidth', 1.5);
title('接收信号 I/Q 分量 - 观察是否削顶 (Clipping) 和 直流偏置 (DC Offset)');
xlabel('相对采样点'); ylabel('ADC 采样电平');
legend('I路 (实部)', 'Q路 (虚部)');
grid on;
xlim([-500, 2000]);

disp('绘图完成！请对照下面的诊断指南进行检查。');