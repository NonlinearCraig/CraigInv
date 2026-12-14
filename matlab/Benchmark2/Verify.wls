(* wolframscript -file Verify.wls run-directory [output-file]
   Standalone checker. No synthesis module is loaded. Only the pinned
   source declarations are parsed, never code from the MATLAB log. *)
root=DirectoryName[ExpandFileName[$InputFileName]];
args=Rest[$ScriptCommandLine];
stop[msg_]:=(Print["ERROR ",msg];Exit[2]);
need[cond_,msg_]:=If[!TrueQ[cond],stop[msg]];
need[1<=Length[args]<=2,"Expected run directory and optional output file"];
dir=ExpandFileName[First[args]];
dst=If[Length[args]==2,ExpandFileName[Last[args]],FileNameJoin[{dir,"verification.json"}]];
need[!FileExistsQ[dst],"Use a fresh destination for verification"];
file=FileNameJoin[{dir,"candidates.json"}];
local[f_]:=FileNameJoin[{root,f}];
digest[f_]:=FileHash[f,"SHA256","HexString"];
pin="2d6268570b5dfbec66fb39706b5269e5a5a5a4ac968de77696492a7da29fb4fb";
need[digest[local["source-18.json"]]===pin,"Input file changed"];
db=Import[local["source-18.json"],"RawJSON"]["cases"];
log=Import[file,"RawJSON"];
need[AssociationQ[log] && log["inputSHA256"]===pin,"Wrong input hash"];
need[log["driverSHA256"]===digest[local["run_benchmark.m"]] &&
     log["solverSHA256"]===digest[local["craig_solve.m"]],"MATLAB source hash mismatch"];
need[{log["depth"],log["iterationCap"],log["synthesisBudget"]}==={0,8,600},"Wrong run profile"];
rows=log["results"];
need[Length[rows]===18 && Lookup[db,"id"]===Lookup[rows,"id"],"Missing, duplicate or reordered cases"];
sym[s_]:=Symbol["BenchState`"<>s];
parse[s_]:=Block[{$Context="BenchState`",$ContextPath={"System`"}},Expand[ToExpression[s,InputForm]]];
le[ss_]:=And@@((parse[#]<=0&)/@ss);
show[q_]:=StringReplace[ToString[q,InputForm],"BenchState`"->""];
check[formula_,state_]:=Module[{ans},
 ans=TimeConstrained[Quiet[Resolve[Exists[state,formula],Reals]],15,$Aborted];
 Which[ans===False,"unsat",ans===True,"sat",True,"unknown"]];
(* Each numeric row is [exponents of y, numerators for z, denominators for z]. *)
unpack[rows_,y_,z_,degree_]:=Module[{n=Length[y],h=Length[z],powers,num,den,mon},
 need[MatrixQ[rows,IntegerQ] && Dimensions[rows]==={Binomial[n+degree,degree],n+2 h},"Invalid coefficient array"];
 powers=rows[[All,1;;n]];
 need[DuplicateFreeQ[powers] && Min[powers]>=0 && Max[Total/@powers]<=degree,"Invalid basis"];
 num=rows[[All,n+1;;n+h]];den=rows[[All,n+h+1;;n+2 h]];
 need[Min[den]>0,"Invalid denominator"];
 mon=(Times@@MapThread[Power,{y,#}]&)/@powers;
 Expand[mon.(num/den)]];
checkCase[c_,r_]:=Module[{id=c["id"],x,tm,y,z,d,ks,known,pre,guard,post,branches,step,when,
    fit,init,graph,initial,main,secs,more,ok,first,validInitial,extraSeconds,eqs},
 need[c["sha256"]===r["sourceSHA256"],id<>" source mismatch"];
 If[r["status"]=!="candidate",Return[<|"id"->id,"verified"->False,"status"->r["status"]|>]];
 tm=c["file_template"];y=tm["y"];z=tm["z"];ks=tm["known_le"];d=tm["degree"];
 If[id==="sqrt",{y,z}={z,y}];
 If[id==="wensley",ks={"-vp","-vq","-ve","-vd","vy*vq-vp","vp-(vy+vd)*vq"}];
 need[{y,z,ks,d}==={r["y"],r["z"],r["sideConditions"],r["degree"]},id<>" template mismatch"];
 need[IntegerQ[r["iterations"]] && 0<=r["iterations"]<=8 && r["iterations"]==Length[r["trace"]],id<>" trace"];
 need[r["candidate"]===If[r["iterations"]==0,r["initial"],Last[r["trace"]]["polynomials"]],id<>" trace end"];
 x=sym/@c["state"];y=sym/@y;z=sym/@z;
 branches=c["branches"];need[Length[branches]===r["branches"],id<>" branches"];
 {secs,main}=AbsoluteTiming[
    pre=le[c["pre_le"]];guard=le[c["loop_le"]];post=le[c["post_le"]];known=le[ks];
    step=(Thread[x->(parse/@#["next"])]&)/@branches;
    when=(le[#["when_le"]]&)/@branches;
    fit=unpack[r["candidate"],y,z,d];
    graph=known && And@@Thread[z==fit];
    <|"init"->check[pre && !graph,x],
      "steps"->MapThread[check[graph && guard && #1 && !(graph/.#2),x]&,{when,step}],
      "exit"->check[graph && !guard && !post,x]|>];
 ok=AllTrue[Flatten[Values[main]],#==="unsat"&];
 (* At r=0 A1 remains a diagnostic for the initial candidate only.
    The primary check above still tests all branches on the final candidate. *)
 {extraSeconds,more}=AbsoluteTiming[
    init=unpack[r["initial"],y,z,d];initial=known && And@@Thread[z==init];
    first=If[r["iterations"]==0,main["steps"],
      MapThread[check[initial && guard && #1 && !(initial/.#2),x]&,{when,step}]];
    <|"preSatisfiable"->check[pre,x],"A0"->check[pre && !initial,x],
      "A1"->MapThread[check[pre && guard && #1 && !(initial/.#2),x]&,{when,step}],
      "initialExit"->check[initial && !guard && !post,x],
      "initialSteps"->first,
      "closedExit"->check[graph && parse[First[c["loop_le"]]]>=0 && !post,x]|>];
 validInitial=more["preSatisfiable"]==="sat" &&
    AllTrue[Flatten[Lookup[more,{"A0","initialExit","closedExit"}]],#==="unsat"&];
 eqs[values_]:=AssociationThread[SymbolName/@z,show/@values];
 Print[id,"  ",If[ok,"verified","FAILED"],"  ",eqs[fit]];
 <|"id"->id,"verified"->ok,"iterations"->r["iterations"],
   "checks"->main,"primaryCount"->Length[branches]+2,"verificationSeconds"->secs,
   "audit"->more,"auditPassed"->validInitial,"auditSeconds"->extraSeconds,
   "initialAlreadyInductive"->AllTrue[first,#==="unsat"&],
   "knownLE"->ks,"initial"->eqs[init],"candidate"->eqs[fit]|>];
results=MapThread[checkCase,{db,rows}];
count=Count[Lookup[results,"verified"],True];
nChecks=Total[Lookup[Select[results,TrueQ[#["verified"]]&],"primaryCount",0]];
passed=count==18 && nChecks==89 && AllTrue[results,TrueQ[#["auditPassed"]]&];
out=<|"depth"->0,"synthesisBudget"->600,"iterationCap"->8,"wolfram"->$Version,"inputSHA256"->pin,"matlabLogSHA256"->digest[file],
      "verifierSHA256"->digest[$InputFileName],"verifiedCount"->count,
      "primaryCountOnVerified"->nChecks,"allPassed"->passed,"results"->results|>;
need[Export[dst,out,"RawJSON"]=!=$Failed,"Write failure"];
Print["Exact verification over reals: ",count,"/18, ",nChecks," primary checks on verified cases. Audit: ",passed];
(* Exit 1 is a completed verification with at least one unsuccessful case. *)
Exit[If[passed,0,1]];
