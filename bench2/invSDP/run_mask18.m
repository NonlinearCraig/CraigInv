function run_mask18(dest)
runner=fileparts(mfilename('fullpath'));
oldDir=pwd; oldPath=path;
leave=onCleanup(@() restore_session(oldDir,oldPath));
cd(dest);
addpath(runner,fullfile(pwd,'inputs'),'-begin');
assert(strcmp(which('algo_mask'),fullfile(pwd,'algo_mask.m')));
assert(isfolder('results') && ~isfile('results/run.json'),'Use a fresh directory');
db=jsondecode(fileread(fullfile(runner,'source-18.json')));
[r,answ]=mosekopt('minimize echo(0)',struct('c',1,'a',sparse(1),'blc',1,'buc',inf));
assert(r==0,'MOSEK license check failed: %s',answ.rcodestr);
[~,info]=mosekopt('version echo(0)');
meta.matlab=version;meta.yalmip=yalmip('version');meta.mosek=info.version;
meta.startedLocal=char(datetime('now','Format','yyyy-MM-dd HH:mm:ss.SSS'));
meta.budget=600;
meta.algorithmSHA256=shaFile('algo_mask.m');
meta.inputSHA256=shaFile(fullfile(runner,'source-18.json'));
meta.driverSHA256=shaFile(fullfile(runner,'run_mask18.m'));
meta.hookSHA256=shaFile(fullfile(runner,'capture_mask.m'));
meta.prepareSHA256=shaFile(fullfile(runner,'prepare.py'));
meta.upstream='ae724b11a7d4365b8e7de4831d9da0763fd6985e';
meta.cases={db.cases.id};
write_json('results/run.json',meta);
for i=1:numel(db.cases)
    c=db.cases(i);id=c.id;
    script=fullfile(pwd,'inputs',['ex_' id '.m']);
    assert(strcmp(which(['ex_' id]),script) && strcmp(shaFile(script),c.sha256),'Wrong input file: %s',id);
    fprintf('Begin case %d %s\n',i,id);
    tick=tic;
    try
        algo_mask(string(id));
    catch err
        fprintf('%s\n',getReport(err,'extended','hyperlinks','off'));
        row=struct('id',id,'status','error','identifier',err.identifier,'synthesisSeconds',toc(tick));
        if strcmp(err.identifier,'Mask:Timeout'),row.status='timeout';end
        if isfile(fullfile('results',[id '.json']))
            write_json(fullfile('results',[id '-writer-error.json']),row);
        else
            write_json(fullfile('results',[id '.json']),row);
        end
    end
    fprintf('End case %s\n',id);
end
end

function write_json(filename,row)
fid=fopen(filename,'w','n','UTF-8');assert(fid>=0);
cleanup=onCleanup(@() fclose(fid));
fprintf(fid,'%s\n',jsonencode(row,'PrettyPrint',true));
end
function restore_session(d,p)
cd(d);path(p);
end
function val=shaFile(f)
fid=fopen(f,'rb');assert(fid>=0);
cleanup=onCleanup(@() fclose(fid));
md=java.security.MessageDigest.getInstance('SHA-256');
md.update(fread(fid,inf,'*uint8'));
val=lower(reshape(dec2hex(typecast(md.digest(),'uint8'),2).',1,[]));
end
