(* The notebook represents the outer guard and each branch predicate by
   polynomials <= 0. All assignments in a transition are simultaneous. *)
ClearAll[verifyResult, checkCandidate];
checkCandidate[pre_, inv_, guard_, branches_, post_, updates_, vars_, domain_] :=
 Module[{g = Flatten[{guard}], conditions, queries, answers, verdict},
  If[Length[g] != 1 || !ListQ[branches] || Length[branches] == 0 ||
      Length[branches] != Length[updates] ||
      !AllTrue[updates, ListQ[#] && Length[#] == Length[vars] &],
    Return[<|"status" -> "Invalid guard or transition dimensions"|>]];
  conditions = (And @@ Thread[Flatten[{#}] <= 0] &) /@ branches;
  queries = Join[{domain && pre && !inv},
    MapThread[Function[{cond, step},
      domain && inv && First[g] <= 0 && cond &&
        !(inv /. Thread[vars -> step])], {conditions, updates}],
    {domain && inv && First[g] > 0 && !post}];
  answers = (TimeConstrained[FindInstance[#, vars, Reals], 15, $Aborted] &) /@ queries;
  verdict = Which[
    AnyTrue[answers, MatchQ[#, {{__Rule}}] &], "Counterexample",
    !AllTrue[answers, # === {} &], "Inconclusive",
    !FreeQ[{pre, inv, guard, branches, post, updates, domain}, _Real], "Inexact input",
    TrueQ[post], "Inductive on domain (trivial post)",
    True, "Verified on domain"];
  <|"status" -> verdict, "initiation" -> First[answers],
    "steps" -> Rest[Most[answers]], "exit" -> Last[answers]|>
 ];
verifyResult[args___] := Module[{report = checkCandidate[args]},
  Print[report]; report["status"]
];
