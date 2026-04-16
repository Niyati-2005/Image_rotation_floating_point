clc;
clear;

coords_file = "C:\Users\niyat\HDL_PROJECT\Pipelined_Project_multiplier\Pipelined_Project_multiplier.sim\sim_1\behav\xsim\output.csv";
gray_file   = "C:\Niyati\college\FPGA\Journal\Image_Extraction\gray.txt";

% --- Load data -----------------------------------------------------------
coords = readtable(coords_file, 'Format', '%s%s', 'ReadVariableNames', false);
x_hex  = coords{:, 1};
y_hex  = coords{:, 2};

gray = load(gray_file);
gray = gray(:);

N = length(gray);
if length(x_hex) ~= N || length(y_hex) ~= N
    error('Mismatch: coords=%d, gray=%d', length(x_hex), N);
end

% --- Convert FP16 hex to double ------------------------------------------
x = zeros(N, 1);
y = zeros(N, 1);
for i = 1:N
    hx = strtrim(char(x_hex{i}));
    hy = strtrim(char(y_hex{i}));
    hx = regexprep(hx, '^0[xX]', ''); hx = strrep(hx, ',', '');
    hy = regexprep(hy, '^0[xX]', ''); hy = strrep(hy, ',', '');
    x(i) = fp16_to_double(hx);
    y(i) = fp16_to_double(hy);
end

% --- Remove NaN/Inf ------------------------------------------------------
valid = isfinite(x) & isfinite(y);
x    = x(valid);
y    = y(valid);
gray = gray(valid);
N    = sum(valid);
fprintf('Valid points: %d / %d\n', N, length(valid));

% --- Diagnostics BEFORE any processing -----------------------------------
fprintf('X range: [%.4f, %.4f]\n', min(x), max(x));
fprintf('Y range: [%.4f, %.4f]\n', min(y), max(y));
fprintf('Gray range: [%.4f, %.4f]\n', min(gray), max(gray));

% --- Use coordinates DIRECTLY (no normalization) -------------------------
% Your FP16 coords should already be pixel indices after Verilog fix
out_size = 256;

xi = round(x);
yi = round(y);

% Check if coords are already in pixel range
fprintf('Xi range after round: [%d, %d]\n', min(xi), max(xi));
fprintf('Yi range after round: [%d, %d]\n', min(yi), max(yi));

% Only normalize if coords are NOT already in [1..256] range
x_range = max(xi) - min(xi);
y_range = max(yi) - min(yi);

if x_range > out_size * 2 || min(xi) < 0
    fprintf('Coords not in pixel range — normalizing\n');
    xi = round((x - min(x)) / (max(x) - min(x)) * (out_size - 1)) + 1;
    yi = round((y - min(y)) / (max(y) - min(y)) * (out_size - 1)) + 1;
end

% Clamp
xi = max(1, min(out_size, xi));
yi = max(1, min(out_size, yi));

% --- Grayscale to uint8 --------------------------------------------------
gray = double(gray);
gray = gray - min(gray);
if max(gray) ~= 0
    gray = gray / max(gray) * 255;
end
gray = uint8(gray);

% --- Build image ---------------------------------------------------------
Out = zeros(out_size, out_size, 'uint8');
for i = 1:N
    Out(xi(i), yi(i)) = max(Out(xi(i), yi(i)), gray(i));
end

% --- Display & save ------------------------------------------------------
figure;
imshow(Out, []);
title('FP16 Reconstruction');
imwrite(Out, 'reconstructed_final.png');
disp('Saved reconstructed_final.png');

% =========================================================================
function val = fp16_to_double(hex_str)
    bits     = uint16(hex2dec(hex_str));
    sign_bit = bitshift(bits, -15);
    exponent = bitand(bitshift(bits, -10), uint16(0x001F));
    mantissa = bitand(bits, uint16(0x03FF));
    e = double(exponent); m = double(mantissa); s = double(sign_bit);
    if e == 31
        val = NaN;  % treat both Inf and NaN as invalid
    elseif e == 0
        val = (-1)^s * 2^(-14) * (m / 1024);
    else
        val = (-1)^s * 2^(e - 15) * (1 + m / 1024);
    end
end
