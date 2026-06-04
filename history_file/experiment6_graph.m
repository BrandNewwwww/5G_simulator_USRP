% % ==========================================================
% % 实验六：吞吐量随子载波数量变化统计图 (PL=110dB)
% % ==========================================================
% 
% % 1. 定义自变量：子载波数量
% subcarriers = [72, 180, 300, 600, 900, 1200];
% 
% % 2. 定义因变量：Throughput (Y 值)
% throughput = [7.4658, 16.9761, 16.8019, 13.8037, 6.7807, 3.0803];
% 
% % 3. 定义波动范围 (Delta 值)
% % error_neg 为 Delta 的负向值，error_pos 为 Delta 的正向值
% err_neg = [1.5433, 3.23174, 3.9119, 6.8732, 4.80145, 3.0803];
% err_pos = [1.0906, 3.03491, 3.45537, 6.94452, 10.5744, 11.9758];
% 
% % 4. 绘图
% figure('Color', 'w', 'Name', 'Throughput vs Subcarriers');
% hold on;
% 
% % 绘制柱状图
% b = bar(categorical(subcarriers), throughput, 'FaceColor', [0.2 0.6 0.8], 'EdgeColor', 'none');
% 
% % 绘制误差棒 (波动范围)
% % 'k.' 表示黑色点状，'LineWidth' 设置线条粗细
% errorbar(1:length(subcarriers), throughput, err_neg, err_pos, 'k.', 'LineWidth', 1.5);
% 
% % 5. 修饰图像
% title('Throughput vs Number of Subcarriers (PL=110dB)');
% xlabel('子载波数量 (Subcarriers)');
% ylabel('吞吐量 (Throughput)');
% grid on;
% set(gca, 'FontSize', 12);
% 
% % 在柱子上方标注具体数值
% text(1:length(subcarriers), throughput + err_pos + 0.5, string(throughput), ...
%     'HorizontalAlignment', 'center', 'VerticalAlignment', 'bottom', 'FontSize', 10);
% 
% hold off;
% ==========================================================
% 实验六：吞吐量随子载波数量变化统计图 (PL=70dB 强信号)
% ==========================================================

% 1. 定义自变量：子载波数量
subcarriers = [72, 180, 300, 600, 900, 1200];

% 2. 定义因变量：Throughput (Y 值)
throughput = [9.607, 24.0556, 40.1088, 80.243, 120.377, 160.511];

% 3. 定义波动范围 (Delta 值)
% err_neg 取 Delta 负向值的绝对值，err_pos 取正向值
err_neg = [2.04233, 5.89842, 10.406, 16.6522, 24.9796, 35.6496];
err_pos = [0.499, 1.24845, 2.0812, 4.16305, 6.2449, 8.32675];

% 4. 绘图
figure('Color', 'w', 'Name', 'Throughput vs Subcarriers (70dB)');
hold on;

% 绘制柱状图 (颜色改为代表强信号的绿色系)
b = bar(categorical(subcarriers), throughput, 'FaceColor', [0.4 0.7 0.4], 'EdgeColor', 'none');

% 绘制误差棒 (波动范围)
errorbar(1:length(subcarriers), throughput, err_neg, err_pos, 'k.', 'LineWidth', 1.5);

% 5. 修饰图像
title('Throughput vs Number of Subcarriers (PL=70dB)');
xlabel('子载波数量 (Subcarriers)');
ylabel('吞吐量 (Throughput)');
grid on;
set(gca, 'FontSize', 12);

% 在柱子上方标注具体数值 (略微向上偏移 5 以免重叠)
text(1:length(subcarriers), throughput + err_pos + 5, string(throughput), ...
    'HorizontalAlignment', 'center', 'VerticalAlignment', 'bottom', 'FontSize', 10, 'FontWeight', 'bold');

hold off;