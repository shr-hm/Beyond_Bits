
clc; clear; close all;


fprintf('   BEYOND BITS - END TO END PIPELINE\n');

% STAGE 1 - Data Source

fprintf('STAGE 1: DATA SOURCE\n');


text = 'AAABBBCCDDDDEE';
fprintf('Input text: %s\n', text);
fprintf('Length: %d characters\n', length(text));
fprintf('Total bits: %d\n\n', length(text)*8);


% STAGE 2 - Compression (Verilog/ModelSim)

fprintf('STAGE 2: RLE COMPRESSION (Verilog)\n');

data   = load('encoder_out.txt');
counts = data(:, 1);
chars  = data(:, 2);

fprintf('RLE Encoder Output:\n');
compressed_bits = 0;
for i = 1:length(counts)
    fprintf('  count=%d  char=%s\n', counts(i), char(chars(i)));
    compressed_bits = compressed_bits + 16;
end

original_bits = length(text) * 8;
fprintf('Original bits:    %d\n', original_bits);
fprintf('Compressed bits:  %d\n', compressed_bits);
fprintf('Compression Ratio: %.2f\n\n', original_bits/compressed_bits);


% STAGE 3 - PWL Generation

fprintf('STAGE 3: PWL GENERATION (MATLAB)\n');


pwl_data = readmatrix('signal.pwl', 'FileType', 'text');
fprintf('PWL file generated\n');
fprintf('Total time points: %d\n', length(pwl_data));
fprintf('Bit duration: 100 microseconds\n');
fprintf('Total duration: %.0f microseconds\n\n', max(pwl_data(:,1))*1e6);


% STAGE 4 - ASK Modulation (LTSpice)

fprintf('STAGE 4: ASK MODULATION (LTSpice)\n');
fprintf('Carrier frequency: 10 MHz\n');
fprintf('Carrier amplitude: 5V\n');
fprintf('Modulation type:   ASK (On-Off Keying)\n');
fprintf('B1 expression: V=if(V(Digital)>2.5,abs(V(Carrier)),0)\n\n');

% STAGE 5 - ASK Demodulation (LTSpice)

fprintf('STAGE 5: ASK DEMODULATION (LTSpice)\n');

fprintf('Demodulator components:\n');
fprintf('  D1: 1N4148 diode (rectifier)\n');
fprintf('  C1: 1n capacitor (envelope smoother)\n');
fprintf('  R2: 1k resistor (discharge)\n');
fprintf('  RC time constant: 1 microsecond\n');
fprintf('  B2: Comparator threshold 0.5V\n\n');


% STAGE 6 - Reconstruction (MATLAB)

fprintf('STAGE 6: RECONSTRUCTION (MATLAB)\n');

rec_data = readmatrix('recovered.txt', 'FileType', 'text');
time     = rec_data(:, 1);
voltage  = rec_data(:, 2);

fprintf('LTSpice output read: %d points\n', length(time));
fprintf('Time range: 0 to %.0f us\n', max(time)*1e6);

% Sample bits
bit_duration = 100e-6;
sampled_bits = [];
t = bit_duration * 0.75;

while t < 8000e-6
    idx = find(time >= t, 1);
    if ~isempty(idx)
        sampled_bits(end+1) = voltage(idx) > 2.5;
    end
    t = t + bit_duration;
end

sampled_bits = sampled_bits(1:min(80, length(sampled_bits)));
fprintf('Sampled bits: %d\n', length(sampled_bits));

% Helper function
function d = bits2dec(bits)
    d = sum(bits .* (2.^(length(bits)-1:-1:0)));
end

% RLE Decode
fprintf('\nRLE Decoding:\n');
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


% FINAL RESULT


fprintf('FINAL RESULT\n');
fprintf('==========================================\n');
fprintf('Original text:    %s\n', text);
fprintf('Recovered text:   %s\n', recovered_text);

if strcmp(recovered_text, text)
    fprintf('STATUS: SUCCESS - Data recovered correctly!\n');
else
    fprintf('STATUS: MISMATCH \n');
end


fprintf('PERFORMANCE METRICS\n');
fprintf('------------------------------------------\n');
fprintf('Original bits:      %d\n', original_bits);
fprintf('Compressed bits:    %d\n', compressed_bits);
fprintf('Compression Ratio:  %.2f\n', original_bits/compressed_bits);
fprintf('Bits saved:         %d\n', original_bits - compressed_bits);
fprintf('Space saving:       %.1f%%\n', (1 - compressed_bits/original_bits)*100);
fprintf('==========================================\n');


% PLOTS


% Plot 1 - PWL Signal
figure(1);
plot(pwl_data(:,1)*1e6, pwl_data(:,2), 'b-', 'LineWidth', 1.5);
title('Stage 3: PWL Waveform (Compressed Bit Stream)');
xlabel('Time (\mus)');
ylabel('Voltage (V)');
ylim([-0.5 6]);
grid on;

% Plot 2 - Recovered Signal from LTSpice
figure(2);
plot(time*1e6, voltage, 'r-', 'LineWidth', 1.5);
title('Stage 6: Recovered Signal from LTSpice');
xlabel('Time (\mus)');
ylabel('Voltage (V)');
ylim([-0.5 6]);
grid on;

% Plot 3 - Sampled Bits
figure(3);
stem(sampled_bits, 'g', 'LineWidth', 1.5);
title('Stage 6: Sampled Bits from Recovered Signal');
xlabel('Bit Index');
ylabel('Bit Value');
grid on;

% Plot 4 - Compression Comparison
figure(4);
bar([original_bits, compressed_bits], 'FaceColor', [0.2 0.6 0.8]);
set(gca, 'XTickLabel', {'Original', 'Compressed'});
title('Compression Performance');
ylabel('Number of Bits');
ylim([0, original_bits * 1.2]);
annotation('textbox', [0.2 0.7 0.1 0.1], ...
    'String', sprintf('%d bits', original_bits), ...
    'EdgeColor', 'none', 'FontSize', 12);
annotation('textbox', [0.6 0.55 0.1 0.1], ...
    'String', sprintf('%d bits', compressed_bits), ...
    'EdgeColor', 'none', 'FontSize', 12);
grid on;