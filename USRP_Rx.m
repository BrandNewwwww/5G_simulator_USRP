% %% USRP 纭欢鎺ユ敹绔噰闆嗕唬鐮?(USRP_Rx.m)
% clear; clc;
% 
% % 1. 鍩虹鍙傛暟鑾峰彇
% load('tx_to_usrp.mat', 'final_tx_payload', 'simParams');
% payload_length = length(final_tx_payload); % 浣犲彂閫佺殑涓€涓ぇ鍖呴暱搴?(152931)
% 
% % 2. USRP 纭欢鍙傛暟閰嶇疆 (璇蜂慨鏀逛负鎺ユ敹绔殑 IP)
% rxPlatform      = 'X310';               
% rxIPAddress     = '192.168.40.3';       % 鎺ユ敹绔?USRP 鐨?IP 鍦板潃 (涓嶈鍜屽彂閫佺鍐欎竴鏍蜂簡)
% rxCenterFreq    = simParams.simulation.centerFrequency; 
% rxGain          = 15;                   % 鎺ユ敹澧炵泭 (dB) 
% rxClockRate     = 184.32e6;               
% rxDecimation    = 96;                  % 鎶藉彇鍥犲瓙锛?92M / 100 = 1.92 MHz
% 
% % 銆愬叧閿偣銆戯細鎴戜滑瑕佸綍澶氶暱鐨勬暟鎹紵
% % 涓轰簡淇濊瘉鍦ㄩ殢鏈哄紑鍚帴鏀剁殑鎯呭喌涓嬶紝涓€瀹氳兘瀹屾暣鍦扳€滄浣忊€濊嚦灏戜竴涓綘鍙戦€佺殑澶у寘锛?
% % 鎴戜滑閫氬父璁剧疆鍗曟鎴彇闀垮害涓?鍙戝皠鏁版嵁闀垮害鐨?3 鍊嶃€?
% capture_length  = payload_length * 3;   
% 
% % 3. 鍒濆鍖栨帴鏀剁瀵硅薄 (鍙傝€冨浘鐗囦腑鐨勬牸寮?
% radioRx = comm.SDRuReceiver(...
%     'Platform',             rxPlatform, ...
%     'IPAddress',            rxIPAddress, ...
%     'MasterClockRate',      rxClockRate, ...
%     'CenterFrequency',      rxCenterFreq, ...
%     'Gain',                 rxGain, ...
%     'DecimationFactor',     rxDecimation, ...
%     'SamplesPerFrame',      capture_length, ... 
%     'OutputDataType',       'double');
% 
% radioRx.OverrunOutputPort = true;
% 
% % 4. 鎵ц鏁版嵁閲囬泦
% disp(['姝ｅ湪鍚姩鎺ユ敹鏈?.. 鐩爣閲囬泦闀垮害: ', num2str(capture_length), ' 涓噰鏍风偣']);
% 
% len = uint32(0);
% % 棰勫垎閰嶅唴瀛橈紝淇濊瘉绯荤粺杩愯閫熷害
% rcvdSignal = complex(zeros(capture_length, 1)); 
% 
% try
%     % 鐢变簬纭欢鍚姩鏈変竴鐐圭偣寤惰繜锛屽墠鍑犲抚鍙兘鏄┖鐨勶紝鎴戜滑鐢ㄥ惊鐜‘淇濇嬁鍒版湁鏁堟暟鎹?
%     while len <= 0
%         [rcvdSignal, len, overrun] = step(radioRx);
%     end
% 
%     disp('鏁版嵁閲囬泦瀹屾垚锛佹鍦ㄤ繚瀛樻枃浠?..');
%     % 淇濆瓨渚涗笅涓€姝ヨВ鍖呬娇鐢?
%     save('rx_from_usrp.mat', 'rcvdSignal');
%     disp('宸蹭繚瀛樿嚦 rx_from_usrp.mat锛屽彲浠ヨ繘琛屾帴鏀剁瑙ｅ悓姝ヤ笌鍒嗘瀽浜嗐€?);
% 
% catch ME
%     disp('閲囬泦鍙戠敓閿欒銆?);
%     disp('-------- 閿欒璇︽儏 --------');
%     disp(ME.message);
% end
% % 鏃犺鎴愬姛澶辫触锛屽姟蹇呴噴鏀炬帴鏀舵満璧勬簮
% release(radioRx);
%% USRP 纭欢鎺ユ敹绔噰闆嗕唬鐮?(USRP_Rx.m) - 寮哄寲鐗?
clear; clc;

% 1. 鍩虹鍙傛暟鑾峰彇
load('tx_to_usrp.mat', 'final_tx_payload', 'simParams');

% 2. USRP 纭欢鍙傛暟閰嶇疆
rxPlatform      = 'X310';               
rxIPAddress     = '192.168.255.82';       
rxCenterFreq    = simParams.simulation.centerFrequency; 
rxGain          = 10;                   % 鎺ユ敹澧炵泭 (dB) 
rxSampleRate    = simParams.modulation.samplingRate; % 7.56 MHz for current scenario
rxDecimation    = 16;
rxClockRate     = rxSampleRate * rxDecimation;
fs              = rxSampleRate;

% 銆愭牳蹇冧慨鏀?1銆戯細鎸夌粷瀵圭墿鐞嗘椂闂存埅鍙?
capture_length   = length(final_tx_payload) * 3;
capture_duration = capture_length / fs;   

% 3. 鍒濆鍖栨帴鏀剁瀵硅薄
radioRx = comm.SDRuReceiver(...
    'Platform',             rxPlatform, ...
    'IPAddress',            rxIPAddress, ...
    'MasterClockRate',      rxClockRate, ...
    'CenterFrequency',      rxCenterFreq, ...
    'Gain',                 rxGain, ...
    'DecimationFactor',     rxDecimation, ...
    'SamplesPerFrame',      capture_length, ... 
    'OutputDataType',       'double');
radioRx.OverrunOutputPort = true;

% 4. 鎵ц鏁版嵁閲囬泦
disp(['姝ｅ湪鍚姩鎺ユ敹鏈?.. 鐩爣閲囬泦闀垮害: ', num2str(capture_length), ' 涓噰鏍风偣 (绾?', num2str(capture_duration), ' 绉?']);
len = uint32(0);
rcvdSignal = complex(zeros(capture_length, 1)); 

try
    while len <= 0
        % 銆愭牳蹇冧慨鏀?2銆戯細鎻愬彇 overrun 鐘舵€?
        [rcvdSignal, len, overrun] = step(radioRx);
    end
    
    disp('-> Capture completed.');
    if overrun
        warning('涓ラ噸璀﹀憡锛氬彂鐢熸帴鏀舵孩鍑?(Overrun - O)锛佺數鑴戝鐞嗛€熷害鏈窡涓婏紝鏁版嵁鍙兘瀛樺湪缁撴瀯鎬т涪鐐归敊浣嶏紒');
    else
        disp('-> No overrun reported.');
    end
    
    save('rx_from_usrp.mat', 'rcvdSignal');
    disp('Saved rx_from_usrp.mat.');
    
catch ME
    disp('RX capture error:');
    disp(ME.message);
end

release(radioRx);

