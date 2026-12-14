function result = run_all()

    oldDir = pwd;
    restoreDir = onCleanup(@() cd(oldDir));
    cd(fullfile(fileparts(mfilename('fullpath')), 'benchmarks'));

    % Cluster benchmark
    benchmarks = ["motivate","transcend","cav13_1","car","bound","bound2","contrived","logistic","cav13_2","unicycle","circuit","discrete","deter","basin","lyapunov"];
    for i = 1:length(benchmarks)
        tic
        disp(strcat("========",benchmarks(i),"========"))
        fprintf('benchmark is %s\n', benchmarks(i));
        Prajna(benchmarks(i))
        fprintf('------------------\n');
        toc
    end
end