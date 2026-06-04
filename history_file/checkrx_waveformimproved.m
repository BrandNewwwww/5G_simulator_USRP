%% 接收端物理空口波形显微镜 (连续多帧边界检查版)
clear; clc; close all;

% 1. 加载接收到的脏数据 (使用没加100个零的旧数据)
disp('正在加载接收端数据...');
load('rx_from_usrp.mat', 'rcvdSignal');

% 2. 寻找包头绝对起点
large_zc_len = 211; 
gen_zc = @(N, u) exp(-1j * pi * u * (0:N-1) .* (1:N) / N).';
large_zc = gen_zc(large_zc_len, 1);

disp('正在定位数据包起点...');
[corr_large, lags_large] = xcorr(rcvdSignal, large_zc);
[~, max_idx_large] = max(abs(corr_large));
sync_start_idx = lags_large(max_idx_large) + 1;

% 3. 定义帧结构参数 (根据原图推导)
gap_len = 100;
small_zc_len = 71;
ofdm_len = 7560;
frame_len = small_zc_len + gap_len + ofdm_len; % 7631 (旧版无保护间隔的情况)

% 计算第1帧小同步的理论相对偏移：211(大同步) + 100(保护间隔) = 311
first_small_zc_offset = large_zc_len + gap_len; 

%% 4. 画图：多子图展示第 2, 3, 4 帧的边界“案发现场”
frames_to_check = [2, 3, 4]; % 检查这三帧的开头
figure('Name', '帧间串扰 (ISI) 物理显微镜', 'Position', [100, 100, 1200, 900]);

for i = 1:length(frames_to_check)
    frame_idx = frames_to_check(i);
    
    % 计算当前帧小同步的理论起点 (相对大同步起点的偏移)
    % 公式: 第1帧小同步偏移 + (当前帧号-1) * 单帧长度
    current_zc_offset = first_small_zc_offset + (frame_idx - 1) * frame_len;
    
    % 计算在 rcvdSignal 中的绝对索引
    abs_zc_start = sync_start_idx + current_zc_offset;
    
    % 截取窗口：往前看 200 个点(看上一帧OFDM尾巴)，往后看 300 个点(看当前帧ZC和OFDM开头)
    win_start = abs_zc_start - 200;
    win_end   = abs_zc_start + 300;
    
    % 防越界保护
    if win_end > length(rcvdSignal)
        disp(['数据长度不足以显示第', num2str(frame_idx), '帧，请检查数据包长度。']);
        break;
    end
    
    rx_segment = rcvdSignal(win_start:win_end);
    x_axis = (win_start:win_end) - abs_zc_start; % 将横坐标 0 设为当前帧小同步理论起点
    
    % 画子图
    subplot(length(frames_to_check), 1, i);
    plot(x_axis, abs(rx_segment), 'b', 'LineWidth', 1.2);
    hold on;
    
    % 画出理论边界线
    xline(0, 'r-', '理论小同步起点', 'LineWidth', 2, 'LabelOrientation', 'horizontal');
    xline(71, 'k-', '当前帧 OFDM 起点', 'LineWidth', 2, 'LabelOrientation', 'horizontal');
    
    % 涂色标记区间，直观显示能量泄露
    y_max = max(abs(rx_segment)) * 1.2;
    patch([-200 0 0 -200], [0 0 y_max y_max], 'red', 'FaceAlpha', 0.05, 'EdgeColor', 'none');
    text(-100, y_max*0.85, '上一帧 OFDM 强信号区', 'Color', 'r', 'HorizontalAlignment', 'center', 'FontWeight', 'bold');
    
    patch([0 71 71 0], [0 0 y_max y_max], 'green', 'FaceAlpha', 0.1, 'EdgeColor', 'none');
    text(35, y_max*0.85, 'ZC 序列理论生存区', 'Color', 'g', 'HorizontalAlignment', 'center', 'FontWeight', 'bold');
    
    title(sprintf('第 %d 帧交界处 - 观察硬件低通滤波器的物理拖尾 (ISI)', frame_idx));
    xlabel('相对当前帧 ZC 起点的采样点 (0 为理论切割点)'); 
    ylabel('信号时域幅度 (Abs)');
    grid on;
    xlim([-200, 300]);
    ylim([0, y_max]); 
end

disp('绘图完成！请观察红色区域的高能量是否“溢出”到了绿色区域。');