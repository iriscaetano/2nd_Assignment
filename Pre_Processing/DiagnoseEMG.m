clear; clc; close all;

Files = {
    "C:\Users\Maria Asturiano\Desktop\2nd_Assignment\Raw_Data\Gait\Trial_2_Gait_2.txt"
    "C:\Users\Maria Asturiano\Desktop\2nd_Assignment\Raw_Data\Gait\Trial_2_raw_Gait_2.txt"
    "C:\Users\Maria Asturiano\Desktop\2nd_Assignment\Raw_Data\SLS\Trial_3_Mov_2.txt"
    "C:\Users\Maria Asturiano\Desktop\2nd_Assignment\Raw_Data\SLS\Trial_3_raw_Mov_2.txt"
};

for i = 1:length(Files)

    Data = readmatrix(Files{i});

    Time = Data(:,1);
    EMG = Data(:,2:end);

    fprintf('\n====================================\n');
    fprintf('%s\n', Files{i});
    fprintf('====================================\n');

    fprintf('Number of samples: %d\n', length(Time));
    fprintf('Duration: %.3f s\n', Time(end)-Time(1));
    fprintf('Sampling frequency: %.2f Hz\n', ...
        1/mean(diff(Time)));

    for j = 1:size(EMG,2)

        fprintf('\nMuscle %d:\n', j);
        fprintf('Min: %.4f\n', min(EMG(:,j)));
        fprintf('Max: %.4f\n', max(EMG(:,j)));
        fprintf('Mean: %.4f\n', mean(EMG(:,j)));
        fprintf('Std: %.4f\n', std(EMG(:,j)));
        fprintf('Negative samples: %d\n', sum(EMG(:,j)<0));

    end

    figure('Name',Files{i});

    for j = 1:size(EMG,2)
        subplot(size(EMG,2),1,j);
        plot(Time,EMG(:,j));
        ylabel(sprintf('Muscle %d',j));
        grid on;
    end

    xlabel('Time (s)');
end