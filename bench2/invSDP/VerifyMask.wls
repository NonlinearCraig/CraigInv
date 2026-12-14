(* Independent verification of the exact polynomials printed by invSDP Mask. *)
root=DirectoryName[ExpandFileName[$InputFileName]];
args=Rest[$ScriptCommandLine];
stop[msg_]:=(Print["ERROR ",msg];Exit[2]);
need[cond_,msg_]:=If[!TrueQ[cond],stop[msg]];
need[1<=Length[args]<=2,"Usage: VerifyMask.wls evidence-directory [output-file]"];
dir=ExpandFileName[First[args]];
dst=If[Length[args]==2,ExpandFileName[Last[args]],FileNameJoin[{dir,"verification.json"}]];
need[!FileExistsQ[dst],"Use a new output filename"];
file=FileNameJoin[{dir,"candidates.json"}];
local[f_]:=FileNameJoin[{root,f}];
digest[f_]:=FileHash[f,"SHA256","HexString"];
pin="2d6268570b5dfbec66fb39706b5269e5a5a5a4ac968de77696492a7da29fb4fb";
need[digest[local["source-18.json"]]===pin,"Input file changed"];
db=Import[local["source-18.json"],"RawJSON"]["cases"];
log=Import[file,"RawJSON"];
need[log["inputSHA256"]===pin && log["decoderSHA256"]===digest[local["decode.py"]],"Wrong inputs"];
rows=log["results"];
need[Length[rows]===18 && Lookup[db,"id"]===Lookup[rows,"id"],"Missing or reordered cases"];
sym[s_]:=Symbol["BenchState`"<>s];
parse[s_]:=Block[{$Context="BenchState`",$ContextPath={"System`"}},Expand[ToExpression[s,InputForm]]];
le[ss_]:=And@@((parse[#]<=0&)/@ss);
show[q_]:=StringReplace[ToString[q,InputForm],"BenchState`"->""];
check[formula_,state_]:=Module[{ans},
 ans=TimeConstrained[Quiet[Resolve[Exists[state,formula],Reals]],15,$Aborted];
 Which[ans===False,"unsat",ans===True,"sat",True,"unknown"]];
unpack[rows_,y_,z_,degree_]:=Module[{n=Length[y],h=Length[z],powers,num,den,mon},
 need[MatrixQ[rows,IntegerQ] && Dimensions[rows]==={Binomial[n+degree,degree],n+2 h},"Invalid coefficient array"];
 powers=rows[[All,1;;n]];
 need[DuplicateFreeQ[powers] && Min[powers]>=0 && Max[Total/@powers]<=degree,"Invalid basis"];
 num=rows[[All,n+1;;n+h]];den=rows[[All,n+h+1;;n+2 h]];
 need[Min[den]>0,"Invalid denominator"];
 mon=(Times@@MapThread[Power,{y,#}]&)/@powers;
 Expand[mon.(num/den)]];
checkCase[c_,r_]:=Module[{id=c["id"],x,tm,y,z,d,ks,known,pre,guard,post,branches,step,when,
 fit,graph,main,secs,queries,status,eqs,issues,witnesses},
 need[c["sha256"]===r["sourceSHA256"] && r["logSHA256"]===digest[FileNameJoin[{dir,id<>".json"}]],id<>" source mismatch"];
 If[r["status"]=!="candidate",Return[<|"id"->id,"status"->r["status"],"verified"->False,"primaryCount"->0|>]];
 need[r["stockSHA256"]===digest[FileNameJoin[{dir,"mask",id<>".txt"}]],id<>" text output mismatch"];
 tm=c["file_template"];y=tm["y"];z=tm["z"];ks=tm["known_le"];d=tm["degree"];
 x=sym/@c["state"];y=sym/@y;z=sym/@z;branches=c["branches"];
 {secs,main}=AbsoluteTiming[
    pre=le[c["pre_le"]];guard=le[c["loop_le"]];post=le[c["post_le"]];known=le[ks];
    step=(Thread[x->(parse/@#["next"])]&)/@branches;
    when=(le[#["when_le"]]&)/@branches;
    fit=unpack[r["polynomials"],y,z,d];
    graph=known && And@@Thread[z==fit];
    <|"init"->check[pre && !graph,x],
      "steps"->MapThread[check[graph && guard && #1 && !(graph/.#2),x]&,{when,step}],
      "exit"->check[graph && !guard && !post,x]|>];
 queries=Flatten[Values[main]];
 status=Which[AllTrue[queries,#==="unsat"&],"solved",MemberQ[queries,"sat"],"INC",True,"unknown"];
 issues=Join[{pre && !graph},MapThread[graph && guard && #1 && !(graph/.#2)&,{when,step}],{graph && !guard && !post}];
 witnesses=Map[Function[i,<|"queryIndex"->i,"witness"->show[TimeConstrained[FindInstance[issues[[i]],x,Reals],15,$Aborted]]|>],Flatten[Position[queries,"sat"]]];
 eqs=AssociationThread[SymbolName/@z,show/@fit];
 Print[id," ",status," ",eqs];
 <|"id"->id,"status"->status,"verified"->(status==="solved"),"checks"->main,"primaryCount"->Length[queries],
   "verificationSeconds"->secs,"knownLE"->ks,"candidate"->eqs,"counterexamples"->witnesses|>];
results=MapThread[checkCase,{db,rows}];
out=<|"wolfram"->$Version,"inputSHA256"->pin,"candidatesSHA256"->digest[file],
 "verifierSHA256"->digest[$InputFileName],"counts"->Counts[Lookup[results,"status"]],
 "primaryCount"->Total[Lookup[results,"primaryCount"]],"results"->results|>;
need[Export[dst,out,"RawJSON"]=!=$Failed,"Write failure"];
Print[out["counts"]," checks=",out["primaryCount"]];
Exit[If[MemberQ[Lookup[results,"status"],"unknown"],1,0]];
