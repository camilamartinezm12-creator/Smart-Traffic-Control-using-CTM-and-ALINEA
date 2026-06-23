function results = run_ctm_alinea_project(params)

%% ============================================================
%  RUN_CTM_ALINEA_PROJECT
%  ------------------------------------------------------------
%  This function runs the macroscopic Cell Transmission Model (CTM)
%  in two scenarios:
%    1) No control
%    2) ALINEA ramp metering control

%% ============================================================

%% ------------------------ USER INPUTS ------------------------
% Read editable parameters coming from main_ctm_popup.
N = params.N;           % Number of cells
K = 360;                % Time horizon (1 hour with 10 s steps)
T = 10/3600;            % Sampling time [h]

% ---------- VALIDATIONS ----------
if N < 1 || N > 20 || mod(N,1) ~= 0
    error('N must be an integer between 1 and 20.');
end

if params.cellLength <= 0
    error('Cell length must be positive.');
end

% ---------- ON-RAMPS ----------
Ir = zeros(N,1);
onramps = unique(params.onramps);

if length(onramps) > 3
    error('Maximum number of ON-ramps is 3.');
end

if any(onramps < 1) || any(onramps > N)
    error('ON-ramp cells must be between 1 and N.');
end

Ir(onramps) = 1;

% ---------- OFF-RAMP ----------
Or = zeros(N,1);
offramps = unique(params.offramps);

if length(offramps) > 1
    error('Only one OFF-ramp is allowed.');
end

if ~isempty(offramps)
    if any(offramps < 1) || any(offramps > N)
        error('OFF-ramp cell must be between 1 and N.');
    end

    Or(offramps) = 1;
end


%% ---------------------- MODEL PARAMETERS ---------------------
% Cell lengths.
L = zeros(N,1);
for i = 1:N
    L(i,1) = params.cellLength; % Section length [km]
end

% Maximum density in each cell.
rho_max = zeros(N,1);
for i = 1:N
    rho_max(i,1) = 300;         % [veh/km]
end

% Free-flow speed in each cell.
vf = zeros(N,1);
for i = 1:N
    vf(i,1) = 100;              % [km/h]
end

% Congestion wave speed in each cell.
w = zeros(N,1);
for i = 1:N
    w(i,1) = 27;                % [km/h]
end

%% --------------------- INITIAL CONDITIONS --------------------
% Initial density and flow for the mainline.
rho_iniz = zeros(N,1);
fi_iniz = zeros(N,1);

for i = 1:N
    rho_iniz(i,1) = 40;                 % Initial density [veh/km] 60
    fi_iniz(i,1) = rho_iniz(i,1)*100;   % Initial flow [veh/h]  times 100
end

%% -------------------- BOUNDARY CONDITIONS --------------------
% Upstream boundary conditions.
rho_sez0 = zeros(K,1);
fi_sez0  = zeros(K,1);

for k = 1:K
    rho_sez0(k,1) = 60;
    fi_sez0(k,1)  = rho_sez0(k,1)*100;
end

% Downstream boundary conditions.
rho_sezfin = zeros(K,1);
fi_sezfin  = zeros(K,1);

for k = 1:K
    rho_sezfin(k,1) = 60;
    fi_sezfin(k,1)  = rho_sezfin(k,1)*100;
end

%% -------------------------- DEMAND ---------------------------
% Ramp demands follow the same logic as the reference code.
% Values are applied only when those cells exist in the user-defined N.
dem = zeros(N,K);

highDemand = [800 800 900];
lowDemand  = [300 300 150];

for j = 1:length(onramps)
    cellID = onramps(j);

    for k = 1:K/2  %100  
        dem(cellID,k) = highDemand(j);
    end

    for k = K/2+1:K   %  101
        dem(cellID,k) = lowDemand(j);
    end
end


%% TRAFFIC AFFECTATION
alpha_aff = ones(N,K);

if isfield(params,'affCell') && params.affCell >= 1 && params.affCell <= N
    kStart = max(1, round(params.affStart));
    kEnd   = min(K, round(params.affEnd));
    sev    = max(0, min(1, params.affSeverity));
    
    if kStart <= kEnd
        alpha_aff(params.affCell, kStart:kEnd) = sev;
    end
end

%% ===================== NO CONTROL (CTM) ======================
rho = zeros(N,K+1);
ql  = zeros(N,K+1);
r   = zeros(N,K);
fi  = zeros(N,K+1);

offRatio = 0.20;
s = zeros(N,K);

% Initial density state
for i = 1:N-1
    rho(i,1) = rho_iniz(i) + T/L(i) * (fi_iniz(i) - fi_iniz(i+1));
end
rho(N,1) = rho_iniz(N) + T/L(N) * (fi_iniz(N) - vf(N)*rho_iniz(N));

% CTM time evolution without control
for k = 1:K

    % Realistic no-control ramp inflow:
    % the ramp tries to send all demand, but can only enter if there is space
    for i = 1:N
        if Ir(i) == 1
            queue_release = ql(i,k)/T;

            total_demand = dem(i,k) + queue_release;

            receiving_capacity = max(0, ...
            alpha_aff(i,k)*w(i)*(rho_max(i)-rho(i,k)));

            % No-control case:
            % Ramp is not actively metered. It is only limited by local receiving capacity.
            mergeShare = 0.4;

            available_for_ramp = mergeShare * receiving_capacity;

             r(i,k) = min(total_demand, available_for_ramp);

            ql(i,k+1) = max(0, T*(total_demand - r(i,k)));
        else
            r(i,k) = 0;
            ql(i,k+1) = 0;
        end
    end

    % Flow leaving first cell
    fi(1,k) = min(fi_sez0(k), ...
        alpha_aff(1,k)*w(1)*(rho_max(1)-rho(1,k)) - r(1,k));

    fi(1,k) = max(0, fi(1,k));

    % Flow leaving remaining cells
    for i = 2:N
        fi(i,k) = min(vf(i-1)*rho(i-1,k), ...
            alpha_aff(i,k)*w(i)*(rho_max(i)-rho(i,k)) - r(i,k));

        fi(i,k) = max(0, fi(i,k));
    end

    % OFF-ramp outflow
    for i = 1:N
        if Or(i) == 1
            s(i,k) = offRatio * fi(i,k);
        end
    end

    % Density update except last cell
    for i = 1:N-1
        rho(i,k+1) = rho(i,k) + T/L(i) * ...
            (fi(i,k) + r(i,k) - s(i,k) - fi(i+1,k));

        rho(i,k+1) = max(0, min(rho_max(i), rho(i,k+1)));
    end

    % Last cell update
    fi_sezfin(k) = min(vf(N)*rho(N,k), fi_sezfin(k));

    rho(N,k+1) = rho(N,k) + T/L(N) * ...
        (fi(N,k) + r(N,k) - s(N,k) - fi_sezfin(k));

    rho(N,k+1) = max(0, min(rho_max(N), rho(N,k+1)));
end

%% ----------------------- NO-CONTROL PLOTS --------------------
figure;
mesh(rho);
xlabel('Time step');
ylabel('Cell');
zlabel('Density [veh/km]');
title('Density - No Control');

figure;
mesh(fi);
xlabel('Time step');
ylabel('Cell');
zlabel('Flow [veh/h]');
title('Flow - No Control');

%% ---------------------- TTS PERFORMANCE ----------------------
% Total Time Spent on the mainline.
% TTS definitions:
%   - Mainline TTS: vehicles inside freeway cells
%   - Queue TTS   : vehicles waiting at on-ramps
%   - Total TTS   : complete system cost

TTS_main_nc  = 0;
TTS_queue_nc = 0;   % Queue TTS in the no-control case

for k = 1:K
    for i = 1:N
        
        % Mainline contribution
        TTS_main_nc = TTS_main_nc + T*L(i)*rho(i,k);
        
        % Queue contribution
        TTS_queue_nc = TTS_queue_nc + T*ql(i,k);
        
    end
end

TTS_total_nc = TTS_main_nc + TTS_queue_nc;

%% ==================== WITH ALINEA CONTROL ====================
Kr       = 0.4;       % ALINEA  tunes gain: before 1
rho_star = 65;      % Desired density [veh/km] on mainramp
rmax     = 10000;   % Maximum admissible ramp metering rate
r_min = 100;        %Min ramp inflow [veh/h]

rho_contr = zeros(N,K+1);   % Controlled densities
fi_contr  = zeros(N,K+1);   % Controlled mainline flows
r_contr   = zeros(N,K);     % Metered ramp inflows
ql_contr  = zeros(N,K+1);   % On-ramp queue lengths
r_c       = zeros(N,K);     % ALINEA internal command
s_contr   = zeros(N,K);     % OFF-ramp outflow in controlled case

% Start the controlled simulation from the same initial state used in CTM.
for i = 1:N
    rho_contr(i,1) = rho(i,1);
end

% CTM time evolution with ALINEA ramp metering.
for k = 1:K

    for i = 1:N

        % Apply ALINEA only in cells that have an on-ramp.
        if Ir(i) == 1

            % ALINEA feedback law.
            if k == 1
                r_c(i,k) = Kr*(rho_star - rho_contr(i,k));
            else
    
                % Normal ALINEA update
                r_c(i,k) = r_c(i,k-1) + Kr*(rho_star - rho_contr(i,k));
    
                % Adaptive anti-windup / smooth recovery
                rho_low = 0.88*rho_star;
                rho_high = 0.92*rho_star;

                if rho_contr(i,k) < rho_low
                    recovery_gain = (rho_low - rho_contr(i,k))/rho_low;
                    recovery_gain = max(0,min(1,recovery_gain));

                    % Local downstream available space
                    if i < N
                        downstream_space = max(0, w(i+1)*(rho_max(i+1)-rho_contr(i+1,k)));
                    else
                        downstream_space = fi_sezfin(k);
                    end

                    % Safe recovery command
                    r_recovery = 0.55*downstream_space*recovery_gain;

                    r_c(i,k) = max(r_c(i,k), r_recovery);
                end
            end

% Saturation
r_c(i,k) = max(0, r_c(i,k));

            % Actual admitted ramp flow cannot exceed:
            %   - rmax,
            %   - the ALINEA command,
            %   - available demand plus queued vehicles.
            available_demand = dem(i,k) + ql_contr(i,k)/T;

            if ql_contr(i,k) > 1
                r_lower = r_min;
            else
                r_lower = 50;
            end

% Do not force more vehicles than available
r_lower = min(r_lower, available_demand);

% Saturated ramp flow
r_contr(i,k) = min([rmax, available_demand, max(r_c(i,k), r_lower)]);
            % Queue update at the ramp.
            ql_contr(i,k+1) = ql_contr(i,k) + T*(dem(i,k) - r_contr(i,k));
            ql_contr(i,k+1) = max(0, ql_contr(i,k+1)); %For no negative queues (physically impossible)
        else
            % No on-ramp -> no metering and no queue.
            r_contr(i,k)    = 0;
            ql_contr(i,k+1) = 0;
        end

    end

    % Flow leaving the first cell in the controlled case
    fi_contr(1,k) = min(fi_sez0(k), ...
    alpha_aff(1,k)*w(1)*(rho_max(1)-rho_contr(1,k)) - r_contr(1,k));

    % Physical clipping: no negative flow
    fi_contr(1,k) = max(0, fi_contr(1,k));

    % Flow leaving the remaining cells
    for i = 2:N

        fi_contr(i,k) = min(vf(i-1)*rho_contr(i-1,k), ...
        alpha_aff(i,k)*w(i)*(rho_max(i)-rho_contr(i,k)) - r_contr(i,k));

        % Physical clipping: no negative flow
        fi_contr(i,k) = max(0, fi_contr(i,k));

    end

    % OFF-ramp outflow in controlled case
    for i = 1:N
        if Or(i) == 1
            s_contr(i,k) = offRatio * fi_contr(i,k);
        end
    end

    % Density update for all cells except the last one
    for i = 1:N-1
        rho_contr(i,k+1) = rho_contr(i,k) + T/L(i) * ...
        (fi_contr(i,k) + r_contr(i,k) - s_contr(i,k) - fi_contr(i+1,k));

    % Physical clipping: density must remain within [0, rho_max]
        rho_contr(i,k+1) = max(0, min(rho_max(i), rho_contr(i,k+1)));
    end

    % Downstream outflow and last-cell density update
    fi_sezfin(k) = min(vf(N)*rho_contr(N,k), fi_sezfin(k));
    fi_sezfin(k) = max(0, fi_sezfin(k));

    rho_contr(N,k+1) = rho_contr(N,k) + T/L(N) * ...
    (fi_contr(N,k) + r_contr(N,k) - s_contr(N,k) - fi_sezfin(k));

    % Physical clipping for last cell
    rho_contr(N,k+1) = max(0, min(rho_max(N), rho_contr(N,k+1)));
end

TTS_main_ctrl  = 0;
TTS_queue_ctrl = 0;

for k = 1:K
    for i = 1:N
        
        % Mainline contribution
        TTS_main_ctrl = TTS_main_ctrl + T*L(i)*rho_contr(i,k);
        
        % Queue contribution
        TTS_queue_ctrl = TTS_queue_ctrl + T*ql_contr(i,k);
        
    end
end

TTS_total_ctrl = TTS_main_ctrl + TTS_queue_ctrl;

fprintf('\n========= TTS RESULTS =========\n');

fprintf('NO CONTROL:\n');
fprintf('Mainline TTS = %.2f\n', TTS_main_nc);
fprintf('Queue TTS    = %.2f\n', TTS_queue_nc);
fprintf('Total TTS    = %.2f\n\n', TTS_total_nc);

fprintf('ALINEA CONTROL:\n');
fprintf('Mainline TTS = %.2f\n', TTS_main_ctrl);
fprintf('Queue TTS    = %.2f\n', TTS_queue_ctrl);
fprintf('Total TTS    = %.2f\n', TTS_total_ctrl);
%% ---------------------- CONTROLLED PLOTS ---------------------
figure;
mesh(rho_contr);
xlabel('Time step');
ylabel('Cell');
zlabel('Density [veh/km]');
title('Density - With ALINEA');

figure;
subplot(1,2,1);
mesh(rho);
xlabel('Time step');
ylabel('Cell');
zlabel('Density');
title('No Control');

subplot(1,2,2);
mesh(rho_contr);
xlabel('Time step');
ylabel('Cell');
zlabel('Density');
title('With ALINEA');

figure;
subplot(1,2,1);
mesh(fi);
xlabel('Time step');
ylabel('Cell');
zlabel('Flow');
title('Flow - No Control');

subplot(1,2,2);
mesh(fi_contr);
xlabel('Time step');
ylabel('Cell');
zlabel('Flow');
title('Flow - With Control');

figure;
plot(sum(ql,1), 'LineWidth',1.5); hold on;
plot(sum(ql_contr,1), 'LineWidth',1.5);
legend('No Control','ALINEA');
title('Total Queue Length Over Time');
xlabel('Time step');
ylabel('Vehicles');
grid on;

%% ================= ENVIRONMENTAL METRICS =====================
% Simple fuel / CO2 / congestion indicators preserved from the
% reference code.
a = 0.2;
b = 0.01;
c = 0.0002;
gamma   = 2.31;
rho_crit = 80;

Fuel_time_nc   = zeros(1,K);
Fuel_time_ctrl = zeros(1,K);
CO2_time_nc    = zeros(1,K);
CO2_time_ctrl  = zeros(1,K);
Cong_time_nc   = zeros(1,K);
Cong_time_ctrl = zeros(1,K);

for k = 1:K
    for i = 1:N

        % -------------------- NO CONTROL --------------------
        if rho(i,k) > 1e-3
            v = fi(i,k)/rho(i,k);
        else
            v = vf(i);
        end

        FC = a + b*v + c*v^2;
        veh_main = rho(i,k)*L(i);

        veh_queue = ql(i,k);
        queue_factor = 0.4;

        Fuel_time_nc(k) = Fuel_time_nc(k) + ...
        T*(veh_main*FC + queue_factor*veh_queue*FC);

        CO2_time_nc(k) = CO2_time_nc(k) + ...
        gamma*T*(veh_main*FC + queue_factor*veh_queue*FC);

        if rho(i,k) > rho_crit
            Cong_time_nc(k) = Cong_time_nc(k) + T*veh_main;
        end

        % ---------------------- ALINEA ----------------------
        if rho_contr(i,k) > 1e-3
            v = fi_contr(i,k)/rho_contr(i,k);
        else
            v = vf(i);
        end

        FC = a + b*v + c*v^2;
        veh_main  = rho_contr(i,k)*L(i);
        veh_queue = ql_contr(i,k);
        queue_factor = 0.4;

        Fuel_time_ctrl(k) = Fuel_time_ctrl(k) + T*(veh_main*FC + queue_factor*veh_queue*FC);
        CO2_time_ctrl(k)  = CO2_time_ctrl(k)  + gamma*T*(veh_main*FC + queue_factor*veh_queue*FC);

        if rho_contr(i,k) > rho_crit
            Cong_time_ctrl(k) = Cong_time_ctrl(k) + T*veh_main;
        end
    end
end

figure;
plot(CO2_time_nc,'LineWidth',1.5); hold on;
plot(CO2_time_ctrl,'LineWidth',1.5);
legend('No Control','ALINEA');
xlabel('Time step');
ylabel('CO2 Emissions');
title('CO2 Emissions Over Time');
grid on;

figure;
plot(Fuel_time_nc,'LineWidth',1.5); hold on;
plot(Fuel_time_ctrl,'LineWidth',1.5);
legend('No Control','ALINEA');
xlabel('Time step');
ylabel('Fuel Consumption');
title('Fuel Consumption Over Time');
grid on;

figure;
plot(Cong_time_nc,'LineWidth',1.5); hold on;
plot(Cong_time_ctrl,'LineWidth',1.5);
legend('No Control','ALINEA');
xlabel('Time step');
ylabel('Vehicle-hours');
title('Congestion Exposure');
grid on;

%% ----------------------- SPEED MAPS --------------------------
speed_nc   = zeros(N,K);
speed_ctrl = zeros(N,K);

for k = 1:K
    for i = 1:N
        if rho(i,k) > 1e-3
            speed_nc(i,k) = fi(i,k)/rho(i,k);
        else
            speed_nc(i,k) = vf(i);
        end

        if rho_contr(i,k) > 1e-3
            speed_ctrl(i,k) = fi_contr(i,k)/rho_contr(i,k);
        else
            speed_ctrl(i,k) = vf(i);
        end
    end
end

figure;
subplot(1,2,1);
imagesc(speed_nc);
xlabel('Time step');
ylabel('Cell');
title('Speed - No Control');
colorbar;

subplot(1,2,2);
imagesc(speed_ctrl);
xlabel('Time step');
ylabel('Cell');
title('Speed - ALINEA');
colorbar;

%% ----------------------- SAVE RESULTS ------------------------
% Keep names compatible with simulate_ctm_traffic and preserve
% additional variables in case they are useful later.
results.rho            = rho;
results.fi             = fi;
results.r              = r;
results.rho_c          = rho_contr;
results.fi_c           = fi_contr;
results.r_c            = r_contr;
results.ql_c           = ql_contr;
results.dem            = dem;
results.N              = N;
results.K              = K;
results.T              = T;
results.L              = L;
results.Ir             = Ir;
results.Or             = Or;
results.onramps        = onramps;
results.offramps       = offramps;
results.s              = s;
results.s_c            = s_contr;
results.TTS            = TTS_total_nc;
results.Fuel_time_nc   = Fuel_time_nc;
results.Fuel_time_ctrl = Fuel_time_ctrl;
results.CO2_time_nc    = CO2_time_nc;
results.CO2_time_ctrl  = CO2_time_ctrl;
results.Cong_time_nc   = Cong_time_nc;
results.Cong_time_ctrl = Cong_time_ctrl;
results.speed_nc       = speed_nc;
results.speed_ctrl     = speed_ctrl;

%% -------------------- OPTIONAL ANIMATION ---------------------
% Keep the animation interface compatible with simulate_ctm_traffic.
choice = questdlg(['Which simulation would you like to see?' newline newline ...
                   'CTM    : No-control case' newline ...
                   'ALINEA : Controlled case' newline ...
                   'Both   : Run both animations' newline ...
                   'Skip   : Do not run animation'], ...
                   'Traffic Animation', ...
                   'CTM','ALINEA','Both','Skip');

% If the user closes the window, treat it as Skip.
if isempty(choice)
    choice = 'Skip';
end

switch choice
    
    case 'CTM'
        simulate_ctm_traffic(results,'CTM');
        
    case 'ALINEA'
        simulate_ctm_traffic(results,'ALINEA');
        
    case 'Both'
        simulate_ctm_traffic(results,'Both');
        
    case 'Skip'
        disp('Simulation skipped by user.');
        
end

end
