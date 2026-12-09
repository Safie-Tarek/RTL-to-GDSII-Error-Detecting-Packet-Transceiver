function hamming1511_inspect_encode(data_words)
%HAMMING1511_INSPECT_ENCODE Compare MATLAB encode() with the project format.
%   Communications Toolbox is optional. The equations-based reference is
%   independent of this function and remains usable without the toolbox.

if nargin < 1
    data_words = [0, hex2dec('7EB'), 2047, 1];
end

fprintf('\n=== MATLAB encode() bit-order inspection ===\n');
if exist('encode', 'file') == 0 && exist('encode', 'builtin') == 0
    fprintf(['Communications Toolbox encode() is unavailable. Skipping this ', ...
        'comparison; the equations-based model is unaffected.\n']);
    return;
end

for n = 1:numel(data_words)
    data = uint16(data_words(n));
    [project_word, project_parity] = hamming1511_encode(data);
    msg_msb_first = zeros(1, 11);
    for bit = 10:-1:0
        msg_msb_first(11 - bit) = bitget(data, bit + 1);
    end

    fprintf('\nInput DATA = 0x%03X (%s; columns are D(10)..D(0))\n', ...
        double(data), sprintf('%d', msg_msb_first));
    fprintf('Equation parity [P3 P2 P1 P0] = %s (0x%X)\n', ...
        dec2bin(double(project_parity), 4), double(project_parity));
    fprintf('Project word [DATA(10:0) P3 P2 P1 P0] = %s (0x%04X)\n', ...
        dec2bin(double(project_word), 15), double(project_word));
    fprintf('Project physical bit positions [14..0]:\n');
    fprintf('  index: %s\n', sprintf('%2d ', 14:-1:0));
    fprintf('  value: %s\n', sprintf('%2d ', bitget(project_word, 15:-1:1)));

    try
        % A row is one 11-bit message, in DATA[10]..DATA[0] order.
        matlab_word = encode(msg_msb_first, 15, 11, 'hamming');
        matlab_word = double(matlab_word(:).');
        fprintf('MATLAB encode output positions [1..N]: %s\n', ...
            sprintf('%d ', matlab_word));
        fprintf('MATLAB encode output (displayed left-to-right): %s\n', ...
            sprintf('%d', matlab_word));
        if numel(matlab_word) == 15
            project_bits = double(bitget(project_word, 15:-1:1));
            fprintf('Raw output equals project [14..0] display: %s\n', ...
                yesno(isequal(matlab_word, project_bits)));
            fprintf('Reversed output equals project [14..0] display: %s\n', ...
                yesno(isequal(fliplr(matlab_word), project_bits)));
            fprintf(['MATLAB vector indices are 1-based; output above is printed ', ...
                'as returned so its parity placement is visible.\n']);
        else
            fprintf('Unexpected MATLAB output length %d (expected 15); inspect API/input shape.\n', ...
                numel(matlab_word));
        end
    catch ME
        fprintf('encode() call failed in this MATLAB environment: %s\n', ME.message);
        fprintf('Skipping only the built-in comparison; project checks can continue.\n');
    end
end
fprintf('\nMATLAB encode one-hot position map (input D bit -> returned 1-based positions):\n');
fprintf(' D bit   Equation parity [P3..P0]   MATLAB output positions containing 1\n');
for data_bit = 0:10
    one_hot_data = bitshift(uint16(1), data_bit);
    [~, one_hot_parity] = hamming1511_encode(one_hot_data);
    one_hot_msg = zeros(1, 11);
    one_hot_msg(11 - data_bit) = 1; % MATLAB input order D(10)..D(0)
    try
        one_hot_output = double(encode(one_hot_msg, 15, 11, 'hamming'));
        one_positions = find(one_hot_output(:).');
        fprintf(' D(%2d)   %s                 %s\n', data_bit, ...
            dec2bin(double(one_hot_parity), 4), sprintf('%d ', one_positions));
    catch ME
        fprintf(' D(%2d)   %s                 inspection failed: %s\n', ...
            data_bit, dec2bin(double(one_hot_parity), 4), ME.message);
        break;
    end
end
fprintf(['These returned positions use MATLAB encode()''s Hamming layout; the project ', ...
    'format instead places all 11 data bits at [14:4] and parity at [3:0].\n']);
fprintf('=== End encode() inspection ===\n\n');
end

function out = yesno(condition)
if condition
    out = 'YES';
else
    out = 'no';
end
end
