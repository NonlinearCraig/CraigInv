"""Summarize the Mask run. All times are seconds before rounding."""
import csv, json, io, sys
from pathlib import Path
from decimal import Decimal
from decode import check, digest, load_run, root

def read(path):
    return json.loads(path.read_text('utf8'),parse_float=Decimal)

def results(folder):
    cands=load_run(folder)
    file=folder/'candidates.json'
    check(cands==read(file),'Candidate file differs from the official output')
    verify=read(folder/'verification.json')
    check(verify['candidatesSHA256']==digest(file) and verify['verifierSHA256']==digest(root/'VerifyMask.wls'),'Verification hash mismatch')
    check(verify['inputSHA256']==cands['inputSHA256'],'Wrong benchmark declarations')
    cases=read(root/'source-18.json')['cases']
    check(len(verify['results'])==len(cases)==18,'Incomplete results')
    rows=[]
    for c,item,v in zip(cases,cands['results'],verify['results']):
        key=c['id']
        check(key==item['id']==v['id'],key)
        log=read(folder/(key+'.json'))
        solve=Decimal(log['synthesisSeconds'])
        total=validation=None
        if item['status']=='candidate':
            checks=v['checks']
            tests=[checks['init'],*checks['steps'],checks['exit']]
            check(len(tests)==len(c['branches'])+2==v['primaryCount'] and set(tests)<={'sat','unsat'},key)
            state='solved' if set(tests)=={'unsat'} else 'INC'
            check(v['status']==state and v['verified']==(state=='solved'),key)
            check(v['knownLE']==c['file_template']['known_le'],key)
            validation=Decimal(v['verificationSeconds'])
            total=solve+validation
        else:
            check(item['status']==v['status'] and not v['verified'],key)
            state='TO' if item['status']=='timeout' else ('NS' if c['paper_mask']=='NS' else 'NF')
        rows.append([key,c['project_id'],state,solve,validation,total,log.get('problem'),v['primaryCount']])
    check(sum(r[-1] for r in rows)==verify['primaryCount'],'Wrong query count')
    return rows

def as_csv(rows):
    out=io.StringIO()
    csv.writer(out,lineterminator='\n').writerows([['id','paper_label','status','synthesis_s','verification_s','total_s','yalmip_problem','queries'],*rows])
    return out.getvalue().encode('utf8')

if __name__=='__main__':
    folder=Path(sys.argv[1]) if len(sys.argv)>1 else root/'evidence'
    rows=results(folder)
    dst=folder/'mask-summary.csv'
    if dst.exists():check(dst.read_bytes()==as_csv(rows),'Saved summary differs')
    else:dst.write_bytes(as_csv(rows))
    print('Mask, 18 cases:',{k:sum(r[2]==k for r in rows) for k in sorted({r[2] for r in rows})})
