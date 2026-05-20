%% =========================================================================
%  PRÁCTICA 4: Probabilidad de Error en PCM - Codificación Polar NRZ
%  Universidad de Cuenca - Facultad de Ingeniería
%  Carrera de Ingeniería en Telecomunicaciones
%  Comunicaciones Digitales - Período: Marzo-Agosto 2026
%
%  Referencia: Haykin, S., Moher, M., Communication Systems, 5th Ed., 2010.
% =========================================================================
%
%  DESCRIPCIÓN MATEMÁTICA DEL SISTEMA
%  -----------------------------------
%
%  1) POTENCIA DE LA SEÑAL POLAR NRZ
%     Para Polar NRZ, el bit '1' se transmite como +A y el bit '0' como -A.
%     Con P0 = P1 = 1/2, la potencia media de la señal es:
%
%         P_s = E[s²(t)] = P1·A² + P0·(-A)² = A²
%
%     La energía por bit es:
%         E_b = A² · Tb
%
%  2) CONVERSIÓN SNR(dB) → POTENCIA DE RUIDO
%     La SNR en banda base se define como:
%         SNR = E_b / (N0/2)   →   N0/2 = E_b / SNR_lineal
%
%     Convirtiendo de dB a lineal:
%         SNR_lineal = 10^(SNR_dB / 10)
%
%     La varianza del ruido AWGN en el muestreo es:
%         σ² = N0/2  (densidad espectral de potencia bilateral por muestra
%                     al final del filtro acoplado normalizado)
%
%     NOTA CRÍTICA: σ² debe calcularse a partir de E_b real de la señal,
%     NO de un valor arbitrario. Esto evita que la BER caiga a cero
%     artificialmente.
%
%  3) FILTRO ACOPLADO (Matched Filter)
%     El filtro acoplado maximiza la SNR en el instante de muestreo.
%     Para un pulso rectangular p(t) de amplitud A y duración Tb,
%     la respuesta al impulso del filtro acoplado es:
%
%         h(t) = p(Tb - t)  →  para pulso rectangular = p(t) misma forma
%
%     Su salida en t = Tb es la correlación acumulada:
%         y(Tb) = ∫₀^Tb s(t)·p(t) dt
%
%     Implementación discreta: convolución de la señal con el pulso
%     y muestreo en la última muestra de cada bit (t = i·Tb).
%
%  4) BER TEÓRICA POLAR NRZ
%     La probabilidad de error teórica para Polar NRZ con filtro acoplado es:
%
%         Pe = Q( sqrt(2·Eb/N0) )
%
%     donde Q(x) = (1/2)·erfc(x/√2)
%
%     Esto se deriva del hecho de que la distancia euclidiana entre +A y -A
%     es 2A, y la energía por bit es Eb = A²·Tb.
%
%  5) UMBRAL DE DECISIÓN
%     Con P0 = P1 = 1/2 y ruido simétrico, el umbral óptimo es λ = 0:
%         Decide '1' si y(ti) > 0
%         Decide '0' si y(ti) < 0
%
% =========================================================================

clear; clc; close all;

%% =========================================================================
%  BLOQUE 1: PARÁMETROS DEL SISTEMA
% =========================================================================

fprintf('=== SIMULACIÓN BER PCM - POLAR NRZ ===\n\n');

% --- Parámetros de la señal ---
N_bits    = 100000;      % Número de bits (suficientemente grande para BER realista)
A         = 1;           % Amplitud del pulso [V]  → ±A para Polar NRZ
Tb        = 1e-3;        % Duración de un bit [s]  → 1 ms
fs        = 8000;        % Frecuencia de muestreo [Hz]
Ns        = fs * Tb;     % Muestras por bit = fs/fb = 8 muestras/bit

% Verificar que Ns sea entero
if mod(Ns,1) ~= 0
    error('fs*Tb debe ser entero. Ajuste fs o Tb.');
end
Ns = round(Ns);

% --- Parámetros del canal ---
SNR_dB_vec = 0:2:14;    % Vector de SNR en dB (0, 2, 4, ..., 14)
N_SNR      = length(SNR_dB_vec);

% --- Energía por bit (parámetro físico fundamental) ---
% E_b = A² · Tb  (energía de un pulso rectangular de amplitud A y duración Tb)
E_b = A^2 * Tb;

fprintf('Parámetros del sistema:\n');
fprintf('  Número de bits  : %d\n', N_bits);
fprintf('  Amplitud A      : %.2f V\n', A);
fprintf('  Tiempo de bit Tb: %.1f ms\n', Tb*1e3);
fprintf('  Frec. muestreo  : %.0f Hz\n', fs);
fprintf('  Muestras/bit    : %d\n', Ns);
fprintf('  Energía/bit Eb  : %.2e J\n\n', E_b);

%% =========================================================================
%  BLOQUE 2: GENERACIÓN DE BITS ALEATORIOS (P0 = P1 = 0.5)
% =========================================================================

% Generar bits: 0 y 1 con igual probabilidad
bits_tx = randi([0, 1], 1, N_bits);   % Vector de N_bits bits aleatorios

fprintf('Generación de bits:\n');
fprintf('  P(bit=1) empírica: %.4f\n', sum(bits_tx==1)/N_bits);
fprintf('  P(bit=0) empírica: %.4f\n\n', sum(bits_tx==0)/N_bits);

%% =========================================================================
%  BLOQUE 3: CODIFICACIÓN POLAR NRZ
%  Mapeo: bit '1' → +A,  bit '0' → -A
% =========================================================================

% Mapear bits a amplitudes Polar NRZ
simbolos = 2*bits_tx - 1;   % 0→-1,  1→+1  (luego se multiplica por A)
simbolos = A * simbolos;     % Amplitudes: +A o -A

% Construir señal PCM: cada símbolo se repite Ns veces (pulso rectangular)
s_pcm = repelem(simbolos, Ns);   % Señal PCM transmitida
t_full = (0:length(s_pcm)-1) / fs;   % Eje de tiempo completo

fprintf('Codificación Polar NRZ:\n');
fprintf('  Bit 1 → +%.1f V\n', A);
fprintf('  Bit 0 → -%.1f V\n\n', A);

%% =========================================================================
%  BLOQUE 4: FILTRO ACOPLADO (Matched Filter)
%  Para Polar NRZ, el pulso base es p(t) = A, 0 ≤ t ≤ Tb
%  La respuesta al impulso del filtro acoplado es h(t) = p(Tb-t) = p(t)
%  (simétrico para pulso rectangular)
%  Implementación: correlador discreto normalizado
% =========================================================================

% Pulso del filtro acoplado (igual al pulso transmisor, normalizado)
% La normalización evita que la ganancia del filtro distorsione el cálculo de σ
h_mf = ones(1, Ns) / Ns;   % Promediador: equivale a integrar y normalizar

% NOTA: Dividir por Ns normaliza la salida del filtro, de modo que:
%   - Para señal sin ruido: salida = +A o -A exactamente
%   - La varianza del ruido a la salida = σ²_entrada / Ns

%% =========================================================================
%  BLOQUE 5: SIMULACIÓN BER PARA CADA VALOR DE SNR
% =========================================================================

BER_sim  = zeros(1, N_SNR);   % BER simulada
BER_teo  = zeros(1, N_SNR);   % BER teórica

fprintf('Simulación en curso...\n');
fprintf('%-8s %-15s %-15s\n', 'SNR(dB)', 'BER Simulada', 'BER Teórica');
fprintf('%s\n', repmat('-',1,40));

for idx = 1:N_SNR
    
    SNR_dB = SNR_dB_vec(idx);
    
    % -----------------------------------------------------------------
    %  CÁLCULO DE LA VARIANZA DEL RUIDO
    %  SNR lineal: SNR_lin = Eb / (N0/2)
    %  Por tanto: N0/2 = Eb / SNR_lin
    %
    %  El ruido se agrega a la señal muestreada (en banda base discreta).
    %  A la salida del filtro acoplado normalizado (÷Ns), la varianza del
    %  ruido queda reducida por Ns:
    %       σ²_salida_MF = σ²_entrada / Ns
    %
    %  Para que la SNR en el punto de muestreo sea la SNR deseada:
    %       SNR = (A²) / σ²_salida_MF
    %       σ²_salida_MF = A² / SNR_lin
    %
    %  Esto es equivalente a:
    %       σ²_entrada = A² · Ns / SNR_lin = Eb · fs / SNR_lin
    %  -----------------------------------------------------------------
    
    SNR_lin = 10^(SNR_dB/10);   % Conversión dB → lineal
    
    % Varianza del ruido a agregar a la señal en tiempo continuo discreto
    % Derivación: SNR = Eb/(N0/2), N0/2 = Eb/SNR_lin
    % Para el correlador normalizado: σ²_ruido = A²/SNR_lin
    sigma2 = A^2 / SNR_lin;     % Varianza del ruido efectiva post-MF
    sigma  = sqrt(sigma2);      % Desviación estándar
    
    % -----------------------------------------------------------------
    %  GENERACIÓN DE RUIDO AWGN
    %  El ruido se agrega a la señal ANTES del receptor
    %  Para que después del filtro acoplado normalizado la varianza sea σ²,
    %  el ruido de entrada debe tener varianza σ²·Ns
    % -----------------------------------------------------------------
    
    sigma_entrada = sigma * sqrt(Ns);   % Desv. estándar del ruido de entrada
    ruido = sigma_entrada * randn(1, length(s_pcm));   % Ruido AWGN
    
    % Señal recibida: señal PCM + ruido
    x_recibido = s_pcm + ruido;
    
    % -----------------------------------------------------------------
    %  FILTRO ACOPLADO: Convolución + Muestreo en t = i·Tb
    % -----------------------------------------------------------------
    
    y_filtro = filter(h_mf, 1, x_recibido);   % Salida del filtro acoplado
    
    % Muestreo en el instante óptimo: última muestra de cada bit
    % Índices: Ns, 2·Ns, 3·Ns, ..., N_bits·Ns
    indices_muestreo = Ns : Ns : N_bits*Ns;
    y_muestras = y_filtro(indices_muestreo);   % Muestras de decisión
    
    % -----------------------------------------------------------------
    %  DISPOSITIVO DE DECISIÓN
    %  Umbral λ = 0 (óptimo para P0=P1 y ruido simétrico)
    %  Decide '1' si y(ti) > 0, decide '0' si y(ti) ≤ 0
    % -----------------------------------------------------------------
    
    umbral = 0;
    bits_rx = double(y_muestras > umbral);   % Bits recibidos (0 o 1)
    
    % -----------------------------------------------------------------
    %  CÁLCULO DE BER SIMULADA
    %  Pe = Número de bits en error / Número de bits enviados
    % -----------------------------------------------------------------
    
    errores = sum(bits_rx ~= bits_tx);
    BER_sim(idx) = errores / N_bits;
    
    % -----------------------------------------------------------------
    %  BER TEÓRICA POLAR NRZ
    %  Pe = Q(sqrt(2·Eb/N0)) = (1/2)·erfc(sqrt(Eb/N0))
    %  Con Eb/N0 = SNR_lin/2  (ya que SNR = Eb/(N0/2) → Eb/N0 = SNR/2)
    % -----------------------------------------------------------------
    
    EbN0_lin = SNR_lin / 2;   % Eb/N0 en lineal
    BER_teo(idx) = 0.5 * erfc(sqrt(EbN0_lin));
    
    fprintf('%-8.0f %-15.6f %-15.6f\n', SNR_dB, BER_sim(idx), BER_teo(idx));
end

fprintf('\n');

%% =========================================================================
%  BLOQUE 6: GRÁFICAS DE SEÑALES (para un fragmento pequeño)
% =========================================================================

% Mostrar solo los primeros N_vis bits para claridad visual
N_vis   = 10;
t_vis   = (0 : N_vis*Ns - 1) / fs * 1e3;   % Tiempo en ms
idx_vis = 1 : N_vis*Ns;

% Calcular señal recibida y salida del filtro para último SNR (14 dB)
SNR_vis    = 14;
SNR_vis_lin = 10^(SNR_vis/10);
sigma_vis   = sqrt(A^2/SNR_vis_lin);
sigma_ent_v = sigma_vis * sqrt(Ns);
ruido_vis   = sigma_ent_v * randn(1, length(s_pcm));
x_vis       = s_pcm + ruido_vis;
y_vis       = filter(h_mf, 1, x_vis);

figure('Name','Señales del Sistema PCM - Polar NRZ','Color','w','Position',[100 100 1000 750]);

% --- Subplot 1: Señal PCM transmitida ---
subplot(3,1,1);
stairs(t_vis, s_pcm(idx_vis), 'b', 'LineWidth', 2);
xlabel('Tiempo [ms]','FontSize',11);
ylabel('Amplitud [V]','FontSize',11);
title('Señal PCM Transmitida - Polar NRZ (±A)','FontSize',12,'FontWeight','bold');
ylim([-1.5*A, 1.5*A]);
grid on; box on;
legend('s(t)','Location','northeast');

% --- Subplot 2: Señal recibida con ruido (SNR = 14 dB) ---
subplot(3,1,2);
plot(t_vis, x_vis(idx_vis), 'r', 'LineWidth', 0.8);
hold on;
stairs(t_vis, s_pcm(idx_vis), 'b--', 'LineWidth', 1.5);
xlabel('Tiempo [ms]','FontSize',11);
ylabel('Amplitud [V]','FontSize',11);
title(sprintf('Señal Recibida con Ruido AWGN (SNR = %d dB)', SNR_vis),'FontSize',12,'FontWeight','bold');
legend('x(t) = s(t)+w(t)', 's(t) original','Location','northeast');
grid on; box on;

% --- Subplot 3: Salida del filtro acoplado ---
subplot(3,1,3);
plot(t_vis, y_vis(idx_vis), 'm', 'LineWidth', 1.5);
hold on;
% Marcar instantes de muestreo
idx_mues_vis = Ns:Ns:N_vis*Ns;
stem(t_vis(idx_mues_vis), y_vis(idx_mues_vis), 'ko', ...
     'MarkerSize', 8, 'LineWidth', 2, 'MarkerFaceColor','k');
yline(0, 'g--', 'Umbral λ=0', 'LineWidth', 1.5, 'LabelHorizontalAlignment','left');
xlabel('Tiempo [ms]','FontSize',11);
ylabel('Amplitud [V]','FontSize',11);
title('Salida del Filtro Acoplado y Muestras de Decisión','FontSize',12,'FontWeight','bold');
legend('y(t)', 'y(t_i) muestras', 'Umbral λ=0','Location','northeast');
grid on; box on;

sgtitle('Sistema de Transmisión PCM - Polar NRZ','FontSize',14,'FontWeight','bold');

%% =========================================================================
%  BLOQUE 7: GRÁFICA BER SIMULADA vs TEÓRICA (Polar NRZ)
% =========================================================================

figure('Name','BER: Simulada vs Teórica','Color','w','Position',[200 200 800 500]);

semilogy(SNR_dB_vec, BER_teo, 'b-o', 'LineWidth', 2, 'MarkerSize', 8, ...
         'MarkerFaceColor','b', 'DisplayName', 'BER Teórica Polar NRZ');
hold on;
semilogy(SNR_dB_vec, BER_sim, 'r--s', 'LineWidth', 2, 'MarkerSize', 8, ...
         'MarkerFaceColor','r', 'DisplayName', 'BER Simulada Polar NRZ');

xlabel('SNR [dB]','FontSize',13,'FontWeight','bold');
ylabel('Probabilidad de Error P_e','FontSize',13,'FontWeight','bold');
title('BER Simulada vs Teórica - PCM Polar NRZ','FontSize',14,'FontWeight','bold');
legend('Location','southwest','FontSize',12);
grid on; grid minor;
xlim([min(SNR_dB_vec)-0.5, max(SNR_dB_vec)+0.5]);
ylim([1e-6, 1]);
xticks(SNR_dB_vec);

%% =========================================================================
%  BLOQUE 8: BER TEÓRICAS COMPARATIVAS (Polar NRZ, Unipolar NRZ, Bipolar RZ)
% =========================================================================
%
%  Fórmulas teóricas de BER:
%
%  a) Polar NRZ:    Pe = Q(sqrt(2·Eb/N0))
%                   Envía ±A → máxima distancia euclidiana = 2A
%
%  b) Unipolar NRZ: Pe = Q(sqrt(Eb/N0))
%                   Envía 0 o +A → distancia euclidiana = A (menor)
%                   Requiere 3 dB más de SNR que Polar NRZ para misma BER
%
%  c) Bipolar RZ:   Pe = (3/2)·Q(sqrt(2·Eb/N0)) (aproximación para Pe<<1)
%                   El '1' alterna entre +A y -A; el '0' es siempre 0
%                   Penalización por interferencia entre símbolos adyacentes
%
% =========================================================================

SNR_dB_comp = 0:0.5:14;
SNR_lin_comp = 10.^(SNR_dB_comp/10);
EbN0_comp    = SNR_lin_comp / 2;

BER_polar    = 0.5 * erfc(sqrt(EbN0_comp));            % Polar NRZ
BER_unipolar = 0.5 * erfc(sqrt(EbN0_comp/2));          % Unipolar NRZ
BER_bipolar  = (3/2) * 0.5 * erfc(sqrt(EbN0_comp));    % Bipolar RZ (aprox.)

figure('Name','BER Teóricas Comparativas','Color','w','Position',[300 150 800 500]);

semilogy(SNR_dB_comp, BER_polar,    'b-',  'LineWidth',2.5, 'DisplayName','Polar NRZ');
hold on;
semilogy(SNR_dB_comp, BER_unipolar, 'r--', 'LineWidth',2.5, 'DisplayName','Unipolar NRZ');
semilogy(SNR_dB_comp, BER_bipolar,  'g-.', 'LineWidth',2.5, 'DisplayName','Bipolar RZ (aprox.)');

xlabel('SNR [dB]','FontSize',13,'FontWeight','bold');
ylabel('Probabilidad de Error P_e','FontSize',13,'FontWeight','bold');
title('BER Teórica Comparativa: Polar NRZ, Unipolar NRZ, Bipolar RZ',...
      'FontSize',13,'FontWeight','bold');
legend('Location','southwest','FontSize',12);
grid on; grid minor;
xlim([0, 14]); ylim([1e-6, 1]);
xticks(0:2:14);

annotation('textbox',[0.55 0.55 0.35 0.30],'String',...
    {'Notas:','• Polar NRZ: óptimo (±A)','• Unipolar: ~3dB peor',...
     '• Bipolar RZ: penaliza','  por correlación'},...
    'FontSize',10,'BackgroundColor','w','EdgeColor','k','FitBoxToText','on');

%% =========================================================================
%  BLOQUE 9: RESUMEN NUMÉRICO
% =========================================================================

fprintf('=== TABLA DE RESULTADOS ===\n');
fprintf('%-10s %-15s %-15s %-15s\n','SNR(dB)','BER Simulada','BER Teórica','Error rel. (%)');
fprintf('%s\n', repmat('-',1,60));
for idx = 1:N_SNR
    if BER_teo(idx) > 0
        err_rel = abs(BER_sim(idx) - BER_teo(idx)) / BER_teo(idx) * 100;
    else
        err_rel = NaN;
    end
    fprintf('%-10.0f %-15.2e %-15.2e %-15.1f\n', ...
            SNR_dB_vec(idx), BER_sim(idx), BER_teo(idx), err_rel);
end

fprintf('\n');
fprintf('=== NOTAS PARA MODIFICAR EL SISTEMA ===\n\n');

fprintf('--- UNIPOLAR NRZ ---\n');
fprintf('  Mapeo      : bit 1 → +A,  bit 0 → 0 (no -A)\n');
fprintf('  Umbral     : λ = A/2 (mitad entre 0 y A)\n');
fprintf('  Energía/bit: Eb = (A²·Tb)/2 (solo el 1 tiene energía)\n');
fprintf('  BER teórica: Pe = Q(sqrt(Eb/N0))   [3 dB peor que Polar]\n');
fprintf('  Cambio cód : simbolos = A*bits_tx;  umbral = A/2;\n\n');

fprintf('--- BIPOLAR RZ ---\n');
fprintf('  Mapeo      : bit 1 → pulso que alterna +A/-A (½ duración)\n');
fprintf('               bit 0 → siempre 0 V\n');
fprintf('  Umbral     : λ₁ = +A/2, λ₂ = -A/2 (doble umbral)\n');
fprintf('  BER teórica: Pe ≈ (3/2)·Q(sqrt(2Eb/N0))  [aprox. Pe<<1]\n');
fprintf('  El filtro acoplado debe ajustarse al medio-pulso RZ\n\n');

fprintf('Simulación completada exitosamente.\n');

% =========================================================================
%  FIN DEL SCRIPT
% =========================================================================