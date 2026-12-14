"""Check saved initial-candidate failures using exact fractions and the Wolfram log."""
from pathlib import Path
from fractions import Fraction as Q
import json, re, math
here = Path(__file__).resolve().parent
repo = here.parents[1]
root = repo / 'ablation/benchmark1/CraigInv'
evidence = json.loads((here / 'initial-counterexamples.json').read_text('utf8'))
check = json.loads((repo / 'matlab/Benchmark2/evidence/ablation/verification.json').read_text('utf8'))
bad2 = [r['id'] for r in check['results'] if 'sat' in r['audit']['initialSteps']]
if len(bad2) != 14 or bad2 != evidence['bench2']:
    raise ValueError('Unexpected Benchmark 2 failures')
# Direct transcription of domains, guards and assignments from the archived verification notebook.
cav=lambda x,y:(-1+x*x+y,1+y+y*(-1+x*x+y))
items={
'basin':(50,3,(0,0), lambda x,y: (x+Q('0.1')*(-Q('.42')*x-Q('2.3')*x*x-x**3-Q('1.05')*y-Q('.5')*x*y),y+Q('.1')*(Q('1.98')*x+x*y))),
'bound':(50,2,(0,0),lambda x,y:(Q('.5')*x*x+Q('.4')*y*y,-Q('.6')*x*x+Q('.3')*y*y)),
'bound2':(50,1,(0,0),lambda x,y:(Q('.5')*x**3+Q('.4')*y*y,-Q('.6')*x*x+Q('.3')*y*y)),
'cav13_1':(None,3,(0,0),cav),'cav13_2':(None,3,(0,0),cav),
'contrived':(50,4,(0,3),lambda x,y:(x+Q('.1')*(-x+y),Q('.9')*y)),
'deter':(10,4,(2,4),lambda x,y:(x+Q('.1')*y,y+Q('.1')*(-x+(1-x*x)*y))),
'lyapunov':(5,9,(0,0,0),lambda x,y,z:(x-Q('.1')*y,y-Q('.1')*z,z+Q('.1')*(-x+x**3-2*y-z))),
'motivate':(10,2,(3,0,3),lambda x,y,z:(x+Q('.1')*(2*x+y),y+Q('.1')*(x+9*y+Q('.5')*z),z+Q('.1')*(2*y+16*z))),
'transcend':(50,3,(0,2),lambda x,y:(Q('.9')*x,y-Q('.1')*(1+x)*y)),
'unicycle':(50,None,(0,0),lambda x,y:(x+Q('.01')*(1-(Q('1.0178')+Q('1.8721')*x-Q('.0253')*y)*y),Q('.01')*x*(Q('1.0178')+Q('1.8721')*x-Q('.0253')*y)+y)),
}
def poly(s):
 terms=[]
 for m in re.findall(r'[+-]?[^+-]+',s):
  q,*f=m.split('*');terms.append((Q(q),[int(factor[1])-1 for factor in f for k in range(2 if factor.endswith('^2') else 1)]))
 return lambda X:sum(q*math.prod(X[i] for i in idx) for q,idx in terms)

if len(evidence['bench1']) != 11 or {row[0] for row in evidence['bench1']} != set(items):
    raise ValueError('Unexpected Benchmark 1 failures')
for name, point, image, h0, h1 in evidence['bench1']:
    bound, radius_squared, center, step = items[name]
    log = (root / 'results' / (name + '.txt')).read_text('utf8')
    h = poly(re.search(r'hx=(.*)',log)[1])
    x = tuple(map(Q,point.split(',')))
    y = step(*x)
    if bound and max(map(abs,x+y)) > bound:
        raise ValueError('Out of domain: ' + name)
    if radius_squared and sum((a-b)**2 for a,b in zip(x,center)) > radius_squared:
        raise ValueError('Guard fails: ' + name)
    if y != tuple(map(Q,image.split(','))) or h(x) != Q(h0) or h(y) != Q(h1) or not (h(x)>=0>h(y)):
        raise ValueError('Invalid witness: ' + name)
print('Verified 11 exact Benchmark 1 witnesses and matched 14 Benchmark 2 branching failures to the Wolfram log.')
