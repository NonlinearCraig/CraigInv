function run_benchmark(outDir, ids)
% MATLAB R2023a. Synthesis only. Run Verify.wls separately on the JSON.
root = fileparts(mfilename('fullpath'));
if nargin<1, outDir = fullfile(root,'runs','main'); end
if ~exist(outDir,'dir'), mkdir(outDir); end
file = fullfile(outDir,'candidates.json');
assert(~isfile(file),'Use an empty output directory to preserve prior evidence.');
src = fullfile(root,'source-18.json');
sha = fingerprint(src);
assert(strcmp(sha,'2d6268570b5dfbec66fb39706b5269e5a5a5a4ac968de77696492a7da29fb4fb'), ...
    'Input checksum mismatch.');
db = jsondecode(fileread(src));
cases = db.cases;
if nargin>1
    cases = cases(ismember({cases.id},cellstr(ids)));
    assert(~isempty(cases),'No such program.');
end
% Resolve dependencies and check the license outside the measured region.
assert(exist('mosekopt','file') && exist('yalmip','file'),'Add YALMIP and MOSEK to the MATLAB path.');
[r,s]=mosekopt('minimize echo(0)',struct('c',1,'a',sparse(1),'blc',1,'buc',inf));
assert(r==0,'MOSEK: %s',s.rcodestr);
[~,info]=mosekopt('version echo(0)');
if isfield(info,'version'), solverVersion=info.version; else,solverVersion='MOSEK';end
yalmip('clear');
ops=sdpsettings('solver','mosek','verbose',0,'cachesolvers',1,'warning',1);
log.startedLocal = char(datetime('now','Format','yyyy-MM-dd HH:mm:ss.SSS'));
log.matlab=version;
log.yalmip=yalmip('version');
log.mosek=solverVersion;
log.inputSHA256=sha;
log.driverSHA256=fingerprint(fullfile(root,'run_benchmark.m'));
log.solverSHA256=fingerprint(fullfile(root,'craig_solve.m'));
log.method='CraigInv / masked / GramSOS';
log.depth=0; log.iterationCap=8; log.synthesisBudget=600;
log.results=cell(numel(cases),1);
for j=1:numel(cases)
    c=cases(j);
    yalmip('clear');
    clock0=tic;
    try
        row=craig_solve(c,ops,clock0,log.synthesisBudget,log.iterationCap);
        elapsed=toc(clock0);
        if elapsed>log.synthesisBudget, row.status='timeout';end
    catch err
        elapsed=toc(clock0);
        row=struct('status','error','message',err.message);
        if strcmp(err.identifier,'Craig:Timeout'),row.status='timeout';end
        fprintf('%s\n',getReport(err,'extended','hyperlinks','off'));
    end
    row.id=c.id;row.sourceSHA256=c.sha256;row.synthesisSeconds=elapsed;
    log.results{j}=row;
    fprintf('%2d %-16s %-12s %8.5f s',j,c.id,row.status,elapsed);
    if isfield(row,'iterations'),fprintf('  iter=%d',row.iterations);end
    fprintf('\n');
end
txt=jsonencode(log,'PrettyPrint',true);
f=fopen(file,'w','n','UTF-8');assert(f>=0);
closer=onCleanup(@()fclose(f));
fprintf(f,'%s\n',txt);
end

function s=fingerprint(filename)
fid=fopen(filename,'rb'); assert(fid>=0);
c=onCleanup(@()fclose(fid));
md=java.security.MessageDigest.getInstance('SHA-256');
md.update(fread(fid,inf,'*uint8'));
s=lower(reshape(dec2hex(typecast(md.digest(),'uint8'),2).',1,[]));
end
