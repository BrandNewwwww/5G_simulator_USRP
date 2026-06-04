% %% USRP 纭欢鍙戝皠绔┍鍔ㄤ唬鐮?(USRP_Tx.m)
% clear; clc;
% 
% % 1. 鍔犺浇鎵撳寘濂界殑鍙戝皠鏁版嵁
% % 杩欓噷浼氳浇鍏?final_tx_payload (152931x1) 鍜?simParams
% load('tx_to_usrp.mat'); 
% 
% % 2. USRP 纭欢鍙傛暟閰嶇疆 (璇锋牴鎹疄楠屽瀹為檯鎯呭喌淇敼 IP 鍜?骞冲彴)
% txPlatform      = 'X310';               % USRP 鍨嬪彿
% txIPAddress     = '192.168.10.81';       % 鍙戝皠绔?USRP 鐨?IP 鍦板潃
% txCenterFreq    = simParams.simulation.centerFrequency; % 2.5 GHz (浠庣淮涔熺撼鍙傛暟璇诲彇)
% txGain          = 5;                   % 鍙戝皠澧炵泭 (dB) - 銆愭敞鎰忋€戝疄楠屽闈㈠闈㈡祴璇曡鍏堣皟浣庯紝姣斿 0~10锛岄伩鍏嶇儳姣侊紒
% txClockRate     = 184.32e6;                % X310 涓绘椂閽?(鍖归厤 1.92M 閲囨牱鐜?
% txInterpolation = 96;                  % 192M / 100 = 1.92 MHz 瀹岀編鍖归厤
% 
% % 3. 鍒濆鍖栧彂閫佺瀵硅薄 (鍙傝€冨浘鐗囦腑鐨勫畼鏂规牸寮?
% radioTx = comm.SDRuTransmitter(...
%     'Platform',             txPlatform, ...
%     'IPAddress',            txIPAddress, ...
%     'MasterClockRate',      txClockRate, ...
%     'CenterFrequency',      txCenterFreq, ...
%     'Gain',                 txGain, ...
%     'InterpolationFactor',  txInterpolation);
% 
% radioTx.UnderrunOutputPort = true;
% 
% % 4. 寮€鍚惊鐜彂閫?
% disp('USRP 鍙戝皠绔凡鍚姩锛屾鍦ㄥ惊鐜彂閫佹暟鎹?.. (鎸?Ctrl+C 缁堟)');
% txSig = final_tx_payload; 
% 
% % 杩涘叆姝诲惊鐜彂閫?
% try
%     while true
%         radioTx(txSig);
%     end
% % catch
% %     % 濡傛灉鎵嬪姩鍋滄 (Ctrl+C)锛屽畨鍏ㄩ噴鏀剧‖浠惰祫婧?
% %     release(radioTx);
% %     disp('鍙戝皠缁堟锛屽凡閲婃斁纭欢璧勬簮銆?);
% % end
% catch ME  % 鎹曟崏閿欒淇℃伅骞跺瓨鍏?ME 鍙橀噺
%     % 濡傛灉鎵嬪姩鍋滄 (Ctrl+C) 鎴栧彂鐢熼敊璇紝瀹夊叏閲婃斁纭欢璧勬簮
%     release(radioTx);
%     disp('鍙戝皠缁堟锛屽凡閲婃斁纭欢璧勬簮銆?);
% 
%     % 鎶婅闅愯棌鐨勭湡瀹炴姤閿欏師鍥犳墦鍗板嚭鏉?
%     disp('-------- 闅愯棌鐨勬姤閿欏師鍥犲涓?--------');
%     disp(ME.message); 
% end
%% USRP 纭欢鍙戝皠绔┍鍔ㄤ唬鐮?(USRP_Tx.m) 
clear; clc;

% 1. 鍔犺浇鎵撳寘濂界殑鍙戝皠鏁版嵁
load('tx_to_usrp.mat', 'final_tx_payload', 'simParams'); 

% 2. USRP 纭欢鍙傛暟閰嶇疆 
txPlatform      = 'X310';               
txIPAddress     = '192.168.255.81';       
txCenterFreq    = simParams.simulation.centerFrequency; 
txGain          = 5;                   % 銆愭敞鎰忋€戝厛璋冧綆锛屾瘮濡?0~10锛岄伩鍏嶇儳姣侊紒
txSampleRate    = simParams.modulation.samplingRate; % 7.56 MHz for current scenario
txInterpolation = 16;
txClockRate     = txSampleRate * txInterpolation;                  

% 3. 鍒濆鍖栧彂閫佺瀵硅薄
radioTx = comm.SDRuTransmitter(...
    'Platform',             txPlatform, ...
    'IPAddress',            txIPAddress, ...
    'MasterClockRate',      txClockRate, ...
    'CenterFrequency',      txCenterFreq, ...
    'Gain',                 txGain, ...
    'InterpolationFactor',  txInterpolation);
radioTx.UnderrunOutputPort = true;

% 4. 寮€鍚惊鐜彂閫?
disp('USRP 鍙戝皠绔凡鍚姩锛屾鍦ㄨ繛缁彂閫佹暟鎹?.. (鎸?Ctrl+C 缁堟)');
txSig = final_tx_payload; 
loop_count = 0;

try
    while true
        % 銆愭牳蹇冧慨鏀?3銆戯細瀹炴椂鐩戞帶鍙戦€佹瑺杞界姸鎬?
        underrun = step(radioTx, txSig);
        loop_count = loop_count + 1;
        
        if underrun
            fprintf('寰幆 %d: 鍙戠敓娆犺浇 (Underrun - U)锛屼袱娆″彂閫侀棿灏嗕骇鐢熺墿鐞嗗仠椤裤€俓n', loop_count);
        elseif mod(loop_count, 10) == 0
            fprintf('宸叉垚鍔熷彂閫?%d 涓惊鐜?..\n', loop_count);
        end
    end
catch ME  
    release(radioTx);
    disp('TX stopped, radio released.');
    
    % 濡傛灉涓嶆槸鐢ㄦ埛涓诲姩 Ctrl+C 涓柇锛屽垯鎵撳嵃閿欒
    if ~strcmp(ME.identifier, 'MATLAB:strtearly')
        disp('-------- 寮傚父鎶ラ敊鍘熷洜濡備笅 --------');
        disp(ME.message); 
    end
end

