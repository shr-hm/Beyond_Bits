% =========================================
% Enhancement 3 - Error Correction
% Repetition Code (Rate 1/3)
% =========================================
clc; clear; close all;

% -----------------------------------------
% 1. Read original PWL signal
% -----------------------------------------
data    = readmatrix('signal.pwl', 'FileType', 'text');
time    = data(:, 1);
voltage = data(:, 2);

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
% 3. Encode with repetition code (each bit × 3)
% -----------------------------------------
encoded_bits = repelem(original_bits, 3);
fprintf('Encoded bits (3x repetition): %d\n', length(encoded_bits));

% -----------------------------------------
% 4. Helper function
% -----------------------------------------
function d = bits2dec(bits)
    d = sum(bits .* (2.^(length(bits)-1:-1:0)));
end

% -----------------------------------------
% 5. Test at different SNR levels
% -----------------------------------------
snr_db_range = [0, 2, 4, 6, 8, 10, 12, 15, 20];

fprintf('\n=====================================================\n');
fprintf('COMPARISON: Without vs With Error Correction\n');
fprintf('=====================================================\n');
fprintf('%-8s %-12s %-12s %-15s %-15s\n', ...
    'SNR(dB)', 'BER(no EC)', 'BER(with EC)', ...
    'No EC Result', 'With EC Result');

ber_no_ec   = zeros(1, length(snr_db_range));
ber_with_ec = zeros(1, length(snr_db_range));

for s = 1:length(snr_db_range)
    snr_db  = snr_db_range(s);
    snr_lin = 10^(snr_db/10);

    % Calculate noise
    signal_power = mean(voltage.^2);
    noise_power  = signal_power / snr_lin;
    noise_std    = sqrt(noise_power);

    % ---- WITHOUT ERROR CORRECTION ----
    noise         = noise_std * randn(size(voltage));
    noisy_voltage = voltage + noise;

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

    errors_no_ec      = sum(noisy_bits ~= original_bits);
    ber_no_ec(s)      = errors_no_ec / 80;

    % Decode without EC
    recovered_no_ec = '';
    i = 1;
    while i + 15 <= length(noisy_bits)
        count    = bits2dec(noisy_bits(i:i+7));
        char_val = bits2dec(noisy_bits(i+8:i+15));
        if char_val > 0 && char_val < 128 && count > 0 && count < 20
            recovered_no_ec = [recovered_no_ec, ...
                repmat(char(char_val), 1, count)];
        end
        i = i + 16;
    end

    % ---- WITH ERROR CORRECTION ----
    % Create noisy version of encoded bits
    % Simulate transmission of 240 bits (80 × 3)
    encoded_voltage = repelem(voltage, 3);
    encoded_time    = linspace(0, 80*bit_duration*3, length(encoded_voltage))';
    noise_ec        = noise_std * randn(size(encoded_voltage));
    noisy_encoded   = encoded_voltage + noise_ec;

    % Sample 240 bits
    received_bits = [];
    t2 = bit_duration * 0.75;
    while t2 < 240 * bit_duration
        idx = find(encoded_time >= t2, 1);
        if ~isempty(idx)
            received_bits(end+1) = noisy_encoded(idx) > 2.5;
        end
        t2 = t2 + bit_duration;
    end
    received_bits = received_bits(1:min(240, length(received_bits)));

    % Majority vote — decode every 3 bits
    corrected_bits = zeros(1, 80);
    for b = 1:80
        triplet = received_bits((b-1)*3+1 : (b-1)*3+3);
        corrected_bits(b) = round(mean(triplet));  % majority vote
    end

    errors_with_ec = sum(corrected_bits ~= original_bits);
    ber_with_ec(s) = errors_with_ec / 80;

    % Decode with EC
    recovered_ec = '';
    i = 1;
    while i + 15 <= length(corrected_bits)
        count    = bits2dec(corrected_bits(i:i+7));
        char_val = bits2dec(corrected_bits(i+8:i+15));
        if char_val > 0 && char_val < 128 && count > 0 && count < 20
            recovered_ec = [recovered_ec, ...
                repmat(char(char_val), 1, count)];
        end
        i = i + 16;
    end

    fprintf('%-8.0f %-12.4f %-12.4f %-15s %-15s\n', ...
        snr_db, ber_no_ec(s), ber_with_ec(s), ...
        recovered_no_ec, recovered_ec);
end

% -----------------------------------------
% 6. Plot BER comparison
% -----------------------------------------
figure(1);
semilogy(snr_db_range, ber_no_ec   + 1e-6, 'r-o', 'LineWidth', 2, ...
    'MarkerFaceColor', 'r', 'MarkerSize', 8, 'DisplayName', 'No Error Correction');
hold on;
semilogy(snr_db_range, ber_with_ec + 1e-6, 'b-s', 'LineWidth', 2, ...
    'MarkerFaceColor', 'b', 'MarkerSize', 8, 'DisplayName', 'With Repetition Code');
xlabel('SNR (dB)');
ylabel('Bit Error Rate (BER)');
title('BER vs SNR: Without vs With Error Correction');
legend('Location', 'southwest');
grid on;
xlim([0 20]);
ylim([1e-4 1]);

% -----------------------------------------
% 7. Show example noisy vs corrected signal
% -----------------------------------------
snr_demo    = 6;
snr_lin     = 10^(snr_demo/10);
signal_power = mean(voltage.^2);
noise_power  = signal_power / snr_lin;
noise_std    = sqrt(noise_power);
noise        = noise_std * randn(size(voltage));
noisy_voltage = voltage + noise;

figure(2);
subplot(3,1,1);
plot(time*1e6, voltage, 'b-', 'LineWidth', 2);
title('Original Signal');
ylabel('Voltage (V)');
ylim([-1 6]);
grid on;

subplot(3,1,2);
plot(time*1e6, noisy_voltage, 'r-', 'LineWidth', 1);
title(sprintf('Noisy Signal (SNR = %d dB)', snr_demo));
ylabel('Voltage (V)');
ylim([-1 6]);
grid on;

subplot(3,1,3);
% Show corrected signal
snr_lin2     = 10^(snr_demo/10);
encoded_v2   = repelem(voltage, 3);
enc_time2    = linspace(0, 80*bit_duration*3, length(encoded_v2))';
noise_ec2    = noise_std * randn(size(encoded_v2));
noisy_enc2   = encoded_v2 + noise_ec2;

rec_bits2 = [];
t3 = bit_duration * 0.75;
while t3 < 240 * bit_duration
    idx = find(enc_time2 >= t3, 1);
    if ~isempty(idx)
        rec_bits2(end+1) = noisy_enc2(idx) > 2.5;
    end
    t3 = t3 + bit_duration;
end
rec_bits2 = rec_bits2(1:min(240, length(rec_bits2)));

corr_bits2 = zeros(1, 80);
for b = 1:80
    trip = rec_bits2((b-1)*3+1 : (b-1)*3+3);
    corr_bits2(b) = round(mean(trip));
end

stairs(corr_bits2 * 5, 'g-', 'LineWidth', 2);
title('Corrected Signal (After Error Correction)');
ylabel('Voltage (V)');
ylim([-1 6]);
grid on;

% -----------------------------------------
% 8. Summary
% -----------------------------------------
fprintf('\n==========================================\n');
fprintf('ERROR CORRECTION SUMMARY\n');
fprintf('==========================================\n');
fprintf('Method: Repetition Code (Rate 1/3)\n');
fprintf('Each bit sent 3 times\n');
fprintf('Decoder: Majority vote\n\n');

% Find minimum SNR for success with and without EC
for s = 1:length(snr_db_range)
    if ber_no_ec(s) == 0
        fprintf('No EC:   Perfect recovery at SNR = %d dB\n', snr_db_range(s));
        break;
    end
end
for s = 1:length(snr_db_range)
    if ber_with_ec(s) == 0
        fprintf('With EC: Perfect recovery at SNR = %d dB\n', snr_db_range(s));
        break;
    end
end
fprintf('\nError correction improves noise tolerance!\n');
fprintf('==========================================\n');