%% Typical Timing Flow Simulation + Wi-Fi "typical" sweep
clear; clc; rng(7);


%% ---------- Typical ranges per stage (ms) ----------
names = { ...
    '1 Sensor reading', ...
    '2 Signal cleanup & conversion', ...
    '3 Data prep & packaging', ...
    '4 Task mgmt & queueing', ...
    '5 Wireless data transfer', ...      % ← Wi-Fi (typical)
    '6 Data forwarded to laptop', ...
    '7 Data decode & unpack', ...
    '8 Visualization refresh', ...
    '9 Display update cycle (60 FPS)' ...
};

lo = [0, 0.1, 0.5, 0.5, 3.0, 0.5, 0.5, 1.0, 16.7];
hi = [0, 0.5, 1.5, 1.5, 10.0, 1.5, 2.0, 3.0, 16.7];

% ✅ Convert to a proper struct array (each element has scalar lo/hi)
stages = struct('name', names, 'lo', num2cell(lo), 'hi', num2cell(hi));


include_display = true;
use_uniform = true;
N = 2e4;

%% ---------- Helper to run one Monte Carlo with current 'stages' ----------
simulate_once = @(stages) deal( ...
    sum( cell2mat( arrayfun(@(s) ...
        (s.lo==s.hi).*repmat(s.hi,N,1) + ...
        (s.lo~=s.hi).*( s.lo + (s.hi-s.lo).*rand(N,1) ), ...
        stages, 'uniformoutput', false) ), 2), [] );

%% ---------- Baseline (Wi-Fi typical = 3–10 ms) ----------
[tot_ms,~] = simulate_once(stages);
fprintf('\n--- Baseline (Wi-Fi typical 3–10 ms) ---\n');
fprintf('Mean %.2f ms | p95 %.2f ms | p99 %.2f ms | Max %.2f ms\n', ...
    mean(tot_ms), prctile(tot_ms,95), prctile(tot_ms,99), max(tot_ms));

%% ---------- Wi-Fi typical sweep (increase high end only) ----------
wifi_hi_list = [8 10 12 15 20];  % ms (typical high bound)
results = zeros(numel(wifi_hi_list), 4); % mean, p95, p99, max

for k = 1:numel(wifi_hi_list)
    stages(5).hi = wifi_hi_list(k);   % only widen Wi-Fi typical
    [tot_ms_k,~] = simulate_once(stages);
    results(k,:) = [mean(tot_ms_k), prctile(tot_ms_k,95), prctile(tot_ms_k,99), max(tot_ms_k)];
end

fprintf('\n--- Wi-Fi typical sweep (low=3 ms, high varies) ---\n');
for k = 1:numel(wifi_hi_list)
    fprintf('Wi-Fi 3–%-2d ms -> Mean %.2f | p95 %.2f | p99 %.2f | Max %.2f\n', ...
        wifi_hi_list(k), results(k,1), results(k,2), results(k,3), results(k,4));
end

%% ---------- Optional quick plots ----------
figure; histogram(tot_ms,60);
xlabel('End-to-end latency (ms)'); ylabel('Count');
title('Baseline total latency (Wi-Fi 3–10 ms)');

figure; plot(wifi_hi_list, results(:,2), '-o'); hold on;
plot(wifi_hi_list, results(:,3), '-s'); plot(wifi_hi_list, results(:,1), '-^');
xlabel('Wi-Fi typical high bound (ms)'); ylabel('Latency (ms)');
legend('p95','p99','Mean','Location','northwest');
title('Sensitivity to Wi-Fi "typical"');
grid on;

%% ---------- Stage contribution snapshot at baseline ----------
% Reset to baseline for a contribution readout:
stages(5).hi = 10;
S = numel(stages);
samples = zeros(N,S);
for s = 1:S
    lo = stages(s).lo;      % 1x1
    hi = stages(s).hi;      % 1x1
    if lo == hi
        samples(:,s) = hi;
    else
        samples(:,s) = lo + (hi - lo) .* rand(N,1);
    end
end

stage_means = mean(samples,1);
[sorted_means, idx] = sort(stage_means, 'descend');
sorted_names = {stages(idx).name}';
figure; bar(sorted_means); xticks(1:S); xticklabels(sorted_names); xtickangle(30);
ylabel('Mean contribution (ms)'); title('Stage mean contributions (baseline)'); grid on;
