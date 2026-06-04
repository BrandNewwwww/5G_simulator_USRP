%% 终极打脸与验证脚本：让数据自己说话
clear; clc;

% =========================================================================
% 第一部分：发射端（理论真理）结构拆解
% 目的：从你打包生成的 final_tx_payload 中，精准反推单帧数据的绝对长度
% =========================================================================
disp('======================================================');
disp('【阶段 1：发射端理论数据包结构测算】');
load('tx_to_usrp.mat', 'final_tx_payload', 'simParams');

large_zc_len = 211; 
guard_len = 100; 
small_zc_len = 71;
nFrames = simParams.simulation.nFrames; % 这里应该会读取出 20

% 剥去总包裹车头的大同步和保护间隔
payload_without_head = length(final_tx_payload) - large_zc_len - guard_len;

% 计算单帧纯数据的长度
small_guard_len = 100;
exact_frame_len = (payload_without_head / nFrames) - small_zc_len - small_guard_len;
theoretical_peak_distance = exact_frame_len + small_zc_len;

fprintf('1. 你打包的发射总数据量 (final_tx_payload): %d 采样点\n', length(final_tx_payload));
fprintf('2. 维也纳仿真器吐出的纯净单帧 (tx_frame_signal) 长度: %d 采样点\n', exact_frame_len);
fprintf('3. 理论上，相邻两个小同步峰值之间的绝对距离: %d 采样点\n', theoretical_peak_distance);
disp('======================================================');


% =========================================================================
% 第二部分：接收端（物理现实）峰值间距测算
% 目的：对接收波形进行全局搜索，直接计算并打印每个峰值之间的真实采样点距离
% =========================================================================
disp('【阶段 2：接收端物理峰值间距实测】');
disp('正在进行全局互相关扫描，请稍候...');
load('rx_from_usrp.mat', 'rcvdSignal');

small_zc_root = 2;
small_zc = exp(-1j * pi * small_zc_root * (0:small_zc_len-1) .* (1:small_zc_len) / small_zc_len).';

[corr_global, lags_global] = xcorr(rcvdSignal, small_zc);

% 提取有效峰值坐标 (假设你的峰值都在 1.5 以上，这里设置 1.5 为阈值)
[~, locs] = findpeaks(abs(corr_global), 'MinPeakHeight', 1.5, 'MinPeakDistance', theoretical_peak_distance * 0.8);

actual_zc_starts = lags_global(locs);
% 只保留有效范围内的点
actual_zc_starts = actual_zc_starts(actual_zc_starts > 0);

fprintf('-> 成功抓取到 %d 个有效的小同步物理峰值！\n\n', length(actual_zc_starts));

if length(actual_zc_starts) > 1
    % 计算相邻峰值的实际物理间距
    peak_distances = diff(actual_zc_starts);
    
    disp('前 10 个相邻小同步的实际物理跨度 (采样点):');
    for i = 1:min(10, length(peak_distances))
        fprintf('  第 %d 峰 -> 第 %d 峰: %d 个点\n', i, i+1, peak_distances(i));
    end
    
    fprintf('\n4. 接收端测量的平均物理间距: %.2f 采样点\n', mean(peak_distances));
    fprintf('5. 接收与发射的平均时钟偏差 (SFO漂移): %.2f 采样点/帧\n', mean(peak_distances) - theoretical_peak_distance);
else
    disp('警告：找不齐峰值，请检查阈值或信号质量。');
end
disp('======================================================');