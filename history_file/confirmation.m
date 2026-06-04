%% 独立验证工具：全局小同步扫描显微镜
clear; clc; close all;
load('tx_to_usrp.mat', 'simParams', 'final_tx_payload');
load('rx_from_usrp.mat', 'rcvdSignal');

% 重建小同步序列
small_zc_len = 71; small_zc_root = 2;
small_zc = exp(-1j * pi * small_zc_root * (0:small_zc_len-1) .* (1:small_zc_len) / small_zc_len).';

disp('正在进行全局信号互相关扫描，请稍候...');
[corr_global, lags_global] = xcorr(rcvdSignal, small_zc);

% 绘制全局峰值图
figure('Name', '全局小同步峰值验证', 'Position', [100, 100, 1000, 400]);
plot(lags_global, abs(corr_global), 'b', 'LineWidth', 1);
title('接收信号与小同步(Small ZC)的全局互相关');
xlabel('延迟点 (Lags)'); ylabel('相关系数幅值');
grid on;

% 找到最高峰作为参考基准
max_peak = max(abs(corr_global));
yline(max_peak * 0.4, 'r--', '有效峰值及格线 (40% 阈值)', 'LineWidth', 1.5);
xlim([0, length(rcvdSignal)]);
disp('验证完成！请观察图表：你能清晰地数出 20 个等高的尖峰吗？');