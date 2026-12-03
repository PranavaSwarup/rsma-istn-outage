%% NOMA vs OMA Performance Comparison (Based on Sharma et al., IET Commun. 2020)
% Reproduces 2-user Downlink NOMA vs OMA (TDMA) over eta-mu fading (eta -> 1)
clear; clc; close all;

%% 1. System Parameters (From Section 5 of the paper)
M = 2;                      % Number of users (User 1: Near, User 2: Far)
N_sim = 1e5;                % Number of Monte Carlo realizations
SNR_dB = 10:2:30;           % Transmit SNR range in dB
SNR = 10.^(SNR_dB / 10);    % Linear SNR (rho)

% Power allocation coefficients (alpha_1^2 < alpha_2^2)
a1_sq = 0.25;               % Near user (User 1) power
a2_sq = 0.75;               % Far user (User 2) power

% Target data rates in bits per channel use (BPCU)
R1 = 3.0;                   % Target rate for User 1
R2 = 1.33;                  % Target rate for User 2

% Target SINRs for NOMA
eps1 = 2^R1 - 1;
eps2 = 2^R2 - 1;

% Fading channel parameter (eta -> 1, mu = 0.5 => Rayleigh; mu = 1 => Nakagami-2)
mu = 0.5;                   
x_bar = 1;                  % Average channel power E[|h|^2]

%% 2. Generate Ordered Channel Power Gains (|h1|^2 >= |h2|^2)
% For eta -> 1, |h|^2 follows a Gamma distribution with shape = 2*mu, scale = x_bar/(2*mu)
h_sq_unordered = gamrnd(2*mu, x_bar/(2*mu), M, N_sim);
h_sq_ordered = sort(h_sq_unordered, 1, 'descend');

x1 = h_sq_ordered(1, :);    % Near user (strongest channel)
x2 = h_sq_ordered(2, :);    % Far user (weakest channel)

%% 3. Initialize Arrays
Pout_NOMA_u1_sim = zeros(size(SNR)); Pout_NOMA_u2_sim = zeros(size(SNR));
Pout_OMA_u1_sim  = zeros(size(SNR)); Pout_OMA_u2_sim  = zeros(size(SNR));

Pout_NOMA_u1_ana = zeros(size(SNR)); Pout_NOMA_u2_ana = zeros(size(SNR));
Pout_OMA_u1_ana  = zeros(size(SNR)); Pout_OMA_u2_ana  = zeros(size(SNR));

SumRate_NOMA = zeros(size(SNR));
SumRate_OMA  = zeros(size(SNR));

%% 4. Simulation & Analytical Loop
for k = 1:length(SNR)
    rho = SNR(k);
    
    % --- NOMA SINRs (Eq. 5 & 6) ---
    % User 2 decodes its own signal treating User 1 as interference
    SINR_2 = (rho * a2_sq * x2) ./ (rho * a1_sq * x2 + 1);
    
    % User 1 first decodes User 2 (SIC), then decodes its own signal
    SINR_1_to_2 = (rho * a2_sq * x1) ./ (rho * a1_sq * x1 + 1);
    SINR_1      = rho * a1_sq * x1;
    
    % NOMA Outage Probability (Simulation)
    Pout_NOMA_u2_sim(k) = mean(SINR_2 < eps2);
    Pout_NOMA_u1_sim(k) = mean((SINR_1_to_2 < eps2) | (SINR_1 < eps1));
    
    % --- OMA (TDMA) Rates & Outage (Simulation, Eq. 25) ---
    % Each user gets 1/M = 1/2 of the time slot
    Rate_OMA_u1 = (1/M) * log2(1 + rho * x1);
    Rate_OMA_u2 = (1/M) * log2(1 + rho * x2);
    
    Pout_OMA_u1_sim(k) = mean(Rate_OMA_u1 < R1);
    Pout_OMA_u2_sim(k) = mean(Rate_OMA_u2 < R2);
    
    % --- Average Sum Rate (Simulation, Eq. 32) ---
    SumRate_NOMA(k) = mean(log2(1 + SINR_1) + log2(1 + SINR_2));
    SumRate_OMA(k)  = mean(Rate_OMA_u1 + Rate_OMA_u2);
    
    % --- Analytical Outage Expressions (Eq. 20 & Eq. 36 for eta -> 1) ---
    % Thresholds
    eps2_star = eps2 / (rho * (a2_sq - eps2 * a1_sq));
    eps1_star = max(eps1 / (rho * a1_sq), eps2_star);
    phi1 = (2^(M*R1) - 1) / rho;
    phi2 = (2^(M*R2) - 1) / rho;
    
    % CDF of unordered channel F_x(t) = 1 - Gamma(2*mu, 2*mu*t/x_bar)/Gamma(2*mu)
    F = @(t) 1 - gammainc(2*mu*t/x_bar, 2*mu, 'upper');
    
    % Order statistics CDF for M=2:
    % Near user (m=1): P(x1 < t) = [F(t)]^2
    % Far user  (m=2): P(x2 < t) = 1 - [1 - F(t)]^2 = 2*F(t) - [F(t)]^2
    Pout_NOMA_u1_ana(k) = F(eps1_star)^2;
    Pout_NOMA_u2_ana(k) = 2*F(eps2_star) - F(eps2_star)^2;
    
    Pout_OMA_u1_ana(k)  = F(phi1)^2;
    Pout_OMA_u2_ana(k)  = 2*F(phi2) - F(phi2)^2;
end

%% 5. Plot Results
% Figure 1: Outage Probability (User 1 & User 2)
figure('Name', 'Outage Probability: NOMA vs OMA');
semilogy(SNR_dB, Pout_NOMA_u1_sim, 'bs', 'LineWidth', 1.2); hold on;
semilogy(SNR_dB, Pout_NOMA_u1_ana, 'b-', 'LineWidth', 1.5);
semilogy(SNR_dB, Pout_OMA_u1_sim,  'ro', 'LineWidth', 1.2);
semilogy(SNR_dB, Pout_OMA_u1_ana,  'r-', 'LineWidth', 1.5);

semilogy(SNR_dB, Pout_NOMA_u2_sim, 'g^', 'LineWidth', 1.2);
semilogy(SNR_dB, Pout_NOMA_u2_ana, 'g--', 'LineWidth', 1.5);
semilogy(SNR_dB, Pout_OMA_u2_sim,  'md', 'LineWidth', 1.2);
semilogy(SNR_dB, Pout_OMA_u2_ana,  'm--', 'LineWidth', 1.5);

grid on;
xlabel('Transmit SNR (dB)');
ylabel('Outage Probability');
title(['Outage Probability: NOMA vs OMA (\eta \rightarrow 1, \mu = ', num2str(mu), ')']);
legend('NOMA User 1 (Sim)', 'NOMA User 1 (Ana)', ...
       'OMA User 1 (Sim)',  'OMA User 1 (Ana)', ...
       'NOMA User 2 (Sim)', 'NOMA User 2 (Ana)', ...
       'OMA User 2 (Sim)',  'OMA User 2 (Ana)', 'Location', 'southwest');

% Figure 2: Average Sum Rate
figure('Name', 'Sum Rate: NOMA vs OMA');
plot(SNR_dB, SumRate_NOMA, 'b-o', 'LineWidth', 1.5); hold on;
plot(SNR_dB, SumRate_OMA,  'r--s', 'LineWidth', 1.5);
grid on;
xlabel('Transmit SNR (dB)');
ylabel('Average Sum Rate (BPCU)');
title(['Average Sum Rate: NOMA vs OMA (\eta \rightarrow 1, \mu = ', num2str(mu), ')']);
legend('NOMA Sum Rate', 'OMA Sum Rate', 'Location', 'northwest');