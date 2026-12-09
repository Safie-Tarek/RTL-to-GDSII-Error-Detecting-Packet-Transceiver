function [data, syndrome, word_err, expected_parity] = hamming1511_check(received_word)
%HAMMING1511_CHECK Check a received project-format Hamming (15,11) word.
%   Recomputes parity from received DATA, then computes
%       syndrome = received_parity XOR recomputed_parity.
%   This detects errors only; it does not correct the received word.

if ~isscalar(received_word) || ~isnumeric(received_word) || ...
        ~isreal(received_word) || ~isfinite(double(received_word)) || ...
        double(received_word) < 0 || double(received_word) > 32767 || ...
        double(received_word) ~= floor(double(received_word))
    error('hamming1511_check:InvalidWord', ...
        'RECEIVED_WORD must be an integer scalar in the range 0..32767.');
end

received_word = uint16(received_word);
data = bitand(bitshift(received_word, -4), uint16(2047));
[~, expected_parity] = hamming1511_encode(data);
received_parity = bitand(received_word, uint16(15));
syndrome = uint8(bitxor(received_parity, uint16(expected_parity)));
word_err = syndrome ~= 0;
end
