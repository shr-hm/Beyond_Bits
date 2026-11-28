% =========================================
% Compression Method Comparison
% Enhancement 2 - Beyond Bits SOI 2026
% =========================================
clc; clear; close all;

text = 'AAABBBCCDDDDEE';
fprintf('Input text: %s\n', text);
fprintf('Length: %d characters\n\n', length(text));

original_bits = length(text) * 8;

% =========================================
% METHOD 1 — RLE
% =========================================
fprintf('METHOD 1: Run Length Encoding (RLE)\n');
fprintf('------------------------------------\n');

rle_pairs = {};
i = 1;
while i <= length(text)
    count = 1;
    while i + count <= length(text) && text(i+count) == text(i)
        count = count + 1;
    end
    rle_pairs{end+1} = [count, double(text(i))];
    i = i + count;
end

rle_bits = length(rle_pairs) * 16;
rle_cr   = original_bits / rle_bits;

fprintf('Encoded pairs:\n');
for i = 1:length(rle_pairs)
    fprintf('  count=%d  char=%s\n', rle_pairs{i}(1), char(rle_pairs{i}(2)));
end
fprintf('Original bits:    %d\n', original_bits);
fprintf('Compressed bits:  %d\n', rle_bits);
fprintf('Compression Ratio: %.2f\n', rle_cr);
fprintf('RTL Complexity: LOW\n\n');

% =========================================
% METHOD 2 — Huffman Encoding
% =========================================
fprintf('METHOD 2: Huffman Encoding\n');
fprintf('--------------------------\n');

% Count frequencies
chars_unique = unique(text);
n = length(chars_unique);
freq = zeros(1, n);
for i = 1:n
    freq(i) = sum(text == chars_unique(i));
end

fprintf('Character frequencies:\n');
for i = 1:n
    fprintf('  %s: %d\n', chars_unique(i), freq(i));
end

% Build Huffman tree
% Represent each node as {freq, symbol, left_child, right_child}
% Leaf nodes: {freq, symbol, [], []}
% Internal nodes: {freq, '', left, right}

% Initialize leaves
heap = {};
for i = 1:n
    heap{end+1} = {freq(i), chars_unique(i), [], []};
end

% Build tree by merging two smallest nodes
while length(heap) > 1
    % Sort by frequency
    freqs = cellfun(@(x) x{1}, heap);
    [~, idx] = sort(freqs);
    heap = heap(idx);

    % Take two smallest
    left  = heap{1};
    right = heap{2};
    heap  = heap(3:end);

    % Merge into new node
    new_node = {left{1} + right{1}, '', left, right};
    heap{end+1} = new_node;
end

root = heap{1};

% Traverse tree to get codes
code_map = containers.Map();

function traverse(node, code, map)
if isempty(node{3}) && isempty(node{4})
    % Leaf node
    if isempty(code)
        code = '0';
    end
    map(node{2}) = code;
else
    traverse(node{3}, [code '0'], map);
    traverse(node{4}, [code '1'], map);
end
end

traverse(root, '', code_map);

% Calculate bits
fprintf('\nHuffman codes:\n');
huff_bits = 0;
keys_list = keys(code_map);
for i = 1:length(keys_list)
    ch       = keys_list{i};
    code     = code_map(ch);
    count_i  = sum(text == ch);
    bits_used = length(code) * count_i;
    huff_bits = huff_bits + bits_used;
    fprintf('  %s (freq=%d): code=%s (%d bits) × %d = %d bits\n', ...
        ch, count_i, code, length(code), count_i, bits_used);
end

huff_cr = original_bits / huff_bits;
fprintf('\nOriginal bits:    %d\n', original_bits);
fprintf('Compressed bits:  %d\n', huff_bits);
fprintf('Compression Ratio: %.2f\n', huff_cr);
fprintf('RTL Complexity: HIGH\n\n');

% =========================================
% METHOD 3 — LZW
% =========================================
fprintf('METHOD 3: LZW Encoding\n');
fprintf('----------------------\n');

dict_lzw = containers.Map();
for i = 0:255
    dict_lzw(char(i)) = i;
end
next_code = 256;

result = [];
w = '';
for i = 1:length(text)
    c  = text(i);
    wc = [w c];
    if isKey(dict_lzw, wc)
        w = wc;
    else
        result(end+1) = dict_lzw(w);
        dict_lzw(wc)  = next_code;
        next_code     = next_code + 1;
        w = c;
    end
end
if ~isempty(w)
    result(end+1) = dict_lzw(w);
end

bits_per_code = ceil(log2(next_code));
lzw_bits      = length(result) * bits_per_code;
lzw_cr        = original_bits / lzw_bits;

fprintf('LZW codes generated: %d\n', length(result));
fprintf('Bits per code:       %d\n', bits_per_code);
fprintf('Original bits:    %d\n', original_bits);
fprintf('Compressed bits:  %d\n', lzw_bits);
fprintf('Compression Ratio: %.2f\n', lzw_cr);
fprintf('RTL Complexity: VERY HIGH\n\n');

% =========================================
% COMPARISON TABLE
% =========================================
fprintf('==========================================\n');
fprintf('COMPRESSION METHOD COMPARISON\n');
fprintf('==========================================\n');
fprintf('%-12s %-12s %-12s %-10s\n', ...
    'Method', 'Comp bits', 'Ratio', 'RTL Complexity');
fprintf('%-12s %-12d %-12.2f %-10s\n', 'RLE',     rle_bits,  rle_cr,  'Low');
fprintf('%-12s %-12d %-12.2f %-10s\n', 'Huffman', huff_bits, huff_cr, 'High');
fprintf('%-12s %-12d %-12.2f %-10s\n', 'LZW',     lzw_bits,  lzw_cr,  'Very High');
fprintf('==========================================\n\n');
fprintf('JUSTIFICATION FOR SELECTING RLE:\n');
fprintf('---------------------------------\n');
fprintf('Although Huffman achieves better compression (CR=3.50)\n');
fprintf('RLE was selected for RTL implementation because:\n\n');
fprintf('1. SIMPLICITY: RLE requires no lookup tables or trees\n');
fprintf('2. HARDWARE: Fixed 16-bit output (8 count + 8 char)\n');
fprintf('3. SPEED: Single pass through data, O(n) complexity\n');
fprintf('4. RESOURCES: Minimal flip-flops and logic gates\n');
fprintf('5. DETERMINISTIC: Fixed latency, predictable timing\n');
fprintf('6. VERIFICATION: Easy to verify in simulation\n\n');
fprintf('Huffman requires:\n');
fprintf('  - Frequency counting pass\n');
fprintf('  - Tree building logic\n');
fprintf('  - Variable length output buffer\n');
fprintf('  - Complex decoder with tree traversal\n');
fprintf('All of which significantly increase RTL complexity.\n\n');
fprintf('LZW requires dictionary management in hardware\n');
fprintf('which is impractical for simple RTL implementation.\n');

% =========================================
% PLOTS
% =========================================
figure(1);
ratios = [rle_cr, huff_cr, lzw_cr];
b = bar(ratios, 'FaceColor', [0.2 0.6 0.8]);
set(gca, 'XTickLabel', {'RLE', 'Huffman', 'LZW'});
title('Compression Ratio Comparison');
ylabel('Compression Ratio');
ylim([0, max(ratios) * 1.3]);
for i = 1:3
    annotation('textbox', [0.15 + (i-1)*0.25 0.75 0.1 0.1], ...
        'String', sprintf('%.2f', ratios(i)), ...
        'EdgeColor', 'none', 'FontSize', 12, ...
        'HorizontalAlignment', 'center');
end
grid on;

figure(2);
bits_all = [original_bits, rle_bits, huff_bits, lzw_bits];
bar(bits_all, 'FaceColor', [0.8 0.2 0.2]);
set(gca, 'XTickLabel', {'Original', 'RLE', 'Huffman', 'LZW'});
title('Bits Required by Each Method');
ylabel('Number of Bits');
grid on;

figure(3);
complexity = [1, 3, 5];
bar(complexity, 'FaceColor', [0.2 0.8 0.2]);
set(gca, 'XTickLabel', {'RLE', 'Huffman', 'LZW'});
title('RTL Implementation Complexity');
ylabel('Complexity Score');
ylim([0 6]);
grid on;