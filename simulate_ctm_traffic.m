function simulate_ctm_traffic(results,mode)

rho   = results.rho;
rho_c = results.rho_c;
r     = results.r;      % admitted ramp flow - no control
r_c   = results.r_c;    % admitted ramp flow - ALINEA
dem   = results.dem;    % ramp demand

N = results.N;
K = results.K;

% ON-ramp data
if isfield(results,'Ir')
    Ir = results.Ir;
else
    Ir = zeros(N,1);
end

% OFF-ramp data
if isfield(results,'Or')
    Or = results.Or;
else
    Or = zeros(N,1);
end

% Optional affectation data
hasAffectation = false;
affCell = 0;
affStart = 0;
affEnd = 0;
affSeverity = 1;

if isfield(results,'affCell')
    affCell = results.affCell;
    affStart = results.affStart;
    affEnd = results.affEnd;
    affSeverity = results.affSeverity;

    if affCell >= 1 && affCell <= N
        hasAffectation = true;
    end
end

figure('Name','CTM Traffic Simulation','NumberTitle','off');

for k = 1:5:K

    clf;

    if strcmp(mode,'Both')

        subplot(2,1,1);
        hold on;
        draw_scenario(rho(:,k), dem(:,k), r(:,k), Ir, Or, N, k, ...
            'No Control (CTM)', hasAffectation, affCell, affStart, affEnd, affSeverity);
        hold off;

        subplot(2,1,2);
        hold on;
        draw_scenario(rho_c(:,k), dem(:,k), r_c(:,k), Ir, Or, N, k, ...
            'With ALINEA Control', hasAffectation, affCell, affStart, affEnd, affSeverity);
        hold off;

    elseif strcmp(mode,'ALINEA')

        hold on;
        draw_scenario(rho_c(:,k), dem(:,k), r_c(:,k), Ir, Or, N, k, ...
            'With ALINEA Control', hasAffectation, affCell, affStart, affEnd, affSeverity);
        hold off;

    else

        hold on;
        draw_scenario(rho(:,k), dem(:,k), r(:,k), Ir, Or, N, k, ...
            'No Control (CTM)', hasAffectation, affCell, affStart, affEnd, affSeverity);
        hold off;

    end

    drawnow;
    pause(0.05);
end

end


% ============================================================
% Helper function to draw one scenario
% ============================================================
function draw_scenario(dens, rampDemand, rampFlow, Ir, Or, N, k, plotTitle, ...
                       hasAffectation, affCell, affStart, affEnd, affSeverity)

% -------------------- Draw road cells -----------------------
for i = 1:N
    cellColor = density_to_color(dens(i));

    rectangle('Position',[i,0,1,1], ...
              'FaceColor',cellColor, ...
              'EdgeColor',[0 0 0], ...
              'LineWidth',1);
end

% -------------------- Draw vehicles -------------------------
for i = 1:N
    n = round(dens(i)/20);
    for c = 1:n
        plot(i + rand, 0.5, 'k.', 'MarkerSize', 8);
    end
end

% -------------------- Draw ramps ----------------------------
for i = 1:N

    % ON-ramp exists based on Ir, not based on current flow
    if Ir(i) == 1

        demand_i = rampDemand(i);
        flow_i   = rampFlow(i);

        % Ratio between admitted flow and desired demand
        if demand_i <= 1e-6
            ratio = 1;
        else
            ratio = flow_i / demand_i;
        end

        % Ramp status color
        if ratio >= 0.85
            rampColor = [0.20 0.85 0.20];   % Green: free / almost free
        elseif ratio >= 0.25
            rampColor = [1.00 0.85 0.00];   % Yellow: partially restricted
        else
            rampColor = [1.00 0.00 0.00];   % Red: stopped / strongly restricted
        end

        % White triangle marker: fixed ON-ramp location
        plot(i+0.5, 1.20, '^', ...
            'MarkerEdgeColor','k', ...
            'MarkerFaceColor','w', ...
            'MarkerSize',12, ...
            'LineWidth',1.5);

        % Colored circle: ramp flow status
        plot(i+0.5, 1.20, 'o', ...
            'MarkerEdgeColor','k', ...
            'MarkerFaceColor',rampColor, ...
            'MarkerSize',7, ...
            'LineWidth',1);

        % Optional label when ramp is restricted
        if ratio < 0.85
            text(i+0.5, 1.38, 'Metered', ...
                'HorizontalAlignment','center', ...
                'Color',rampColor, ...
                'FontWeight','bold', ...
                'FontSize',8);
        end
    end

    % OFF-ramp
    if Or(i) == 1
        plot(i+0.5, -0.10, 'bv', ...
            'MarkerFaceColor','b', ...
            'MarkerSize',8);

        text(i+0.5, -0.22, 'OFF', ...
            'HorizontalAlignment','center', ...
            'Color','b', ...
            'FontWeight','bold', ...
            'FontSize',8);
    end
end

% -------------------- Highlight affected cell ---------------
isActive = hasAffectation && (k >= affStart) && (k <= affEnd);

if isActive
    rectangle('Position',[affCell, -0.05, 1, 1.10], ...
              'EdgeColor','b', ...
              'LineWidth',3, ...
              'LineStyle','--');

    text(affCell+0.5, -0.32, ...
        sprintf('Affected cell: %d | Severity: %.2f', affCell, affSeverity), ...
        'HorizontalAlignment','center', ...
        'Color','b', ...
        'FontWeight','bold', ...
        'FontSize',9);

elseif hasAffectation
    text(1, -0.32, ...
        sprintf('Affectation configured: cell %d | severity %.2f | active [%d, %d]', ...
        affCell, affSeverity, affStart, affEnd), ...
        'Color',[0.2 0.2 0.2], ...
        'FontSize',9, ...
        'FontWeight','bold');
end

% -------------------- Titles and axes -----------------------
xlim([1 N+1]);
ylim([-0.40 2]);

title(sprintf('%s  |  Time step: %d', plotTitle, k), 'FontWeight','bold');
xlabel('Cell index');
ylabel('Road state');

% Legend-like labels
text(N+0.2, 1.20, 'ON-ramp', ...
    'Color',[0.20 0.85 0.20], ...
    'FontWeight','bold');

text(N+0.2, 1.05, 'Status', ...
    'Color',[1.00 0.85 0.00], ...
    'FontWeight','bold');

text(N+0.2, -0.10, 'OFF-ramp', ...
    'Color','b', ...
    'FontWeight','bold');

box on;

end


% ============================================================
% Density to color map: green -> orange -> red
% ============================================================
function color = density_to_color(d)

x = max(0, min(1, d/150));

green  = [0.20 0.75 0.20];
orange = [1.00 0.60 0.00];
red    = [0.85 0.10 0.10];

if x <= 0.5
    t = x / 0.5;
    color = (1-t)*green + t*orange;
else
    t = (x-0.5) / 0.5;
    color = (1-t)*orange + t*red;
end

end