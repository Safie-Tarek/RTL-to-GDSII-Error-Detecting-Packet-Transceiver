function [codeword, parity] = hamming1511_encode(data)
%HAMMING1511_ENCODE Systematic encoder for the project Hamming (15,11) code.
%   DATA is an integer from 0 through 2047. DATA(10) is its MSB and DATA(0)
%   is its LSB. The returned word is
%       Codeword[14:0] = {DATA[10:0], P(3), P(2), P(1), P(0)}.
%   PARITY is a 4-bit integer with P(3) in bit 3 and P(0) in bit 0.

if ~isscalar(data) || ~isnumeric(data) || ~isreal(data) || ...
        ~isfinite(double(data)) || double(data) < 0 || ...
        double(data) > 2047 || double(data) ~= floor(double(data))
    error('hamming1511_encode:InvalidData', ...
        'DATA must be an integer scalar in the range 0..2047.');
end

data = uint16(data);
d = false(1, 11);
for k = 0:10
    d(k + 1) = bitget(data, k + 1) ~= 0; % d(1)=D(0), d(11)=D(10)
end

p3 = xor(xor(xor(xor(xor(xor(d(1), d(2)), d(3)), d(5)), d(7)), d(8)), d(11));
p2 = xor(xor(xor(xor(xor(xor(d(3), d(4)), d(5)), d(6)), d(8)), d(10)), d(11));
p1 = xor(xor(xor(xor(xor(xor(d(2), d(3)), d(4)), d(5)), d(7)), d(9)), d(10));
p0 = xor(xor(xor(xor(xor(xor(d(1), d(2)), d(3)), d(4)), d(6)), d(8)), d(9));

parity = uint8(8 * p3 + 4 * p2 + 2 * p1 + p0);
codeword = bitor(bitshift(data, 4), uint16(parity));
end
