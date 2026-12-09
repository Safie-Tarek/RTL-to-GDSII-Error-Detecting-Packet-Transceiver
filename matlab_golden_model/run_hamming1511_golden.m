%RUN_HAMMING1511_GOLDEN Run project-format Hamming (15,11) reference checks.
% Run this script from MATLAB. It first prints an explicit sanity/bit-order
% inspection, then checks valid, single-error, and double-error vectors.
% Results are printed and exported to hamming1511_test_results.csv.

clearvars;
clc;
fprintf('Hamming (15,11) Golden Reference - error detection only\n');
fprintf('Format: Codeword[14:0] = {DATA[10:0], P(3), P(2), P(1), P(0)}\n');
fprintf('Parity equations are implemented directly in hamming1511_encode.m.\n');

% Explicit inspection/sanity run before generating bulk vectors.
sanity_data = [0, hex2dec('7EB'), 2047, 1, 2, 4];
fprintf('\n=== Equations-based sanity run ===\n');
fprintf(' DATA    DATA bits [10..0]  PARITY [3..0]  CODEWORD [14..0]\n');
for k = 1:numel(sanity_data)
    data = uint16(sanity_data(k));
    [word, parity] = hamming1511_encode(data);
    [checked_data, syndrome, word_err] = hamming1511_check(word);
    assert(checked_data == data && syndrome == 0 && ~word_err, ...
        'Sanity vector failed for DATA=0x%03X.', double(data));
    fprintf(' 0x%03X   %s       %s          %s\n', double(data), ...
        dec2bin(double(data), 11), dec2bin(double(parity), 4), ...
        dec2bin(double(word), 15));
end
fprintf('PASS: all sanity words encode and check with zero syndrome.\n');

% Inspect the actual Communications Toolbox output before automated vectors.
hamming1511_inspect_encode(sanity_data);

% Valid data cases: required constants plus deterministic pseudo-random words.
rng(1511, 'twister');
random_data = randi([0, 2047], 1, 32);
valid_data = unique([0, 2047, hex2dec('7EB'), random_data], 'stable');

% Each row: ID, category, data, transmitted word, received word, error mask,
% syndrome, word_err, pass, description.
results = cell(0, 10);
case_id = 0;
for k = 1:numel(valid_data)
    data = uint16(valid_data(k));
    [tx, ~] = hamming1511_encode(data);
    case_id = case_id + 1;
    [~, syndrome, word_err] = hamming1511_check(tx);
    passed = syndrome == 0 && ~word_err;
    if data == hex2dec('7EB')
        description = 'Start-of-Frame header';
    elseif data == 0
        description = 'All-zero data';
    elseif data == 2047
        description = 'All-one data';
    else
        description = 'Deterministic pseudo-random data';
    end
    results(end + 1, :) = make_row(case_id, 'error_free', data, tx, tx, ...
        uint16(0), syndrome, word_err, passed, description); %#ok<SAGROW>
end

% Model a payload word that intentionally repeats the SOF header value.
payload_data = uint16(hex2dec('7EB'));
[payload_tx, ~] = hamming1511_encode(payload_data);
[~, payload_syndrome, payload_word_err] = hamming1511_check(payload_tx);
case_id = case_id + 1;
results(end + 1, :) = make_row(case_id, 'error_free', payload_data, ...
    payload_tx, payload_tx, uint16(0), payload_syndrome, payload_word_err, ...
    payload_syndrome == 0 && ~payload_word_err, ...
    'Payload equals SOF header 0x7EB'); %#ok<SAGROW>

% Exhaustive one-bit flips at every physical position for every valid word.
for k = 1:numel(valid_data)
    data = uint16(valid_data(k));
    [tx, ~] = hamming1511_encode(data);
    for pos = 0:14
        mask = bitshift(uint16(1), pos);
        rx = bitxor(tx, mask);
        [~, syndrome, word_err] = hamming1511_check(rx);
        passed = syndrome ~= 0 && word_err;
        case_id = case_id + 1;
        results(end + 1, :) = make_row(case_id, 'single_bit', data, tx, rx, ...
            mask, syndrome, word_err, passed, sprintf('Flip physical bit %d', pos)); %#ok<SAGROW>
    end
end

% Exhaustive two-bit combinations (data/data, parity/parity, and mixed).
for k = 1:numel(valid_data)
    data = uint16(valid_data(k));
    [tx, ~] = hamming1511_encode(data);
    for first_pos = 0:14
        for second_pos = first_pos + 1:14
            mask = bitor(bitshift(uint16(1), first_pos), ...
                bitshift(uint16(1), second_pos));
            rx = bitxor(tx, mask);
            [~, syndrome, word_err] = hamming1511_check(rx);
            passed = syndrome ~= 0 && word_err;
            case_id = case_id + 1;
            results(end + 1, :) = make_row(case_id, 'double_bit', data, tx, rx, ...
                mask, syndrome, word_err, passed, ...
                sprintf('Flip physical bits %d and %d', first_pos, second_pos)); %#ok<SAGROW>
        end
    end
end

% Summarize and fail loudly if any required detection property is violated.
categories = {'error_free', 'single_bit', 'double_bit'};
fprintf('\n=== Automated test summary ===\n');
fprintf('%-14s %10s %10s %10s\n', 'Category', 'Total', 'Passed', 'Failed');
all_pass = true;
for c = 1:numel(categories)
    category_rows = strcmp(results(:, 2), categories{c});
    pass_values = cell2mat(results(category_rows, 9));
    total = sum(category_rows);
    passed = sum(pass_values);
    failed = total - passed;
    fprintf('%-14s %10d %10d %10d\n', categories{c}, total, passed, failed);
    all_pass = all_pass && failed == 0;
end

% Show sample vectors so the same format can be copied into an RTL testbench.
fprintf('\n=== Sample vectors (hex) ===\n');
fprintf('%-8s %-12s %-8s %-8s %-8s %-8s %-8s\n', ...
    'ID', 'Category', 'DATA', 'TX', 'RX', 'MASK', 'SYND');
sample_count = min(12, size(results, 1));
sample_indices = [];
for c = 1:numel(categories)
    found = find(strcmp(results(:, 2), categories{c}));
    sample_indices = [sample_indices, found(1:min(4, numel(found)))]; %#ok<AGROW>
end
sample_indices = sample_indices(1:min(sample_count, numel(sample_indices)));
for k = sample_indices
    fprintf('%-8d %-12s %-8s %-8s %-8s %-8s %-8s\n', ...
        results{k, 1}, results{k, 2}, results{k, 3}, results{k, 4}, ...
        results{k, 5}, results{k, 6}, results{k, 7});
end

% Export every individual case, including pass/fail and hexadecimal vectors.
result_table = cell2table(results, 'VariableNames', ...
    {'TestID', 'Category', 'DataHex', 'TxHex', 'RxHex', 'ErrorMaskHex', ...
     'SyndromeHex', 'WordErr', 'Pass', 'Description'});
csv_path = fullfile(pwd, 'hamming1511_test_results.csv');
writetable(result_table, csv_path);
fprintf('\nWrote %d detailed vectors to %s\n', size(result_table, 1), csv_path);

if ~all_pass
    error('run_hamming1511_golden:VerificationFailed', ...
        'One or more Hamming (15,11) reference checks failed.');
end
fprintf('PASS: all error-free, single-bit, and double-bit checks passed.\n');

function row = make_row(id, category, data, tx, rx, mask, syndrome, word_err, passed, description)
row = {id, category, sprintf('%03X', double(data)), ...
    sprintf('%04X', double(tx)), sprintf('%04X', double(rx)), ...
    sprintf('%04X', double(mask)), sprintf('%X', double(syndrome)), ...
    double(word_err), double(passed), description};
end
