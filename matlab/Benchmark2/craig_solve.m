function row=craig_solve(c,ops,t0,budget,cap)
% A masked graph z=P(y) represents the paired inequalities +/-(z-P)<=0.
% Basic polynomials are matrices [exponents, coefficient], with no symbolic
% solver variables. Decision variables act on their coefficient columns.
m=decodeCase(c);
h=numel(m.z); k=size(m.powers,1);
row.y=m.names(m.y); row.z=m.names(m.z);
row.degree=c.file_template.degree; row.branches=numel(c.branches);
row.sideConditions=m.known;
row.trace={}; row.iterations=0;
current=features(m.x,m);
% Depth 0: use Pre for coverage. Keep the original exit certificate in initialize.
[A,b]=cover(current,ideal(m.pre),h);
[A,b]=uniqueRows(A,b);
[init,problem,weights]=initialize(m,A,b,t0,budget);
if isempty(init),row.status='no_initial';return;end
a=reshape(init(1:k*h),k,h);
row.guardWeights=weights;
row.initial=record(m.powers,a);
row.initialSeconds=toc(t0);
% Coefficient maps for the current graph and its images reduced modulo
% the equalities available on each branch.
% Branch updates are used only after the initial candidate has been fixed.
maps=cell(numel(c.branches),1);
for j=1:numel(maps)
    step=features(m.next{j},m);
    gb=ideal([m.K;{m.guard};m.when{j}]);
    [E,T]=collect(reduceAll([current;step],gb));
    idx=h+k;
    maps{j}=struct('E',E,'Z',T(:,1:h),'V',T(:,h+1:idx),...
        'ZN',T(:,idx+1:idx+h),'VN',T(:,idx+h+1:end),...
        'normRows',any(E(:,m.z)>0,2));
end
% Only a numerical stopping test. NO candidate is counted as verified here.
row.initialDefect=defectNorm(maps,a);
row.defect=row.initialDefect;
if row.defect>1e-9
    d=0;
    for j=1:numel(maps),d=max(d,max(sum(maps{j}.E,2)));end
    gram=gramMap(numel(m.names),ceil(d/2));
    for j=1:numel(maps)
        [ok,which]=ismember(maps{j}.E,gram.E,'rows');
        assert(all(ok),'Basis misses a monomial');
        maps{j}.lift=sparse(which,1:numel(which),1,size(gram.E,1),numel(which));
    end
    for iter=1:cap
        checkTime(t0,budget);
        tick=tic;
        [M,diagA]=halfStep(maps,gram,a,{},problem,ops,t0,budget);
        diagA.seconds=toc(tick); diagA.multipliers=M;
        tick=tic;
        [aNext,diagB]=halfStep(maps,gram,a,M,problem,ops,t0,budget);
        diagB.seconds=toc(tick);
        row.iterations=iter;
        row.defect=defectNorm(maps,aNext);
        row.trace{iter}=struct('iteration',iter,'A',diagA,'B',diagB,...
             'polynomials',record(m.powers,aNext),'defect',row.defect);
        stalled=isequal(a,aNext);
        a=aNext;
        if row.defect<=1e-9 || stalled,break;end
    end
end
row.candidate=record(m.powers,a);
row.status='candidate';
checkTime(t0,budget);
end

function checkTime(t,b)
if toc(t)>=b,error('Craig:Timeout','Synthesis time limit reached.');end
end

function mat=record(E,a)
[p,q]=rat(a,1e-8);
assert(all(isfinite(a(:))) && all(q(:)>0) && all(abs([p(:);q(:)])<2^53));
mat=full([E,p,q]); % all monomials, then all numerators and all denominators
end

function a=snap(x,tolerance)
[p,q]=rat(full(x),tolerance);
a=p./q;
end

function v=features(x,m)
v=[x(m.z);evaluateBasis(x(m.y),m.powers)];
end

function [A,b]=cover(polys,gb,h)
[~,C]=collect(reduceAll(polys,gb));
A=kron(speye(h),C(:,h+1:end));
b=full(reshape(C(:,1:h),[],1));
end

function [A,b]=uniqueRows(A,b)
R=unique(full([A,b]),'rows');
R=R(any(R~=0,2),:);
A=sparse(R(:,1:end-1)); b=R(:,end);
end

function [solution,P,chosen]=initialize(m,A,b,t0,budget)
% Eliminate linear z terms in the exit certificate. Weights multiplying
% a guard involving z are enumerated to keep the other variables affine.
h=numel(m.z); k=size(m.powers,1);
nvar=h*k;g=m.guard;K=m.K;
assert(~any(cellfun(@(p)any(any(p(:,m.z))),K)),'K must only depend on y');
active=m.post(~cellfun(@(p)isempty(p)||(size(p,1)==1 && ~any(p(1,1:end-1)) && p(1,end)<=0),m.post));
if any(any(g(:,m.z))) && ~isempty(active)
    grid=(0:8)';
    for j=2:numel(active)
        grid=[repelem(grid,9,1),repmat((0:8)',size(grid,1),1)]; %#ok<AGROW>
    end
    assert(size(grid,2)==numel(active));
    [~,ix]=sort(sum(grid,2)); grid=grid(ix,:);
    free=false;
else
    grid=zeros(1,numel(active));free=true;
    K=[K;cellfun(@(p)mul(p,g),K,'UniformOutput',false)];
end
solution=[];chosen=[];
B=evaluateBasis(m.x(m.y),m.powers);
for trial=1:size(grid,1)
    checkTime(t0,budget);
    nb=numel(K)+double(free);
    n=nvar+nb*numel(active);
    P=struct('A',[A,sparse(size(A,1),n-nvar)],'b',b,'G',sparse(0,n),'d',zeros(0,1),'na',nvar);
    for j=1:numel(active)
        % q = -post - w*g + beta*K - u*(z-P(y)), q >= 0.
        poly=add(scale(active{j},-1),scale(g,-grid(trial,j)));
        terms=any(poly(:,m.z),2);
        assert(all(sum(poly(terms,1:end-1),2)==1),'Nonlinear target in exit');
        u=(poly(terms,m.z)'*poly(terms,end))';
        ext=K;
        if free,ext=[ext;{scale(g,-1)}];end
        [E,C]=collect([{poly(~terms,:)};B;ext]);
        R=sparse(size(C,1),n);
        R(:,1:nvar)=kron(u,C(:,2:k+1));
        R(:,nvar+(j-1)*nb+(1:nb))=C(:,k+2:end);
        rhs=-full(C(:,1));
        even=all(mod(E,2)==0,2);
        P.A=[P.A;R(~even,:)];P.b=[P.b;rhs(~even)];
        P.G=[P.G;R(even,:)];P.d=[P.d;rhs(even)];
    end
    [P.A,P.b]=uniqueRows(P.A,P.b);
    [P.G,P.d]=uniqueRows(P.G,P.d);
    if any(~any(P.A,2) & P.b~=0) || any(~any(P.G,2) & P.d>0),continue;end
    P.G=[P.G; sparse(n-nvar,nvar),speye(n-nvar)];
    P.d=[P.d;zeros(n-nvar,1)];
    solution=lp(P,t0,budget);
    if ~isempty(solution)
        if ~free,chosen=grid(trial,:);end
        return
    end
end
end

function x=lp(P,t0,budget)
% Minimize the L1 norm of all unknowns with a simplex basic solution.
checkTime(t0,budget);
n=size(P.A,2); I=speye(n);
task.c=[zeros(n,1);ones(n,1)];
task.a=[P.A,sparse(size(P.A,1),n);P.G,sparse(size(P.G,1),n);I,-I;-I,-I];
task.blc=[P.b;P.d;-inf(2*n,1)];task.buc=[P.b;inf(size(P.d));zeros(2*n,1)];
params.MSK_IPAR_OPTIMIZER='MSK_OPTIMIZER_DUAL_SIMPLEX';
params.MSK_DPAR_OPTIMIZER_MAX_TIME=max(0.01,budget-toc(t0));
[code,r]=mosekopt('minimize echo(0)',task,params);
if code~=0,error('MOSEK LP returned %s',r.rcodestr);end
if any(strcmp(r.sol.bas.solsta,{'PRIMAL_INFEASIBLE_CER','PRIM_INFEAS_CER'})),x=[];return;end
assert(strcmp(r.sol.bas.solsta,'OPTIMAL'),'LP status: %s',r.sol.bas.solsta);
x=snap(r.sol.bas.xx(1:n),1e-8);
assert(norm(P.A*x-P.b,inf)<1e-7 && all(P.G*x>=P.d-1e-7),'LP reconstruction failed');
end

function val=defectNorm(maps,a)
% For each branch, can a constant multiplier transport the graph exactly?
val=0;
for j=1:numel(maps)
    L=maps{j};
    R=full(L.Z-L.V*a); N=full(L.ZN-L.VN*a);
    v=norm(N-R*(pinv(R)*N),inf);
    val=max(val,v);
end
end

function gram=gramMap(n,d)
% Linear map from vec(Q) to coefficients of basis'*Q*basis.
B=basis(n,d);m=size(B,1);
[gram.E,~,which]=unique(repmat(B,m,1)+repelem(B,m,1),'rows');
gram.map=sparse(which,1:m^2,1,size(gram.E,1),m^2);
gram.size=m;
gram.scale=full(gram.map*reshape(eye(m),[],1));
end

function [out,report]=halfStep(maps,gram,a,M,P,ops,t0,budget)
% A: freeze a and optimize branch matrices. B: freeze the matrices and
% fit coefficients. A PSD Gram matrix is used for each sign of each defect.
[k,h]=size(a);isA=isempty(M);lambda=sdpvar(1);
F=[lambda>=0];vars=cell(size(maps));
if ~isA
    x=sdpvar(size(P.A,2),1);
    if ~isempty(P.b),F=[F,P.A*x==P.b];end
    if ~isempty(P.d),F=[F,P.G*x>=P.d];end
    a=reshape(x(1:P.na),k,h);
end
for j=1:numel(maps)
    L=maps{j};
    if isA
        vars{j}=sdpvar(h,h,'full'); mat=vars{j};
    else
        mat=M{j};
    end
    D=(L.ZN-L.VN*a)-(L.Z-L.V*a)*mat';
    if any(L.normRows)
        normalized=D(L.normRows,:);
        F=[F,normalized(:)==0]; %#ok<AGROW>
    end
    for t=1:h
        for sign=[-1,1]
            Q=sdpvar(gram.size,gram.size,'symmetric');
            F=[F,Q>=0,gram.map*Q(:)==gram.scale*lambda+sign*L.lift*D(:,t)]; %#ok<AGROW>
        end
    end
end
checkTime(t0,budget);
ops.mosek.MSK_DPAR_OPTIMIZER_MAX_TIME=max(0.01,budget-toc(t0));
r=optimize(F,lambda,ops);
assert(r.problem==0,'SDP failed: %s',r.info);
report=struct('lambda',value(lambda),'solverSeconds',r.solvertime,'gramOrder',gram.size,...
    'gramCount',2*h*numel(maps),'recovery','rationalize');
if isA
    out=cellfun(@(s)snap(value(s),1e-6),vars,'UniformOutput',false);
    for i=1:numel(out),assert(all(isfinite(out{i}(:))));end
else
    raw=value(a);
    missing=find(isnan(raw));
    if ~isempty(missing)
        % YALMIP may omit coefficients absent from the fixed-M problem.
        % Only an exactly zero column in EVERY constraint can be set to 0.
        assert(nnz(P.A(:,missing))==0 && nnz(P.G(:,missing))==0,...
            'Missing coefficient occurs in an initialization constraint');
        for j=1:numel(maps)
            L=maps{j};
            C=kron(speye(h),L.VN)-kron(M{j},L.V);
            assert(nnz(C(:,missing))==0,'Missing coefficient occurs in a branch');
        end
        raw(missing)=0;
        report.unusedCoefficientsSetToZero=missing(:)';
    end
    assert(all(isfinite(raw(:))),'Nonfinite coefficient in step B');
    out=snap(raw,1e-6);
    % A near-zero numerical slack is not a certificate. If rounding does
    % not close the identities, solve their zero-slack linear system at M.
    if value(lambda)<1e-5 && defectNorm(maps,out)>1e-9
        for j=1:numel(maps)
            L=maps{j};
            C=kron(speye(h),L.VN)-kron(M{j},L.V);
            rhs=L.ZN-L.Z*M{j}';
            P.A=[P.A;C,sparse(size(C,1),size(P.A,2)-P.na)];
            P.b=[P.b;full(rhs(:))];
        end
        [P.A,P.b]=uniqueRows(P.A,P.b);
        v=lp(P,t0,budget);
        if ~isempty(v),out=reshape(v(1:P.na),k,h);report.recovery='fixed-M LP';end
    end
end
end

function m=decodeCase(c)
m.names=c.state(:); n=numel(m.names);
m.x=mat2cell([eye(n),ones(n,1)],ones(n,1),n+1);
[ok,m.y]=ismember(c.file_template.y,m.names);assert(all(ok));
[ok,m.z]=ismember(c.file_template.z,m.names);assert(all(ok));
assert(isequal([m.y(:);m.z(:)],(1:n)'));
m.known=c.file_template.known_le;
if strcmp(c.id,'sqrt')
    [m.y,m.z]=deal(m.z,m.y);
elseif strcmp(c.id,'wensley')
    % Same sign assumptions and guard-boundary bounds as in RunMain.wls.
    % These are part of the candidate and must be proven by the verifier.
    m.known={'-vp';'-vq';'-ve';'-vd';'vy*vq-vp';'vp-(vy+vd)*vq'};
end
if isempty(m.known),m.known=cell(0,1);end
parse=@(s)readPoly(s,m.names,m.x);
parseList=@(list)cellfun(parse,list(:),'UniformOutput',false);
m.pre=parseList(c.pre_le);
m.K=parseList(m.known);
m.guard=parse(c.loop_le{1});
m.post=parseList(c.post_le);
m.next=cell(numel(c.branches),1);m.when=m.next;
for i=1:numel(c.branches)
    m.next{i}=parseList(c.branches(i).next);
    m.when{i}=parseList(c.branches(i).when_le);
    assert(numel(m.next{i})==n);
end
m.powers=basis(numel(m.y),c.file_template.degree);
assert(size(m.powers,1)*numel(m.z)==c.file_template.coefficient_count);
end

function p=readPoly(s,names,x)
% Parse only integers, named variables and polynomial arithmetic. No eval.
n=numel(names);
[found,j]=ismember(s,names);
if found,p=x{j};return;end
if all(isstrprop(s,'digit')) && ~isempty(s)
    p=constant(str2double(s),n);return;
end
level=cumsum((s=='(')-(s==')'));
assert(~isempty(s) && level(end)==0 && all(level>=0));
for ops={'+-','*/','^'}
    i=find(ismember(s,ops{1}) & level==0,1,'last');
    if isempty(i),continue;end
    if i==1
        assert(s(i)=='-');p=scale(readPoly(s(2:end),names,x),-1);return
    end
    a=readPoly(s(1:i-1),names,x);
    b=readPoly(s(i+1:end),names,x);
    switch s(i)
        case '+',p=add(a,b);
        case '-',p=add(a,scale(b,-1));
        case '*',p=mul(a,b);
        case '/',assert(size(b,1)==1 && ~any(b(1,1:n)));p=scale(a,1/b(end));
        case '^'
            assert(size(b,1)==1 && ~any(b(1,1:n)) && b(end)==fix(b(end)) && b(end)>0);
            p=constant(1,n);
            for t=1:b(end),p=mul(p,a);end
    end
    return
end
assert(s(1)=='(' && s(end)==')','Unsupported polynomial token: %s',s);
p=readPoly(s(2:end-1),names,x);
end

function E=basis(n,d)
E=zeros(1,n);
last=1;
for deg=1:d
    prev=E(last:end,:); last=size(E,1)+1;
    E=[E;unique(repmat(prev,n,1)+repelem(eye(n),size(prev,1),1),'rows','stable')]; %#ok<AGROW>
end
end

function out=evaluateBasis(x,E)
out=cell(size(E,1),1);
for i=1:size(E,1)
    p=constant(1,size(x{1},2)-1);
    for j=find(E(i,:))
        for r=1:E(i,j),p=mul(p,x{j});end
    end
    out{i}=p;
end
end

function p=constant(v,n)
p=[zeros(1,n),v];if v==0,p=zeros(0,n+1);end
end

function a=scale(a,c)
if c==0,a=a([],:);else,a(:,end)=a(:,end)*c;end
end

function p=combine(p)
if size(p,1)<2,return;end
[e,~,j]=unique(p(:,1:end-1),'rows');
v=accumarray(j,p(:,end));
p=flipud([e,v]);p(abs(p(:,end))<1e-12,:)=[];
end

function p=add(a,b)
p=combine([a;b]);
end

function p=mul(a,b)
if isempty(a) || isempty(b),p=a([],:);return;end
s=size(a,1);t=size(b,1);
u=repelem(a,t,1);v=repmat(b,s,1);
p=combine([u(:,1:end-1)+v(:,1:end-1),u(:,end).*v(:,end)]);
end

function [E,C]=collect(polys)
T=vertcat(polys{:});
[E,~,r]=unique(T(:,1:end-1),'rows');
len=cellfun(@(p)size(p,1),polys);
c=repelem((1:numel(polys))',len);
C=sparse(r,c,T(:,end),size(E,1),numel(polys));
end

function G=ideal(ps)
% Lexicographic Buchberger reduction for paired opposite inequalities.
% Ignoring other inequalities here gives sufficient identity constraints.
G={};
for i=1:numel(ps)
    p=ps{i};if isempty(p),continue;end
    if ~any(cellfun(@(q)isequal(q,scale(p,-1)),ps(1:i-1))),continue;end
    p=reduceOne(p,G);
    if ~isempty(p),G{end+1}=scale(p,1/p(1,end));end %#ok<AGROW>
end
i=2;
while i<=numel(G)
    for j=1:i-1
        a=G{i};b=G{j};u=a(1,1:end-1);v=b(1,1:end-1);
        if ~any(u.*v),continue;end
        w=max(u,v);
        S=add(mul(a,[w-u,1]),mul(b,[w-v,-1]));
        p=reduceOne(S,G);
        if ~isempty(p),G{end+1}=scale(p,1/p(1,end));end %#ok<AGROW>
    end
    i=i+1;
end
end

function p=reduceOne(p,G)
if isempty(G),return;end
tail=p([],:);
while ~isempty(p)
    used=false;
    for j=1:numel(G)
        divisor=G{j};
        diff=p(1,1:end-1)-divisor(1,1:end-1);
        if any(diff<0),continue;end
        % Cancel the leading term explicitly to avoid round-off loops.
        p=add(p(2:end,:),mul(divisor(2:end,:),[diff,-p(1,end)]));
        used=true;break;
    end
    if ~used,tail=[tail;p(1,:)];p(1,:)=[];end %#ok<AGROW>
end
p=tail;
end

function V=reduceAll(V,G)
if isempty(G),return;end
for i=1:numel(V),V{i}=reduceOne(V{i},G);end
end

