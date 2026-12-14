function capture_mask(id,elapsed,diagnostics,coef,degree,sosDegree)
% Save solver diagnostics before the stock text writer formats the result.
row.id=char(id);
row.synthesisSeconds=elapsed;
row.solverSeconds=diagnostics.solvertime;
row.modelSeconds=diagnostics.yalmiptime;
row.problem=diagnostics.problem;
row.solverInfo=diagnostics.info;
row.degree=degree;
row.sosDegree=sosDegree;
row.coefficientCount=numel(coef);
row.status='no_candidate';
if elapsed>=600 || diagnostics.problem==3 && contains(lower(diagnostics.info),'time')
    row.status='timeout';
elseif diagnostics.problem==0
    row.status='candidate';
    row.rawCoefficients=full(double(coef));
    if ~all(isfinite(row.rawCoefficients(:))),row.status='nonfinite';end
end
fid=fopen(fullfile('results',[char(id) '.json']),'w','n','UTF-8');
assert(fid>=0);
clean=onCleanup(@() fclose(fid));
fprintf(fid,'%s\n',jsonencode(row,'PrettyPrint',true));
end
