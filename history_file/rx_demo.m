rng(42);  % 设置随机数种子为42
% %% USRP 参数初始化
rxPlatform      = 'X310';               
rxIPAddress     = '192.168.255.82';       
rxCenterFreq    = 2.5e9;
rxGain          = 5;                   % 接收增益 (dB) 
rxClockRate     = 184.32e6;               
rxDecimation    = 96;                  
fs              = rxClockRate / rxDecimation; % 1.92 MHz

% % 【核心修改 1】：按绝对物理时间截取
% capture_duration = 1; % 强制录制 3 秒钟 (足以覆盖十几个循环周期)
% capture_length   = round(fs * capture_duration);   

% 3. 初始化接收端对象
radio = comm.SDRuReceiver(...
    'Platform',             rxPlatform, ...
    'IPAddress',            rxIPAddress, ...
    'MasterClockRate',      rxClockRate, ...
    'CenterFrequency',      rxCenterFreq, ...
    'Gain',                 rxGain, ...
    'DecimationFactor',     rxDecimation, ...
    'OutputDataType',       'double',...
    'SamplesPerFrame',      100000*2.5);
radio.OverrunOutputPort = true;

%% 相关输出参数初始化
len = uint64(0);
rcvdSignal = complex(zeros(20, 2));
% disp(simParams.usrpRX);
disp(['数据采集进行中...']);

hlog = dsp.SignalSink;

% 按照设定的接收次数循环接收
for idx = 1:20
    % 当SDRu System对象输出有效时，继续访问SDRu系统对象输出，直到输出有效为止
    while len <= 0
        [rcvdSignal, len, overrun, timestamps] = step(radio);
    end
    if overrun ~= 0
        sprintf("接收数据未连续（不完整）\n");
    end
    % 当SDRu System对象输出有效时，解码接收到的消息
    if (len > 0)
        hlog(rcvdSignal);
    else
        sprintf("未接收到信号\n");
    end
    len = uint32(0);
end

disp(['数据采集结束！']);
release(radio);

RXusrp_data = hlog.Buffer;

% zc同步
transmitSignalLength = 16378; % 发送信号的长度(需要修改)
zcLength = 503;  % ZC序列的长度（可以根据需求调整）
zcSeed = 25;    % ZC序列的种子值（可以根据需求调整）
zcSequence = zadoffChuSeq(zcSeed, zcLength);  % 生成ZC序列

% index = xcorr(zcSequence, RXusrp_data);
% [~, maxIndex] = max(abs(index));
% startID = length(RXusrp_data) - maxIndex + zcLength + 1;
% endID = startID + transmitSignalLength - 1;
% RXusrp_data = RXusrp_data(startID:endID);

[corr,index] = xcorr(zcSequence, RXusrp_data);
[~, maxIndex] = max(abs(corr));

figure;
plot(abs(corr));
title('信道同步性能');
xlabel('时间延迟(s)');
ylabel('相关度');

startID = maxIndex + zcLength + 1;
endID = startID + transmitSignalLength - 1;
RXusrp_data = RXusrp_data(startID:endID);

save('RXusrp_data.mat', 'RXusrp_data', '-v7.3'); % 保存接收到的信息
