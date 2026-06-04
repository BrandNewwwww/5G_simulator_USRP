%% USRP 纭欢鍦ㄧ幆 - 鎺ユ敹绔В鍚屾銆佷俊鍙锋敞鍏ヤ笌鍏ㄦ櫙鍒嗘瀽 
%甯у悓姝ワ紝淇″彿鎻愬彇锛屾槦搴у浘锛孭DP锛孋FR锛孊ER锛屽悶鍚愰噺锛屾敹鍙戝姛鐜囪氨

clear; clc; close all;
%% 1. 鍔犺浇鍙傛暟涓庣湡瀹炴暟鎹?
disp('=== 1. 鍔犺浇鍙戦€佺鍙傛暟涓庢帴鏀剁鍘熷鏁版嵁 ===');
rng(2026);
load('tx_to_usrp.mat', 'simParams', 'final_tx_payload');
load('rx_from_usrp.mat', 'rcvdSignal');
%rcvdSignal = final_tx_payload;
% 銆愭牳蹇冨弬鏁拌瀹氬尯銆戯細璇锋牴鎹疄闄呯‖浠舵儏鍐靛井璋冭繖閲?
fs = simParams.modulation.samplingRate; % must match Vienna waveform and USRP sample rate
manual_cfo_hz = 0;        % extra manual CFO trim after automatic ZC estimate, Hz
timing_offset = 0;       % 鏃跺簭寰皟鏃嬮挳銆傜敤浜庤ˉ鍋跨‖浠朵綆閫氭护娉㈠櫒鐨勭兢鏃跺欢锛岄€氬父鍦?-5 鍒?+5 涔嬮棿銆?
%% 2. 杩樺師鍚屾瀛楀吀 (閫傞厤鍏ㄦ柊鐨勨€滈槻寮硅。鈥濆弻淇濇姢缁撴瀯)
large_zc_len  = 211; large_zc_root  = 1;
small_zc_len  = 71;  small_zc_root  = 2;
nFrames       = simParams.simulation.nFrames;
% 銆愭牳蹇冧慨鏀?1锛氭柊澧炲ぇ灏忎繚鎶ら棿闅旂殑瀹氫箟銆?
large_guard_len = 100; % 澶у悓姝ュ悗鐨勪繚鎶ゅ甫
small_guard_len = 100; % 姣忎竴甯у皬鍚屾鍓嶇殑闃插脊琛?
gen_zc = @(N, u) exp(-1j * pi * u * (0:N-1) .* (1:N) / N).';
large_zc = gen_zc(large_zc_len, large_zc_root);
small_zc = gen_zc(small_zc_len, small_zc_root);
% 銆愭牳蹇冧慨鏀?2锛氬€掓帹鍗曞抚绾噣 OFDM 鏁版嵁鐨勯暱搴︼紝鍑忓幓灏忎繚鎶ゅ甫銆?
frame_len = (length(final_tx_payload) - large_zc_len - large_guard_len) / nFrames - small_zc_len - small_guard_len;
disp(['-> 瑙ｆ瀽鍑虹殑绾噣 OFDM 鍗曞抚闀垮害涓? ', num2str(frame_len), ' 涓噰鏍风偣']);
%% 3. 缁樺埗鏀跺彂淇″彿鍔熺巼璋卞瘑搴?(PSD)
disp('=== 2. 缁樺埗鏀跺彂淇″彿鍔熺巼璋?===');
figure('Name', '瀹為獙锛氭敹鍙戝熀甯︿俊鍙峰姛鐜囪氨瀵规瘮', 'Position', [100, 100, 800, 600]);
subplot(2,1,1);
pwelch(final_tx_payload, [], [], [], fs, 'centered');
title('鍙戝皠绔函鍑€淇″彿鍔熺巼璋?(Tx - 浠跨湡鍣ㄧ敓鎴?');
subplot(2,1,2);
pwelch(rcvdSignal, [], [], [], fs, 'centered');
title('鎺ユ敹绔け鐪熶俊鍙峰姛鐜囪氨 (Rx - 缁忚繃 USRP 绌哄彛浼犺緭)');
%% 4. 绗竴灞傜牬瑙ｏ細鍏ㄥ眬澶у悓姝ュ宄?
disp('=== 3. 瀵绘壘鍏ㄥ眬澶у悓姝ュ嘲鍊?(纭畾鏁版嵁鍖呯粷瀵硅捣鐐? ===');
[corr_large, lags_large] = xcorr(rcvdSignal, large_zc);
[~, max_idx_large] = max(abs(corr_large));
sync_start_idx = lags_large(max_idx_large) + 1;
rx_large_zc = rcvdSignal(sync_start_idx : sync_start_idx + large_zc_len - 1);
zc_phase = unwrap(angle(rx_large_zc(:) .* conj(large_zc(:))));
zc_fit = polyfit((0:large_zc_len-1).', zc_phase, 1);
auto_cfo_hz = zc_fit(1) * fs / (2*pi);
total_cfo_hz = auto_cfo_hz + manual_cfo_hz;
figure('Name', '澶у悓姝ュ宄伴浄杈惧浘'); 
plot(lags_large, abs(corr_large), 'LineWidth', 1.2); 
title('澶у悓姝?(Large ZC) 浜掔浉鍏抽浄杈惧浘');
xlabel('Lag (samples)'); ylabel('Correlation magnitude');
grid on;
disp(['-> 澶у悓姝ョ簿鍑嗗畾浣嶏紒鏁版嵁鍖呰捣鐐圭储寮? ', num2str(sync_start_idx)]);
fprintf('-> ZC coarse CFO estimate: %.2f Hz, manual trim: %.2f Hz, total: %.2f Hz\\n', auto_cfo_hz, manual_cfo_hz, total_cfo_hz);
% 銆愭牳蹇冧慨鏀?3锛氳绠楃涓€涓皬鍚屾鐨勬湡鏈涚墿鐞嗚捣鐐广€?
% 璺ㄨ繃澶у悓姝ャ€佸ぇ淇濇姢甯︼紝浠ュ強绗竴涓皬淇濇姢甯?
expected_small_zc_start = sync_start_idx + large_zc_len + large_guard_len + small_guard_len;
%% 5. 鍒濆鍖栫淮涔熺撼浠跨湡鍣ㄦ帴鏀舵満
disp('=== 4. 鍞ら啋缁翠篃绾充豢鐪熷櫒鎺ユ敹渚ч摼璺?===');       
iSweep = 1; 
simParams.UpdateSweepValue(iSweep);
[Links, BS, UE] = Topology.getTopology(simParams);
Links = simParams.initializeLinks(Links, BS, UE);
nBS = length(BS); nUE = length(UE);
collected_results = cell(1, nFrames);
%% 6. 绗簩灞傜牬瑙ｏ細閫愬抚鍒囧壊涓庣淮涔熺撼瑙ｈ皟寮曟搸
disp('=== 5. 寮€濮嬮€愬抚瑙ｅ寘骞堕€佸叆缁翠篃绾宠В鐮佹牳蹇?===');
for iFrame = 1:nFrames
    % 鏇存柊鍐呴儴閾捐矾鐘舵€?
    for iBS = 1:nBS
        for iLink = 1:length(Links)
            if simParams.simulation.simulateDownlink && ~isempty(Links{BS{iBS}.ID, iLink})
                Links{BS{iBS}.ID, iLink}.updateLink(simParams, Links, iFrame);
            end
        end
    end
    % ---- 鏍稿績鎿嶄綔 A锛氳嚜閫傚簲灏忓悓姝ュ宄?(鎶?SFO 婕傜Щ) ----
    % 銆愭牳蹇冧慨鏀?4锛氬ぇ骞呮斁瀹芥悳绱㈢獥鍙ｏ紝骞跺皢閿氱偣璁句负鏈熸湜璧风偣銆?
    search_window_size = small_zc_len + 2000; % 鐣欏嚭 2000 涓偣鐨勫啑浣欏鎶楃‖浠舵椂閽熸紓绉?
    window_start = max(1, expected_small_zc_start - 1000); % 寰€鍓嶇湅 1000 鐐?
    window_end = window_start + search_window_size - 1;
    if window_end > length(rcvdSignal)
        error(['Frame ', num2str(iFrame), ' exceeds captured RX signal length.']);
    end
    search_window = rcvdSignal(window_start:window_end);
    [corr_small, lags_small] = xcorr(search_window, small_zc);
    [~, max_idx_small] = max(abs(corr_small));
    exact_small_zc_start = window_start + lags_small(max_idx_small) + 1;
    
    % ========================================================
    % % >>> 鏍稿績淇敼锛氬甯ф娊鏍峰睍绀哄皬鍚屾闆疯揪鍥?(绗?1, 2, 10, 20 甯? <<<
    % frames_to_show = []; % 浣犳兂鐪嬪摢鍑犲抚锛岀洿鎺ユ敼杩欎釜鏁扮粍灏辫锛?
    % 
    % if ismember(iFrame, frames_to_show)
    %     % 濡傛灉鏄涓€娆¤Е鍙戠敾鍥撅紝灏辨柊寤轰竴涓ぇ鐢诲竷
    %     if iFrame == frames_to_show(1)
    %         figure('Name', '灏忓悓姝ュ宄版娊鏍锋鏌?(楠岃瘉闃插脊琛ｆ槸鍚﹀叏灞€鏈夋晥)', 'Position', [150, 150, 1000, 800]);
    %     end
    % 
    %     % 纭畾褰撳墠搴旇鐢诲湪 2x2 鎷煎浘鐨勭鍑犱釜鏍煎瓙閲?
    %     plot_idx = find(frames_to_show == iFrame);
    %     subplot(2, 2, plot_idx); 
    % 
    %     plot(lags_small, abs(corr_small), 'LineWidth', 1.2, 'Color', '#77AC30');
    %     title(sprintf('绗?%d 甯у皬鍚屾灞€閮ㄥ宄伴浄杈惧浘', iFrame));
    %     xlabel('鎼滅储绐楀彛鍐呯殑鐩稿寤惰繜 (Lags)'); 
    %     ylabel('鐩稿叧绯绘暟骞呭€?);
    %     grid on;
    % end
    % ========================================================

    % ---- 鏍稿績鎿嶄綔 B锛氬垏闄ゅ皬鍚屾锛屾彁鍙栫函鍑€鏁版嵁 ----
    frame_data_start = exact_small_zc_start + small_zc_len + timing_offset;
    frame_data_end   = frame_data_start + frame_len - 1;
    pure_rx_frame    = rcvdSignal(frame_data_start:frame_data_end);
    % 銆愭牳蹇冧慨鏀?5锛氭洿鏂颁笅涓€甯х殑鏈熸湜璧风偣锛岄槻姝㈢疮绉宸€?
    % 涓嬩竴涓皬鍚屾 = 褰撳墠灏忓悓姝ョ湡瀹炵偣 + 灏忓悓姝ラ暱搴?+ 鏁版嵁闀垮害 + 涓嬩竴涓皬淇濇姢甯?
    expected_small_zc_start = exact_small_zc_start + small_zc_len + frame_len + small_guard_len;
    % 寮哄埗鍒楀悜閲?
    if size(pure_rx_frame, 2) == 1
        pure_rx_frame = pure_rx_frame(:); 
    end
    % ---- 鏍稿績鎿嶄綔 C锛欳FO 杞芥尝棰戝亸琛ュ伩 ----(寮€澶村凡缁忚涓?锛屼笉琛ュ伩锛?
    t_vec = ((frame_data_start:frame_data_end).' - 1) / fs;
    pure_rx_frame = pure_rx_frame .* exp(-1j * 2 * pi * total_cfo_hz * t_vec);
    % ---- 鏍稿績鎿嶄綔 D锛氭敞鍏ョ淮涔熺撼浠跨湡鍣?----
    for iBS = 1:nBS
        BS{iBS}.generateTransmitSignal(Links);
    end
    primaryLink = Links{UE{1}.TransmitBS(1), UE{1}.ID};
    primaryLink.generateReceiveSignal(); 
    % 绮惧噯鍔熺巼褰掍竴鍖?
    zc_rms_ref = rms(large_zc);
    current_zc_rms = rms(rcvdSignal(sync_start_idx : sync_start_idx+large_zc_len-1));
    power_scale = zc_rms_ref / current_zc_rms;
    pure_rx_frame = pure_rx_frame * power_scale;
    % 瑕嗙洊鐪熷疄鏁版嵁骞惰В鐮?
    primaryLink.ReceiveSignal = pure_rx_frame;
    if simParams.simulation.simulateDownlink
        for iUE = 1:nUE
            UE{iUE}.processReceiveSignal(pure_rx_frame, Links, simParams);
        end
    end
    % ---- 鏍稿績鎿嶄綔 E锛氭嫤鎴暟鎹紝绾墜宸ョ敾鍥?(浠呭湪绗?甯х敾) ----
    if iFrame == 1
        rx_symbols = primaryLink.Modulator.text; 
        figure('Name', '瀹為獙锛氱┖鍙ｆ帴鏀舵槦搴у浘');
        plot(real(rx_symbols(:)), imag(rx_symbols(:)), 'r.', 'MarkerSize', 4);
        title(['瀹為檯鐗╃悊绌哄彛鎺ユ敹鏄熷骇鍥?(Rx) - 褰撳墠棰戝亸琛ュ伩: ', num2str(total_cfo_hz), ' Hz']);
        xlabel('I'); ylabel('Q'); grid on; axis square;
        xlim([-2 2]); ylim([-2 2]);
        H_est = primaryLink.Modulator.Channel(:,:,1,1); 
        figure('Name', '瀹為獙锛氫俊閬撻鐜囧搷搴?(CFR)');
        mesh(abs(H_est));
        title('鐗╃悊绌哄彛淇￠亾棰戠巼鍝嶅簲浼拌');
        xlabel('OFDM symbol'); ylabel('Subcarrier index'); zlabel('Magnitude');
        grid on;
        H_est_time = ifft(H_est, [], 1);
        pdp = mean(abs(H_est_time).^2, 2); 
        figure('Name', '瀹為獙锛氬姛鐜囧欢杩熻氨 (PDP)');
        plot(10*log10(pdp), 'LineWidth', 2, 'Color', '#D95319');
        title('淇￠亾鍔熺巼寤惰繜璋?(Power Delay Profile)');
        xlabel('澶氬緞寤惰繜 (Tap Index)'); ylabel('鐩稿鍔熺巼 (dB)'); grid on;
    end
    % ---- 鏍稿績鎿嶄綔 E锛氭嫤鎴暟鎹紝鏆村姏瀵绘壘杞欢鐪熷疄鍒€鍙?----
    % if iFrame == 1
    %     figure('Name', '鑷洖鐜垁鍙ｆ壂鎻忔祴璇?, 'Position', [100, 100, 1200, 800]);
    % 
    %     % 鎴戜滑鍦?-20 鍒?+20 涔嬮棿鎵弿鍒囩墖鍒€鍙?
    %     scan_range = 8:1:16; % 閫?7 涓吀鍨嬪€?
    % 
    %     for k = 1:length(scan_range)
    %         test_offset = scan_range(k);
    % 
    %         % 涓存椂鍒囩墖
    %         tmp_start = exact_small_zc_start + small_zc_len + test_offset;
    %         tmp_end   = tmp_start + frame_len - 1;
    %         tmp_frame = rcvdSignal(tmp_start : tmp_end);
    %         if size(tmp_frame, 2) == 1, tmp_frame = tmp_frame(:); end
    % 
    %         % 閫佸叆浠跨湡鍣ㄨВ璋?(瑕嗙洊鏁版嵁)
    %         primaryLink.ReceiveSignal = tmp_frame;
    %         for iUE = 1:nUE
    %             UE{iUE}.processReceiveSignal(tmp_frame, Links, simParams);
    %         end
    % 
    %         % 鎻愬彇姝ｇ‘鐨勬槦搴у浘鏁版嵁
    %         rx_symbols_test = primaryLink.Modulator.text; 
    % 
    %         % 鐢诲湪瀛愬浘閲?
    %         subplot(2, 4, k);
    %         plot(real(rx_symbols_test(:)), imag(rx_symbols_test(:)), 'r.', 'MarkerSize', 2);
    %         title(['Offset = ', num2str(test_offset)]);
    %         axis square; xlim([-2 2]); ylim([-2 2]); grid on;
    %     end
    % end
    % 鏀堕泦璇爜鐜囨暟鎹?
    primaryLink.calculateSNR(simParams.constants.BOLTZMANN, simParams.phy.temperature);
    collected_results{iFrame} = primaryLink.getResults(simParams.simulation.saveData);
    fprintf('-> Frame %02d/%02d 瑙ｇ爜鍒嗘瀽瀹屾瘯.\n', iFrame, nFrames);
end
%% 7. 鏈€缁堟€ц兘缁熻 (BER & 鍚炲悙閲?
disp('=== 6. 鎵嬪伐缁熻鏈€缁堟€ц兘鎸囨爣 ===');
throughput_mbps = zeros(1, nFrames);
bler = zeros(1, nFrames);
for i = 1:nFrames
    res = collected_results{i};
    throughput_mbps(i) = res.throughput * 1e-6; 
    bler(i) = res.BLER;
end
figure('Name', '瀹為獙锛氱郴缁熷悶鍚愰噺涓庤鍧楃巼缁熻', 'Position', [150, 150, 800, 400]);
yyaxis left;
plot(1:nFrames, throughput_mbps, '-o', 'LineWidth', 2);
ylabel('鐬椂鍚炲悙閲?(Mbps)');
ylim([0, max(throughput_mbps)*1.2 + 0.1]); 
yyaxis right;
plot(1:nFrames, bler, '-s', 'LineWidth', 2);
ylabel('璇潡鐜?(BLER)');
ylim([-0.1, 1.1]);
title('鐗╃悊灞傜┖鍙ｄ紶杈撳疄鏃舵€ц兘鐩戞帶');
xlabel('鏁版嵁甯у簭鍙?(Frame Index)');
grid on;
save('HIL_Final_Results.mat', 'rcvdSignal', 'collected_results');
disp('=== 娴嬭瘯瀹屾瘯锛?==');

