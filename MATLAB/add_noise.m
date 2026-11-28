% =========================================
% Enhancement 3 - Add Noise and BER Analysis
% =========================================
clc; clear; close all;

% -----------------------------------------
% 1. Read original PWL signal
% -----------------------------------------
data    = readmatrix('signal.pwl', 'FileType', 'text');
time    = data(:, 1);
voltage = data(:, 2);

fprintf('Read PWL signal: %d points\n', length(time));

% -----------------------------------------
% 2. Sample original bits
% -----------------------------------------
bit_duration  = 100e-6;
original_bits = [];
t = bit_duration * 0.75;

while t < 80 * bit_duration
    idx = find(time >= t, 1);
    if ~isempty(idx)
        original_bits(end+1) = voltage(idx) > 2.5;
    end
    t = t + bit_duration;
end

original_bits = original_bits(1:80);
fprintf('Original bits: %d\n', length(original_bits));

% -----------------------------------------
% 3. Test different SNR levels
% -----------------------------------------
snr_db_range = [0, 2, 4, 6, 8, 10, 12, 15, 20];
ber_results  = zeros(1, length(snr_db_range));

fprintf('\nSNR Analysis:\n');
fprintf('%-10s %-15s %-15s\n', 'SNR (dB)', 'Bit Errors', 'BER');

for s = 1:length(snr_db_range)
    snr_db  = snr_db_range(s);
    snr_lin = 10^(snr_db/10);

    % Signal power
    signal_power = mean(voltage.^2);

    % Noise power based on SNR
    noise_power = signal_power / snr_lin;
    noise_std   = sqrt(noise_power);

    % Add Gaussian noise to voltage signal
    noise         = noise_std * randn(size(voltage));
    noisy_voltage = voltage + noise;

    % Sample noisy bits
    noisy_bits = [];
    t = bit_duration * 0.75;
    while t < 80 * bit_duration
        idx = find(time >= t, 1);
        if ~isempty(idx)
            noisy_bits(end+1) = noisy_voltage(idx) > 2.5;
        end
        t = t + bit_duration;
    end
    noisy_bits = noisy_bits(1:80);

    % Calculate BER
    bit_errors      = sum(noisy_bits ~= original_bits);
    ber             = bit_errors / length(original_bits);
    ber_results(s)  = ber;

    fprintf('%-10.0f %-15d %-15.4f\n', snr_db, bit_errors, ber);
end

% -----------------------------------------
% 4. Plot BER vs SNR
% -----------------------------------------
figure(1);
semilogy(snr_db_range, ber_results + 1e-6, 'b-o', 'LineWidth', 2, ...
    'MarkerFaceColor', 'b', 'MarkerSize', 8);
xlabel('SNR (dB)');
ylabel('Bit Error Rate (BER)');
title('BER vs SNR for ASK Modulation');
grid on;
xlim([0 20]);
ylim([1e-4 1]);

% -----------------------------------------
% 5. Show noisy signal at specific SNR
% -----------------------------------------
test_snr    = 6;   % dB
snr_lin     = 10^(test_snr/10);
signal_power = mean(voltage.^2);
noise_power  = signal_power / snr_lin;
noise_std    = sqrt(noise_power);
noise        = noise_std * randn(size(voltage));
noisy_voltage = voltage + noise;

figure(2);
subplot(2,1,1);
plot(time*1e6, voltage, 'b-', 'LineWidth', 1.5);
title('Original Signal (No Noise)');
xlabel('Time (\mus)');
ylabel('Voltage (V)');
ylim([-1 6]);
grid on;

subplot(2,1,2);
plot(time*1e6, noisy_voltage, 'r-', 'LineWidth', 1);
title(sprintf('Noisy Signal (SNR = %d dB)', test_snr));
xlabel('Time (\mus)');
ylabel('Voltage (V)');
ylim([-1 6]);
grid on;

% -----------------------------------------
% 6. Attempt reconstruction at different SNR
% -----------------------------------------
function d = bits2dec(bits)
    d = sum(bits .* (2.^(length(bits)-1:-1:0)));
end

fprintf('\nReconstruction at different SNR levels:\n');
fprintf('%-10s %-20s %-10s\n', 'SNR (dB)', 'Recovered Text', 'Status');

for s = 1:length(snr_db_range)
    snr_db   = snr_db_range(s);
    snr_lin  = 10^(snr_db/10);
    signal_power = mean(voltage.^2);
    noise_power  = signal_power / snr_lin;
    noise_std    = sqrt(noise_power);
    noise        = noise_std * randn(size(voltage));
    noisy_voltage = voltage + noise;

    % Sample bits
    noisy_bits = [];
    t = bit_duration * 0.75;
    while t < 80 * bit_duration
        idx = find(time >= t, 1);
        if ~isempty(idx)
            noisy_bits(end+1) = noisy_voltage(idx) > 2.5;
        end
        t = t + bit_duration;
    end
    noisy_bits = noisy_bits(1:min(80, length(noisy_bits)));

    % Decode
    recovered = '';
    i = 1;
    while i + 15 <= length(noisy_bits)
        count    = bits2dec(noisy_bits(i:i+7));
        char_val = bits2dec(noisy_bits(i+8:i+15));
        if char_val > 0 && char_val < 128 && count > 0 && count < 20
            recovered = [recovered, repmat(char(char_val), 1, count)];
        end
        i = i + 16;
    end

    if strcmp(recovered, 'AAABBBCCDDDDEE')
        status = 'SUCCESS ✅';
    else
        status = 'FAIL ❌';
    end

    fprintf('%-10.0f %-20s %-10s\n', snr_db, recovered, status);
end

% -----------------------------------------
% 7. Summary
% -----------------------------------------
fprintf('\n==========================================\n');
fprintf('ENHANCEMENT 3 - NOISE ANALYSIS SUMMARY\n');
fprintf('==========================================\n');
fprintf('Modulation:        2-ASK\n');
fprintf('Bit duration:      100 microseconds\n');
fprintf('Carrier frequency: 10 MHz\n');
fprintf('Bits transmitted:  80\n');
fprintf('\nKey findings:\n');

% Find SNR where BER < 0.01
for s = 1:length(snr_db_range)
    if ber_results(s) < 0.01
        fprintf('BER < 0.01 achieved at SNR = %d dB\n', snr_db_range(s));
        break;
    end
end
fprintf('==========================================\n');