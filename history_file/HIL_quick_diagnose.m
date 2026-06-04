%% Quick diagnostics for USRP HIL waveform capture
clear; clc;

load('tx_to_usrp.mat', 'final_tx_payload', 'simParams');

fprintf('=== TX payload ===\n');
fprintf('Sample rate: %.6f MHz\n', simParams.modulation.samplingRate/1e6);
fprintf('Length     : %d samples\n', length(final_tx_payload));
fprintf('RMS        : %.6g\n', rms(final_tx_payload(:)));
fprintf('Peak abs   : %.6g\n', max(abs(final_tx_payload(:))));
fprintf('abs>0.95   : %.3f %%\n', 100*mean(abs(final_tx_payload(:)) > 0.95));

if exist('rx_from_usrp.mat', 'file') ~= 2
    fprintf('\nrx_from_usrp.mat not found. Run USRP_Rx.m first.\n');
    return;
end

load('rx_from_usrp.mat', 'rcvdSignal');
fs = simParams.modulation.samplingRate;

fprintf('\n=== RX capture ===\n');
fprintf('Length     : %d samples\n', length(rcvdSignal));
fprintf('Duration   : %.6f s\n', length(rcvdSignal)/fs);
fprintf('RMS        : %.6g\n', rms(rcvdSignal(:)));
fprintf('Peak abs   : %.6g\n', max(abs(rcvdSignal(:))));
fprintf('abs>0.95   : %.3f %%\n', 100*mean(abs(rcvdSignal(:)) > 0.95));
fprintf('DC         : %.6g%+.6gj\n', real(mean(rcvdSignal(:))), imag(mean(rcvdSignal(:))));

large_zc_len = 211;
large_zc_root = 1;
gen_zc = @(N, u) exp(-1j * pi * u * (0:N-1) .* (1:N) / N).';
large_zc = gen_zc(large_zc_len, large_zc_root);

[corr_large, lags_large] = xcorr(rcvdSignal, large_zc);
[peak_val, max_idx] = max(abs(corr_large));
sync_start_idx = lags_large(max_idx) + 1;

mask = true(size(corr_large));
guard = 500;
mask(max(1,max_idx-guard):min(length(mask),max_idx+guard)) = false;
side_val = max(abs(corr_large(mask)));

fprintf('\n=== Large ZC sync ===\n');
fprintf('Start index: %d\n', sync_start_idx);
fprintf('Peak       : %.6g\n', peak_val);
fprintf('Peak/side  : %.2f dB\n', 20*log10(peak_val/max(side_val, eps)));

if sync_start_idx > 0 && sync_start_idx + large_zc_len - 1 <= length(rcvdSignal)
    rx_zc = rcvdSignal(sync_start_idx:sync_start_idx+large_zc_len-1);
    phase_err = unwrap(angle(rx_zc(:) .* conj(large_zc(:))));
    fit_line = polyfit((0:large_zc_len-1).', phase_err, 1);
    cfo_hz = fit_line(1) * fs / (2*pi);
    fprintf('Coarse CFO : %.2f Hz\n', cfo_hz);
end
