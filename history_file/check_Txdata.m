% 1. 加载生成的发射数据
load('tx_to_usrp.mat');

% 2. 检查天线维度
[total_length, nAntennas] = size(final_tx_payload);
fprintf('总采样点数: %d, 发射天线数: %d\n', total_length, nAntennas);
% 预期：如果是 2x2 MIMO，天线数应为 2。

% 3. 画出最开头一部分的时域幅度
figure('Name', '时域包络检查');
% 只取前 1000 个点观察包络
plot(abs(final_tx_payload(1:1000, 1)), 'b', 'LineWidth', 1.5);
title('发送信号起始端时域幅度 (天线1)');
xlabel('采样点'); ylabel('幅度 (Abs)');
grid on;

% 【你应该看到的现象】：
% 第 1~211 个点：一条高度为 1 的完美水平线（全局大同步 ZC）。
% 第 212~311 个点：幅度完全为 0（你设置的 100 个保护间隔）。
% 第 312~382 个点：又一条高度为 1 的短水平线（第一帧的小同步 ZC）。
% 之后：幅度剧烈起伏的杂乱波形（OFDM 有效数据）。