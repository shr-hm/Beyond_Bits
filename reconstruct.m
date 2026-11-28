% =========================================
% Reconstruct from LTSpice V(recovered)
% =========================================
clc; clear; close all;
% -----------------------------------------
% 1. Read LTSpice exported file
% -----------------------------------------
data    = readmatrix('recovered.txt', 'FileType', 'text');
time    = data(:, 1);
voltage = data(:, 2);
fprintf('Read %d data points\n', length(time));
fprintf('Time range: 0 to %.1f us\n', max(time)*1e6);
fprintf('Max voltage: %.2f V\n', max(voltage));
fprintf('Min voltage: %.2f V\n', min(voltage));
% -----------------------------------------
% 2. Plot recovered signal
% -----------------------------------------
figure;
plot(time*1e6, voltage, 'b-', 'LineWidth', 1.5);
title('Demodulated Signal from LTSpice V(recovered)');
xlabel('Time (\mus)');
ylabel('Voltage (V)');
ylim([-0.5 6]);
grid on;
% -----------------------------------------
% 3. Sample one bit per bit period
%    sample at 75% of each bit period
% -----------------------------------------
bit_duration = 100e-6;
sampled_bits = [];
t = bit_duration * 0.75;
while t < 8000e-6        % 80 bits × 100μs
    idx = find(time >= t, 1);
    if ~isempty(idx)
        sampled_bits(end+1) = voltage(idx) > 2.5;
    end
    t = t + bit_duration;
end
fprintf('\nSampled %d bits\n', length(sampled_bits));
disp(sampled_bits);
% -----------------------------------------
% helper function
% -----------------------------------------
function d = bits2dec(bits)
d = sum(bits .* (2.^(length(bits)-1:-1:0)));
end
% -----------------------------------------
% 4. Decode RLE pairs
% -----------------------------------------
fprintf('\nDecoded RLE pairs:\n');
recovered_text = '';
i = 1;
while i + 15 <= length(sampled_bits)
    count    = bits2dec(sampled_bits(i:i+7));
    char_val = bits2dec(sampled_bits(i+8:i+15));
    if char_val > 0 && count > 0
        recovered_text = [recovered_text, repmat(char(char_val), 1, count)];
        fprintf('  count=%d  char=%s\n', count, char(char_val));
    end
    i = i + 16;
end
% -----------------------------------------
% 5. Final result
% -----------------------------------------
fprintf('\n=============================\n');
fprintf('Original text:  AAABBBCCDDDDEE\n');
fprintf('Recovered text: %s\n', recovered_text);
if strcmp(recovered_text, 'AAABBBCCDDDDEE')
    fprintf('SUCCESS - Data recovered correctly!\n');
else
    fprintf('MISMATCH - Check bit sampling\n');
end
fprintf('=============================\n');
% -----------------------------------------
% 6. Compression stats
% -----------------------------------------
original_bits   = length('AAABBBCCDDDDEE') * 8;
compressed_bits = 80;
fprintf('\nOriginal bits:    %d\n', original_bits);
fprintf('Compressed bits:  %d\n', compressed_bits);
fprintf('Compression Ratio: %.2f\n', original_bits/compressed_bits);
% -----------------------------------------
% 7. Plot sampled bits
% -----------------------------------------
figure;
stem(sampled_bits, 'r', 'LineWidth', 1.5);
title('Sampled Bits from LTSpice V(recovered)');
xlabel('Bit Index');
ylabel('Bit Value');
grid on;
