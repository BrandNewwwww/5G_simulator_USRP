%% The Vienna 5G Link Level Simulator - 发射端信号提取与打包
% 说明：此代码替代原主循环，切断信道，提取基带纯净信号并加入双层 ZC 同步头
close all;
clear;
clc;
% ==========================================================
% 【关键修改 1】：在开始生成任何随机比特和信道之前，锁定当前的随机数状态
rng(2026); 
%% 1. 基础环境与网络拓扑设置
simulationScenario = 'LTEAcompliant'; % 保持与你原代码一致
simParams = Parameters.SimulationParameters( simulationScenario );
% 硬件发送只需一份确定的数据流，我们将原有的 sweep 强制固定为第 1 次参数
iSweep = 1; 
simParams.UpdateSweepValue(iSweep);
[Links, BS, UE] = Topology.getTopology(simParams);
Links = simParams.initializeLinks(Links, BS, UE);
nBS = length(BS);
nUE = length(UE);
nFrames = simParams.simulation.nFrames;
%% 2. 同步序列参数设计
small_zc_len = 71;   % 帧级小同步
small_zc_root = 2;   
large_zc_len = 211;  % 全局大同步
large_zc_root = 1;   
% 【核心修改 A：明确区分大保护和小保护的长度】
large_guard_len = 100; % 大同步后的保护带
small_guard_len = 100; % 小同步前的保护带（之前设为0，即不加也不行）
% 匿名函数：生成标准的 ZC 序列
gen_zc = @(N, u) exp(-1j * pi * u * (0:N-1) .* (1:N) / N).';
small_zc = gen_zc(small_zc_len, small_zc_root);
large_zc = gen_zc(large_zc_len, large_zc_root);
% 【核心修改 B：分别生成大、小保护间隔数组】
large_guard = zeros(large_guard_len, 1); 
small_guard = zeros(small_guard_len, 1); 
tx_buffer = []; % 创建空数组
fprintf('------- 开始提取维也纳仿真器发射端信号 -------\n');


% ==========================================================

%% 3. 拦截与提取循环
for iFrame = 1:nFrames
    % 更新链路状态 (保留维也纳原逻辑)
    for iBS = 1:nBS
        for iLink = 1:length(Links)
            if simParams.simulation.simulateDownlink && ~isempty(Links{BS{iBS}.ID, iLink}) && strcmp(Links{BS{iBS}.ID, iLink}.Type, 'Primary')
                Links{BS{iBS}.ID, iLink}.updateLink( simParams, Links, iFrame );
            end
        end
    end
    
    % 执行下行链路发送逻辑
    if simParams.simulation.simulateDownlink
        for iBS = 1:nBS
            % 核心：基站对象执行编码、调制、映射并生成时域 OFDM 波形
            BS{iBS}.generateTransmitSignal(Links);
        end
        
        % 提取第一个用户所属链路的波形
        primaryLink = Links{UE{1}.TransmitBS(1), UE{1}.ID};
        tx_frame_signal = primaryLink.TransmitSignal;
        % 动态获取真实 OFDM 数据长度并打印
        actual_ofdm_len = size(tx_frame_signal, 1);
        fprintf('\n[极度重要] 验证结论：当前维也纳生成的单帧 OFDM 数据真实长度为 %d 个点！\n', actual_ofdm_len);
        
        % 为了兼容 MIMO，拓展矩阵列数
        nTxAntennas = size(tx_frame_signal, 2);
        small_zc_matrix = repmat(small_zc, 1, nTxAntennas); 
        small_guard_matrix = repmat(small_guard, 1, nTxAntennas);
        
        % 拼凑逻辑改变：保护零值 -> 小同步头 -> 有效数据
        tx_frame_with_sync = [small_guard_matrix; small_zc_matrix; tx_frame_signal];
        
        % 追加到大数组末尾
        tx_buffer = [tx_buffer; tx_frame_with_sync];
    end
    
    % 打印进度防假死
    if mod(iFrame, 5) == 0
        fprintf('已完成打包 Frame: %i/%i\n', iFrame, nFrames);
    end
end
%% 4. 添加全局大同步并落盘保存
nTxAntennas = size(tx_buffer, 2);
large_zc_matrix = repmat(large_zc, 1, nTxAntennas);
large_guard_matrix = repmat(large_guard, 1, nTxAntennas);
% 【核心修改 D：最终数据包结构变更为 大同步 + 大保护 + 循环体(小保护+小同步+数据)】
final_tx_payload = [large_zc_matrix; large_guard_matrix; tx_buffer];

% USRP DAC/DUC input must stay well below full scale. OFDM has high PAPR,
% so normalize by peak and keep about 3 dB backoff to avoid clipping.
usrp_tx_peak_target = 0.70;
usrp_tx_peak_before = max(abs(final_tx_payload(:)));
if usrp_tx_peak_before > 0
    usrp_tx_scale = usrp_tx_peak_target / usrp_tx_peak_before;
    final_tx_payload = final_tx_payload * usrp_tx_scale;
else
    usrp_tx_scale = 1;
end
fprintf('USRP normalization: peak %g -> %g, scale = %g, rms = %g\n', ...
    usrp_tx_peak_before, max(abs(final_tx_payload(:))), usrp_tx_scale, rms(final_tx_payload(:)));

% 将变量存入物理硬盘
% ==========================================================
% 【关键修改 2】：把 rng_state 写入保存列表
save('tx_to_usrp.mat', 'final_tx_payload', 'simParams', 'usrp_tx_scale', 'usrp_tx_peak_before', 'usrp_tx_peak_target');
% ==========================================================
fprintf('------- 发射端数据截取完成，已保存至 tx_to_usrp.mat -------\n');