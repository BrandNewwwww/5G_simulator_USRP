%% USRP 硬件在环 - 接收端解同步与信号注入 (Rx_Injection.m)
% 说明：加载 USRP 接收的脏数据，通过互相关寻找双层同步峰值，切片后注入维也纳接收机
clear; clc; close all;

%% 1. 加载参数与真实数据
disp('=== 1. 加载发送端参数与接收端原始数据 ===');
load('tx_to_usrp.mat', 'simParams', 'final_tx_payload');
load('rx_from_usrp.mat', 'rcvdSignal');

%% 2. 还原同步字典 (必须与发送端口令完全一致)
large_zc_len  = 211; large_zc_root  = 1;
small_zc_len  = 71;  small_zc_root  = 2;
guard_len     = 100;
nFrames       = simParams.simulation.nFrames;

gen_zc = @(N, u) exp(-1j * pi * u * (0:N-1) .* (1:N) / N).';
large_zc = gen_zc(large_zc_len, large_zc_root);
small_zc = gen_zc(small_zc_len, small_zc_root);

% 倒推单帧纯净 OFDM 数据的长度
frame_len = (length(final_tx_payload) - large_zc_len - guard_len) / nFrames - small_zc_len;

%% 3. 第一层破解：全局大同步寻峰
disp('=== 2. 寻找全局大同步峰值 (确定数据包绝对起点) ===');
% 使用互相关在几十万个点中寻找那 211 个点的 ZC 序列
[corr_large, lags_large] = xcorr(rcvdSignal, large_zc);
[~, max_idx_large] = max(abs(corr_large));
sync_start_idx = lags_large(max_idx_large) + 1;

% 画出雷达寻峰图，供直观检查物理空口的信噪比质量
figure; 
plot(lags_large, abs(corr_large), 'LineWidth', 1.2); 
title('大同步 (Large ZC) 互相关雷达图');
xlabel('采样点延迟 (Lags)'); ylabel('相关系数幅值');
grid on;

disp(['-> 大同步精准定位！数据包起点索引: ', num2str(sync_start_idx)]);

% 跨过车头（大同步 + 保护间隔），指针指向第一节车厢（Frame 1 的小同步）
payload_start = sync_start_idx + large_zc_len + guard_len;
current_search_idx = payload_start;

%% 4. 初始化维也纳仿真器接收机
disp('=== 3. 唤醒维也纳仿真器接收侧链路 ===');
iSweep = 1; 
simParams.UpdateSweepValue(iSweep);
[Links, BS, UE] = Topology.getTopology(simParams);
Links = simParams.initializeLinks(Links, BS, UE);
nBS = length(BS); nUE = length(UE);

%% 5. 第二层破解：逐帧切割与维也纳注入
disp('=== 4. 开始逐帧解包并送入维也纳解码核心 ===');
for iFrame = 1:nFrames
    % 更新内部链路状态
    for iBS = 1:nBS
        for iLink = 1:length(Links)
            if simParams.simulation.simulateDownlink && ~isempty(Links{BS{iBS}.ID, iLink})
                Links{BS{iBS}.ID, iLink}.updateLink(simParams, Links, iFrame);
            end
        end
    end

    % ---- 核心操作 A：小同步微调 (对抗物理时钟漂移) ----
    % 我们不直接用乘法切片，而是在当前理论位置附近开一个“搜索窗”重新对齐
    search_window_size = small_zc_len * 3; 
    window_start = current_search_idx - small_zc_len; 
    window_end = window_start + search_window_size - 1;
    
    if window_end > length(rcvdSignal)
        error(['数据截断异常！第 ', num2str(iFrame), ' 帧超出接收文件长度。']);
    end
    
    search_window = rcvdSignal(window_start:window_end);
    [corr_small, lags_small] = xcorr(search_window, small_zc);
    [~, max_idx_small] = max(abs(corr_small));
    
    % 锁定当前帧的绝对物理起点
    exact_small_zc_start = window_start + lags_small(max_idx_small);
    
    % ---- 核心操作 B：切除小同步，提取纯净数据 ----
    frame_data_start = exact_small_zc_start + small_zc_len;
    frame_data_end   = frame_data_start + frame_len - 1;
    pure_rx_frame    = rcvdSignal(frame_data_start:frame_data_end);
    
    % % ---- 核心操作 C：【偷天换日】注入维也纳仿真器 ----
    % primaryLink = Links{UE{1}.TransmitBS(1), UE{1}.ID};
    % % 霸道地覆盖掉原版理想信道的输出，塞入我们真实的物理空口数据
    % primaryLink.ReceiveSignal = pure_rx_frame; 
    % 
    % % 启动接收机底层算法 (均衡、解调、Turbo解码、星座图映射等)
    % if simParams.simulation.simulateDownlink
    %     for iUE = 1:nUE
    %         UE{iUE}.processReceiveSignal(pure_rx_frame, Links, simParams);
    %     end
    % end
   % ---- 核心操作 C：【偷天换日】注入维也纳仿真器 ----
    
    % 【修复补丁 1】：让虚拟基站生成一帧模拟数据。
    % 这一步是为了填满 primaryLink.TransmitSignal，防止后面的信道卷积因为数组为空而越界崩溃！
    for iBS = 1:nBS
        BS{iBS}.generateTransmitSignal(Links);
    end

    % 获取当前链路
    primaryLink = Links{UE{1}.TransmitBS(1), UE{1}.ID};
    
    % 【修复补丁 2】：让仿真器过一遍信道，初始化所有的底层矩阵维度和接收机参数
    primaryLink.generateReceiveSignal(); 
    
    % 防御性处理：如果你现在做的是单天线(SISO)测试，确保截取的数据是标准列向量
    if size(pure_rx_frame, 2) == 1
        pure_rx_frame = pure_rx_frame(:); 
    end
    
    % 【偷天换日】：用 USRP 的真实物理数据，无情覆盖掉仿真器刚才自己算出来的完美假数据！
    primaryLink.ReceiveSignal = pure_rx_frame; 
    
    % 启动接收机底层算法 (均衡、解调、Turbo解码、星座图映射等)
    if simParams.simulation.simulateDownlink
        for iUE = 1:nUE
            UE{iUE}.processReceiveSignal(pure_rx_frame, Links, simParams);
        end
    end
    
    fprintf('-> Frame %02d/%02d 解码完毕.\n', iFrame, nFrames);
    
    % 推进指针到下一帧
    current_search_idx = frame_data_end + 1;
end

disp('=== 全流程结束：物理层吞吐量与星座图已生成！ ===');
% 运行结束后，你可以双击右侧工作区的 UE{1}，查看详细的 BER 和 BLER 结果。