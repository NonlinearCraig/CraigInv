"""Prepare the upstream Mask algorithm with a timer, a time limit and numeric logging."""
from pathlib import Path
from hashlib import sha256
import json,sys,zipfile
root=Path(__file__).resolve().parent
commit='ae724b11a7d4365b8e7de4831d9da0763fd6985e'
algosha='1b1fca90bbb2497ba8de773ba48440d8e29c1ecbed7ca048b539431a69340645'
inputsha='2d6268570b5dfbec66fb39706b5269e5a5a5a4ac968de77696492a7da29fb4fb'
data=(root/'source-18.json').read_bytes()
if sha256(data).hexdigest()!=inputsha:raise ValueError('Input declarations changed')
cases=json.loads(data)['cases']
if len(cases)!=18:raise ValueError('Expected 18 problems')
src=Path(sys.argv[1])
if src.is_file():
    z=zipfile.ZipFile(src)
    prefixes=[n[:-len('algo_mask.m')] for n in z.namelist() if n.endswith('/algo_mask.m') or n=='algo_mask.m']
    if len(prefixes)!=1:raise ValueError('Pass a zip with one upstream algo_mask.m')
    def read(n):return z.read(prefixes[0]+n)
else:
    def read(n):return (src/n).read_bytes()
def checked(n,digest):
    blob=read(n)
    if sha256(blob).hexdigest()!=digest:raise ValueError('Wrong file contents: '+n)
    return blob
algo=checked('algo_mask.m',algosha).decode('utf8')
files={'ex_'+v['id']+'.m':checked('benchmarks/masked/ex_'+v['id']+'.m',v['sha256']) for v in cases}
def sub(a,b):
    global algo
    if algo.count(a)!=1:raise ValueError(a)
    algo=algo.replace(a,b)
sub('\ntic;\n','\nmaskClock=tic;\n')
sub('diagnostics =  solvesdp(constraints, 0, options, sdp_var);','''remaining=600-toc(maskClock);
if remaining <= 0, error('Mask:Timeout','Model construction exceeded 600 seconds'); end
options.mosek.MSK_DPAR_OPTIMIZER_MAX_TIME=remaining;
diagnostics =  solvesdp(constraints, 0, options, sdp_var);''')
sub('elapsedTime = toc;','''elapsedTime = toc(maskClock);
capture_mask(benchmark,elapsedTime,diagnostics,coef,inv_deg,sdeg);''')
out=Path(sys.argv[2]).resolve()
out.mkdir(parents=True,exist_ok=False)
(out/'results/mask').mkdir(parents=True)
(out/'inputs').mkdir()
for k,b in files.items():(out/'inputs'/k).write_bytes(b)
(out/'algo_mask.m').write_bytes(algo.encode('utf8'))
print('Checked 18 input hashes and algo_mask.m. Prepared',out)
