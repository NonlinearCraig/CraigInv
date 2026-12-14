ClearAll["Global`*"];
ge[ps_] := And @@ (GreaterEqual[#,0]& /@ ps);
le[ps_] := And @@ (LessEqual[#,0]& /@ ps);
test[x_,f_] := Module[{v=TimeConstrained[Resolve[Exists[x,f],Reals],80,$Aborted]},
 Which[TrueQ[v===False],"unsat",TrueQ[v===True],"sat",True,"unknown"]];
audit[n_,x_,pre_,dom_,guard_,neg_,update_,h_] := Module[{p=ge[pre],d=ge[dom],g=ge[guard],post=le[neg],inv=h>=0,rules,tests},
 rules=Thread[x->update];
 tests={p && !inv,inv && g && !(inv/.rules), inv && !g && !post};
 Print["box witness ",{h,g,d,update}/.Thread[x->{3,0,4}]];
 Print[n," ",test[x,#]& /@ tests];
 If[n==="motivate",
 Do[With[{cut=inv && constraint},
 Print["motivate with ",constraint," ",test[x,#]&/@{p&&!cut,cut&&g&&!(cut/.rules),cut&&!g&&!post}]],{constraint,{-10<=x3<=12 && -10<=x1<=10 && -10<=x2<=10, -12<=x1<=12 && -12<=x2<=12 && -12<=x3<=12}}];
 Print["one-step box guard and post ",test[x, p && (!d || !g || !((d && !g && post)/.rules))]];
 Print["outside witness ",{h,g,post,d}/.Thread[x->{11,11,61}]];
 ];];
audit["motivate",{x1,x2,x3},{-(x1-3)^2 - x2^2 - (x3-3)^2 + (1/4)},{10-x1,10+x1,10+x2,10-x2,10-x3,10+x3},{-(x1-3)^2 - x2^2 - (x3-3)^2 + 2},{-x3 + (1/2)*x2^2 + 1},{(2*x1 + x2)*(1/10)+x1,(x1+9*x2+1/2*x3)*(1/10)+x2,(2*x2+16*x3)*(1/10)+x3},-(62824387553/5000000000)+(27998519649/25000000000)*x1+(365338632931/500000000000)*x2+(244388204273/50000000000)*x3-(37201821063/100000000000)*x1^2-(403983826603/100000000000)*x2^2-(438012621801/50000000000000)*x3^2-(107840249543/500000000000)*x1*x2+(4177757773/25000000000)*x1*x3+(320360581341/1000000000000)*x2*x3];