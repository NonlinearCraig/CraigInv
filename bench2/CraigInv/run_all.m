function result = run_all()

    % Resolve benchmarks/algorithm.m instead of the sibling experiment script.
    oldDir = pwd;
    restoreDir = onCleanup(@() cd(oldDir));
    cd(fullfile(fileparts(mfilename('fullpath')), 'benchmarks'));

    % Cluster benchmark
    % benchmarks = ["fermat2","firefly","illinois","lcm","mannadiv","mesi","moesi","petter","readerwriter","wensely","z3sqrt","ex_sqrt","freire1","freire2","berkeley","cohencu","cohendiv","euclidex2"];
    benchmarks = "ex_sqrt";
    result = strings(size(benchmarks));
    for i = 1:length(benchmarks)
        disp(strcat("========",benchmarks(i),"========"))
        fprintf('benchmark is %s\n', benchmarks(i));
        algorithm(benchmarks(i))
        result(i) = fullfile(pwd, benchmarks(i) + ".txt");
        fprintf('------------------\n');
    end
end
