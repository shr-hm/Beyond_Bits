% =========================================
% RLE Encoder Output to PWL File Generator
% =========================================
clc; clear; close all;

% -----------------------------------------
% 1. Read encoder output from ModelSim
% -----------------------------------------
data   = load('encoder_out.txt');
counts = data(:, 1);
chars  = data(:, 2);

fprintf('Encoder output read:\n');
for i = 1:length(counts)
    fprintf('  count=%d  char=%s (ASCII %d)\n', counts(i), char(chars(i)), chars(i));
end

% -----------------------------------------
% 2. Convert to binary bit stream
% -----------------------------------------
bit_stream = [];
for i = 1:length(counts)
    count_bits = dec2bin(counts(i), 8) - '0';
    char_bits  = dec2bin(chars(i),  8) - '0';
    bit_stream = [bit_stream, count_bits, char_bits];
end

fprintf('\nBit stream (%d bits total):\n', length(bit_stream));
disp(bit_stream);

% -----------------------------------------
% 3. PWL parameters
% -----------------------------------------
bit_duration = 100e-6;  
v_high       = 5.0;
v_low        = 0.0;
rise_time    = 1e-9;

% -----------------------------------------
% 4. Generate PWL time-voltage pairs
% -----------------------------------------
time_vec    = [];
voltage_vec = [];

t = 0;
for i = 1:length(bit_stream)
    v = bit_stream(i) * v_high;
    time_vec    = [time_vec,    t,                             t + rise_time];
    voltage_vec = [voltage_vec, v,                             v            ];
    time_vec    = [time_vec,    t + bit_duration - rise_time,  t + bit_duration];
    voltage_vec = [voltage_vec, v,                             v              ];
    t = t + bit_duration;
end

% -----------------------------------------
% 5. Write PWL file
% -----------------------------------------
fid = fopen('signal.pwl', 'w');
for i = 1:length(time_vec)
    fprintf(fid, '%.9e %.4f\n', time_vec(i), voltage_vec(i));
end
fclose(fid);
fprintf('\nPWL file written: signal.pwl\n');

% -----------------------------------------
% 6. Plot the waveform
% -----------------------------------------
figure;
plot(time_vec * 1e6, voltage_vec, 'b-', 'LineWidth', 1.5);
xlabel('Time (\mus)');
ylabel('Voltage (V)');
title('PWL Waveform from RLE Encoder Output');
ylim([-0.5, 6]);
grid on;

% -----------------------------------------
% 7. Compression ratio
% -----------------------------------------
original_bits   = 14 * 8;
compressed_bits = length(bit_stream);
fprintf('Original bits:    %d\n', original_bits);
fprintf('Compressed bits:  %d\n', compressed_bits);
fprintf('Compression Ratio: %.2f\n', original_bits / compressed_bits);