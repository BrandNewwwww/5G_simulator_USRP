%% The Vienna 5G Link Level Simulator v1.1
% www.tc.tuwien.ac.at/vccs
% Please refer to the user manual to get familiar with the simulator structure and mechanics. 
% For any questions, consider our forum www.tc.tuwien.ac.at/forum.

% Main simulator script

close all;
clear;
clc;

%% Setup
% select scenario
simulationScenario = 'LTEAcompliant';         % select a simulation scenario:
                                                % 'genericScenario'
                                                % 'LTEAcompliant'
                                                % 'multiLink'
                                                % 'flexibleNumerology'
                                                % 'NOMA'
                                                                             
% load parameters according to scenario                                               
simParams = Parameters.SimulationParameters( simulationScenario );

% generate network topology and links between nodes
[Links, BS, UE] = Topology.getTopology(simParams);

nBS         = length(BS);
nUE         = length(UE);
dimLinks    = length(Links);
nFrames     = simParams.simulation.nFrames;

% initialize result variables
perSweepResults         = cell(length(simParams.simulation.sweepValue), nFrames);
simResults              = cell(1, length(simParams.simulation.sweepValue));
averageFrameDuration    = 0;

%% Simulation loop
startTime   = tic;
myCluster   = parcluster('local');
NumWorkers  = myCluster.NumWorkers;
fprintf(['------- Started -------', '\n']);

% loop over sweep parameter
for iSweep = 1:length(simParams.simulation.sweepValue) % this may be 'for' or 'parfor'
    % update sweep value
    simParams.UpdateSweepValue(iSweep); %#ok
    
    % based on the updated sweep parameter, regenerate the network
    [Links, BS, UE] = Topology.getTopology(simParams);

    % Objects initialization should be peformed here
    Links = simParams.initializeLinks(Links, BS, UE); %#ok
    
    % save average frame duration
    if iSweep == 1
        averageFrameDuration(iSweep) = simParams.simulation.averageFrameDuration;
    end
    
    % Prepare per sweep value results
    perSweepResults = cell(dimLinks, dimLinks, nFrames);
    
    for iFrame = 1:nFrames
        % link adaptation
        % update all links
        nBS = length( BS );
        L   = length(Links);
        for iBS = 1:nBS
            for iLink = 1:L
                % Downlink
                if simParams.simulation.simulateDownlink && ~isempty(Links{BS{iBS}.ID, iLink}) && strcmp(Links{BS{iBS}.ID, iLink}.Type, 'Primary')
                    Links{BS{iBS}.ID, iLink}.updateLink( simParams, Links, iFrame );
                elseif simParams.simulation.simulateDownlink && ~isempty(Links{BS{iBS}.ID, iLink}) && strcmp(Links{BS{iBS}.ID, iLink}.Type, 'Interference')
                    Links{BS{iBS}.ID, iLink}.Channel.NewRealization(iFrame);
                end
                % Uplink
                if simParams.simulation.simulateUplink && ~isempty(Links{iLink, BS{iBS}.ID}) && strcmp(Links{iLink, BS{iBS}.ID}.Type, 'Primary')
                    Links{iLink, BS{iBS}.ID}.updateLink( simParams, Links,iFrame );
                elseif simParams.simulation.simulateUplink && ~isempty(Links{iLink, BS{iBS}.ID}) && strcmp(Links{iLink, BS{iBS}.ID}.Type, 'Interference')
                    Links{iLink, BS{iBS}.ID}.Channel.NewRealization(iFrame);
                end
            end
        end
        
        %% Downlink
        if simParams.simulation.simulateDownlink
        % All BSs generate their transmit signal for this frame
            for iBS = 1:nBS
                BS{iBS}.generateTransmitSignal(Links);
            end
            
            for iUE = 1:nUE
                UEID = UE{iUE}.ID;
                primaryLink = Links{UE{iUE}.TransmitBS(1), UEID};             
                if primaryLink.isScheduled
                    primaryLink.generateReceiveSignal();
                    UETotalSignal = primaryLink.ReceiveSignal;

                    % Collect signals from all other BSs
                    for iBS = 2:length(UE{iUE}.TransmitBS)
                        currentLink = Links{UE{iUE}.TransmitBS(iBS), UEID};
                        currentLink.generateReceiveSignal();
                        UETotalSignal = Channel.addSignals(UETotalSignal, currentLink.ReceiveSignal);
                    end
                    % correct signal length
                    UETotalSignal = Channel.correctSignalLength(UETotalSignal, primaryLink.Modulator.WaveformObject.Nr.SamplesTotal);
                    
                    % plot signal spectrum
                    % figure(100);
                    % plot( (1:primaryLink.Modulator.WaveformObject.Nr.SamplesTotal).' /primaryLink.Modulator.WaveformObject.Nr.SamplesTotal * simParams.modulation.samplingRate, 20*log10(abs(fft(UETotalSignal))))
                    % xlabel('f in Hz');
                    % ylabel('Signal Power in dB');
                    % xlim([0 30e6]);
                    % ylim([-150 -50]);
                    % grid on;
                    % %print('-dpdf','PSD_comp_','-bestfit') % 若不需要每帧都保存PSD到PDF，此行可注释掉
                    
                    % add noise
                    UETotalSignal = UETotalSignal + Channel.AWGN( simParams.phy.noisePower, length(UETotalSignal), UE{iUE}.nAntennas );
                    
                    % process received signal
                    UE{iUE}.processReceiveSignal(UETotalSignal, Links, simParams);
                   
% ==========================================================
% 实验十：多用户星座图观察 (UE1 & UE2)
% ==========================================================
% if iFrame == 1 && iSweep == 1
%     figure(200); % 创建一个专用窗口
%     set(gcf, 'Units', 'Normalized', 'Position', [0.2 0.2 0.6 0.4]);
% 
%     % 提取均衡后的符号
%     % 在维也纳仿真器中，均衡后的软符号存储在 Modulator.text 中
%     rx_symbols = primaryLink.Modulator.text;
% 
%     if ~isempty(rx_symbols)
%         subplot(1, nUE, iUE); % 动态根据用户数量分屏
% 
%         % 绘制接收到的散点图
%         plot(real(rx_symbols(:)), imag(rx_symbols(:)), 'r.', 'MarkerSize', 1);
% 
%         % 基础美化设置
%         title(['UE', num2str(iUE), ' 星座图 (MCS ', num2str(simParams.modulation.mcs(iUE)), ')']);
%         xlabel('I'); ylabel('Q');
%         grid on; axis square;
% 
%         % 根据调制阶数自适应坐标轴范围
%         % 110dB 路损下噪声很大，范围建议设得稍宽一些
%         axis_limit = 1.5; 
%         xlim([-axis_limit axis_limit]); ylim([-axis_limit axis_limit]);
%     end
% end
% ==========================================================
% ==========================================================
% 实验七：导频位置图 (带坐标标注)
% ==========================================================
% if iFrame == 1 && iSweep == 1
%     pilot_grid = primaryLink.Modulator.ChannelEstimator.PilotMatrix; 
%     pilots_ant1 = pilot_grid(:,:,1); 
%     pilots_ant2 = pilot_grid(:,:,2); 
% 
%     figure(107);
%     set(gcf, 'Units', 'Normalized', 'Position', [0.1 0.1 0.5 0.8]); % 拉长窗口方便看纵轴
% 
%     for iAnt = 1:2
%         subplot(2,1,iAnt);
%         data_to_plot = pilot_grid(:,:,iAnt);
%         imagesc(data_to_plot); 
% 
%         % 设置颜色：0为白色(数据)，1为橙红色(导频)
%         colormap([1 1 1; 0.85 0.32 0.09]); 
% 
%         title(['天线端口 ', num2str(iAnt-1), ' 导频精确分布']);
%         xlabel('OFDM 符号序号'); ylabel('子载波序号');
% 
%         % 每隔 6 个子载波标一个数字，这正好是导频的周期
%         max_sc = size(data_to_plot, 1);
%         yticks(0:6:max_sc); 
%         % 开启次级网格
%         grid on; set(gca, 'MinorGridLineStyle', '-', 'XMinorGrid', 'on', 'YMinorGrid', 'on');
% 
%         % 限制观察范围：如果你只想要看前 2 个 RB (24个子载波)，取消下行注释
%         % ylim([0 24]); 
%     end
%     sgtitle(['导频模式: LTE Downlink (RB=6)']);
% end
                    % ==========================================================
                    % ==========================================================
                    % 实验四：信道估计三维响应对比 (2x2 MIMO 适配版)(实验五也是这个代码）
                    % ==========================================================
% if iFrame == 1 && iSweep == 1
%     iRx = 1; jTx = 1; 
% 
%     % 提取数据
%     H_est_raw  = primaryLink.Modulator.Channel(:,:,iRx,jTx);
%     H_true_raw = primaryLink.Modulator.PerfectChannel(:,:,iRx,jTx);
% 
%     % 将矩阵除以自身的平均幅值，这样起伏就会围绕 1 左右波动
%     H_est  = H_est_raw / mean(abs(H_true_raw(:))); 
%     H_true = H_true_raw / mean(abs(H_true_raw(:)));
% 
%     figure('Name', '实验四：信道响应对比 (归一化 3D)');
% 
%     subplot(1,2,1);
%     mesh(abs(H_true)); 
%     title('真实信道 (归一化后)');
%     xlabel('OFDM 符号'); ylabel('子载波序号'); zlabel('相对增益');
%     grid on;
% 
%     subplot(1,2,2);
%     mesh(abs(H_est));
%     title(['估计信道 (归一化后), PL=', num2str(simParams.simulation.sweepValue(iSweep)), 'dB']);
%     xlabel('OFDM 符号'); ylabel('子载波序号'); zlabel('相对增益');
%     grid on;
% 
%     % 此时 Z 轴范围可以固定在一个合理的区间，例如 0 到 3
%     subplot(1,2,1); zlim([0 3]);
%     subplot(1,2,2); zlim([0 3]);
% end
% ==========================================================
% 实验五进阶：2x2 MIMO 完整理想信道路径对比 (归一化版)
% ==========================================================
% if iFrame == 1 && iSweep == 1
%     % 1. 获取 4 条路径的理想信道知识
%     H_all_perfect = primaryLink.Modulator.PerfectChannel; % 维度: [子载波, 符号, Rx, Tx]
% 
%     % 2. 计算全局均值用于统一归一化，确保 4 张图刻度一致
%     norm_factor = mean(abs(H_all_perfect(:)));
% 
%     figure('Name', '实验五：2x2 MIMO 空间路径独立性观察 (VehicularA 120km/h)');
% 
%     for iRx = 1:2
%         for jTx = 1:2
%             % 计算子图位置 (1,1)->1, (1,2)->2, (2,1)->3, (2,2)->4
%             subplot_idx = (iRx-1)*2 + jTx;
%             subplot(2, 2, subplot_idx);
% 
%             % 提取并归一化指定路径的数据
%             H_plot = abs(H_all_perfect(:,:,iRx,jTx)) / norm_factor;
% 
%             % 绘制 3D 响应图
%             mesh(H_plot);
% 
%             % 设置标题和坐标轴
%             title(['路径: Tx', num2str(jTx), ' \rightarrow Rx', num2str(iRx)]);
%             xlabel('OFDM 符号'); ylabel('子载波序号'); zlabel('相对增益');
% 
%             % 统一 Z 轴范围，方便对比深衰落位置
%             zlim([0 3]); 
%             grid on;
%         end
%     end
% 
%     % 调整整体布局
%     sgtitle(['2x2 MIMO 理想信道响应对比 (PL=', num2str(simParams.simulation.sweepValue(iSweep)), 'dB)']);
% end
% ==========================================================
% 实验一：星座图绘制
% ==========================================================
                   if iFrame == 5 && iSweep == 1
    figure('Name', '实验一：星座图分析');

    % 1. 绘制发射信号星座图 (使用理想映射表)
    % 从 Modulator 的 SignalConstellation 对象中直接提取映射点
    tx_ideal = primaryLink.Modulator.SignalConstellation.SymbolMapping;

    subplot(1,2,1);
    plot(real(tx_ideal), imag(tx_ideal), 'bs', 'MarkerSize', 10, 'LineWidth', 2);
    title('发射信号星座图 (Tx - 理想 QPSK)');
    xlabel('I'); ylabel('Q'); grid on; axis square;
    xlim([-2 2]); ylim([-2 2]);
                   rx_points = primaryLink.Modulator.text; 

    subplot(1,2,2);
    if ~isempty(rx_points)
        plot(real(rx_points(:)), imag(rx_points(:)), 'r.', 'MarkerSize', 2);
        title(['接收信号星座图 (Rx), PL=', num2str(simParams.simulation.sweepValue(iSweep)), 'dB']);
    else
        title('Rx符号为空 (请确认处于SISO模式且变量名正确)');
    end
    xlabel('I'); ylabel('Q'); grid on; axis square;
    xlim([-2 2]); ylim([-2 2]);
                   end

                    % Collect the results which is now stored in the primary link
                    primaryLink.calculateSNR(simParams.constants.BOLTZMANN, simParams.phy.temperature);
                    perSweepResults{UE{iUE}.TransmitBS(1), UEID, iFrame} = primaryLink.getResults(simParams.simulation.saveData);
                end
            end
            
         end 
         %% Uplink
         if simParams.simulation.simulateUplink
            % All UEs generate their transmit signal for this frame
            for iUE = 1:nUE
                UE{iUE}.generateTransmitSignal(Links);
            end
            for iBS = 1:nBS
                BSID = BS{iBS}.ID;
                BSTotalSignal = [];
                % Collect signals from all users transmitting to this BS
                % (both primary and interfering users)
                for iUE = 1:length(BS{iBS}.TransmitUE)
                    currentLink = Links{BS{iBS}.TransmitUE(iUE), BSID};
                    if strcmp(currentLink.Type, 'Primary')
                        signalLength = currentLink.Modulator.WaveformObject.Nr.SamplesTotal;
                    end
                    if currentLink.isScheduled
                        currentLink.generateReceiveSignal();                      
                        BSTotalSignal = Channel.addSignals(BSTotalSignal, currentLink.ReceiveSignal);
                    end
                end
                % correct signal length
                BSTotalSignal = Channel.correctSignalLength(BSTotalSignal, signalLength);      
                
                % add noise
                BSTotalSignal = BSTotalSignal + Channel.AWGN( simParams.phy.noisePower, length(BSTotalSignal), BS{iBS}.nAntennas );
                
                % process received signal
                BS{iBS}.processReceiveSignal(BSTotalSignal, Links, simParams);

                % Collect the results
                for iUE = 1:length(BS{iBS}.TransmitUE)
                    currentLink = Links{BS{iBS}.TransmitUE(iUE), BSID};
                    if currentLink.isScheduled && strcmp(currentLink.Type, 'Primary')
                        currentLink.calculateSNR(simParams.constants.BOLTZMANN, simParams.phy.temperature);
                        perSweepResults{BS{iBS}.TransmitUE(iUE), BSID, iFrame} = currentLink.getResults(simParams.simulation.saveData);
                    end
                end  
            end
        end
        %% Device-to-Device
%         if simParams.simulation.simulateD2D
%            % Not yet implemented, but it can be done in a similar fashion
%         end

        %% Time calculation
        % Some basic time calculation.
        intermediateTime = tic;
        if mod(iFrame, 20) == 0
            fprintf('Sweep: %i/%i, Frame: %i/%i, approx. %.0fs left\n', iSweep,length(simParams.simulation.sweepValue),iFrame,nFrames, double(intermediateTime-startTime)*1e-6*(nFrames*length(simParams.simulation.sweepValue)-(iFrame+(iSweep-1)*nFrames))/(iFrame+(iSweep-1)*nFrames));
        end
    end % for iFrame
    simResults{iSweep} = perSweepResults;
end % parfor iSweep

%% post process simulation results
if simParams.simulation.simulateDownlink
    downlinkResults = Results.SimulationResults( nFrames, length(simParams.simulation.sweepValue), nBS, nUE, averageFrameDuration, 'downlink' );
    downlinkResults.collectResults( simResults, UE );
    downlinkResults.postProcessResults();
    % plot results
    if sum(simParams.simulation.plotResultsFor) ~= 0
        Results.plotResults( downlinkResults, 'downlink', simParams, UE, BS );
    end
end
if simParams.simulation.simulateUplink
    uplinkResults = Results.SimulationResults( nFrames, length(simParams.simulation.sweepValue), nBS, nUE, averageFrameDuration, 'uplink' );
    uplinkResults.collectResults( simResults, UE );
    uplinkResults.postProcessResults();
    % plot results
    if sum(simParams.simulation.plotResultsFor) ~= 0
        Results.plotResults( uplinkResults, 'uplink', simParams, UE, BS );
    end
end

%% save results
% generate timestamp
tmpStr = datestr(now);
tmpStr = strrep(tmpStr,':','_');
timeStamp = strrep(tmpStr,' ','_');
% save results (complete workspace)
save(['./results/results_',timeStamp]);

fprintf(['------- Done -------', '\n']);
toc(startTime);
