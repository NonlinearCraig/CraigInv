"""Parse the official Mask text output as exact integers, fractions and monomials."""
import ast, json, math, re, sys
from fractions import Fraction
from pathlib import Path
from hashlib import sha256

root=Path(__file__).resolve().parent
pin='2d6268570b5dfbec66fb39706b5269e5a5a5a4ac968de77696492a7da29fb4fb'
def check(test,why):
    if not test:raise ValueError(why)
def digest(path):return sha256(path.read_bytes()).hexdigest()
def read(path):return json.loads(path.read_text('utf8'))
def fraction(e):
    if isinstance(e,ast.Constant) and type(e.value)==int:return Fraction(e.value)
    if isinstance(e,ast.UnaryOp) and isinstance(e.op,ast.USub):return -fraction(e.operand)
    if isinstance(e,ast.BinOp):
        a,b=fraction(e.left),fraction(e.right)
        if isinstance(e.op,ast.Add):return a+b
        if isinstance(e.op,ast.Sub):return a-b
        if isinstance(e.op,ast.Div):return a/b
    raise ValueError('Expected an integer or continued fraction')
def exponents(m,y):
    powers=[0]*len(y)
    if m!='1':
        for t in m.split('*'):
            name,_,d=t.partition('^')
            powers[y.index(name)]+=int(d or 1)
    return tuple(powers)
def parse(c,record,txt):
    tmpl=c['file_template']
    y,z,d=tmpl['y'],tmpl['z'],tmpl['degree']
    size=math.comb(len(y)+d,d)
    check(len(txt)==2*len(z)+2 and txt[0]=='success','Unexpected stock file layout')
    vals=record['rawCoefficients']
    check(len(vals)==size and tmpl['coefficient_count']==size*len(z),'Shape mismatch')
    columns=[]
    for j,name in enumerate(z):
        check(txt[2+2*j]==name,'Wrong variable label')
        pairs=txt[3+2*j].strip().split('\t')
        check(len(pairs)==2*size,'Truncated coefficient stream')
        col={}
        for i,(value,m) in enumerate(zip(pairs[::2],pairs[1::2])):
            power=exponents(m,y)
            check(power not in col and min(power)>=0 and sum(power)<=d,'Invalid monomial')
            q=fraction(ast.parse(value.strip(),mode='eval').body)
            raw=vals[i] if len(z)==1 else vals[i][j]
            check(abs(float(q)-raw)<=1.00001e-5,'Unexpected change in rational conversion')
            col[power]=q
        columns.append(col)
    return [list(e)+[col[e].numerator for col in columns]+[col[e].denominator for col in columns] for e in columns[0]]
def load_run(folder):
    db=read(root/'source-18.json')['cases']
    meta=read(folder/'run.json')
    check(meta['inputSHA256']==digest(root/'source-18.json')==pin,'Bad benchmark input')
    check(meta['budget']==600 and meta['cases']==[v['id'] for v in db] and len(db)==18,'Wrong profile')
    check(meta['upstream']=='ae724b11a7d4365b8e7de4831d9da0763fd6985e','Wrong revision')
    check(meta['algorithmSHA256']=='05b2621add3714110360fd6b925f743bb8874549f519cc1c1c6ec589b80dd433','Instrumentation mismatch')
    for field,src in [('driverSHA256','run_mask18.m'),('hookSHA256','capture_mask.m'),('prepareSHA256','prepare.py')]:
        check(meta[field]==digest(root/src),'Driver changed: '+src)
    records=[]
    for c in db:
        n=c['id']
        log=folder/(n+'.json')
        rpt=read(log)
        check(rpt['id']==n and rpt['synthesisSeconds']>=0,n)
        state=rpt['status']
        check(state in ['candidate','no_candidate','timeout'],'Review implementation error for '+n)
        row=dict(id=n,sourceSHA256=c['sha256'],logSHA256=digest(log),status=state)
        if state!='timeout':
            path=folder/'mask'/(n+'.txt')
            txt=path.read_text('utf8').splitlines()
            check(abs(float(txt[1])-rpt['synthesisSeconds'])<0.005001 and rpt['synthesisSeconds']<600,n)
            check(rpt['degree']==c['file_template']['degree'] and rpt['coefficientCount']==c['file_template']['coefficient_count'],n)
            check((rpt['problem']==0)==(state=='candidate') and txt[0]==('success' if state=='candidate' else 'fail'),n)
            row['stockSHA256']=digest(path)
            if state=='candidate':row['polynomials']=parse(c,rpt,txt)
        records.append(row)
    return dict(inputSHA256=pin,runSHA256=digest(folder/'run.json'),decoderSHA256=digest(root/'decode.py'),results=records)
if __name__=='__main__':
    folder=Path(sys.argv[1]) if len(sys.argv)>1 else root/'evidence'
    result=load_run(folder)
    dst=folder/'candidates.json'
    if dst.exists():
        check(read(dst)==result,'Saved candidates differ')
    else:
        dst.write_bytes((json.dumps(result,indent=2)+'\n').encode('utf8'))
    print('18 records checked,',sum(r['status']=='candidate' for r in result['results']),'candidate files decoded.')
