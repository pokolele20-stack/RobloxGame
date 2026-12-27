# act.py [способ] [горка] [к/с,...]: считает сцену без облака и меряет
import sys,json,subprocess; sys.path.insert(0,'out')
from lab import *
R0=''
exec(open(R0+'out/tempo.py').read())
BD=json.load(open(R0+'out/bodies.json'))
CUR=['block','block']
def run(way='over',hill=1,fps='30',old='block',new='block'):
    CUR[:]=[old,new]
    def sk(n):
        import numpy as np
        o=[]
        for k,(b,c,z) in BD[n]['j'].items():
            B=np.array(b[3:]).reshape(3,3); C=np.array(c[3:]).reshape(3,3); p=B@np.array(c[:3]); o.append(f'{k} = {{ '+', '.join(f'{x:.5f}' for x in b[:3]+list(p)+z)+' }')
        return '{ '+', '.join(o)+' }'
    s=open(R0+'tools/test/swapact.luau').read().replace('__OLD',sk(old),1) if 0 else open(R0+'tools/test/swapact.luau').read().replace('man(__OLD)','man('+sk(old)+')').replace('man(__NEW)','man('+sk(new)+')').replace('__HILL',str(hill)).replace('__WAY',f'"{way}"').replace('__FPS',fps).replace('__KO',f'{KO:.4f}').replace('__KN',f'{KN:.4f}')
    open(R0+'out/swapact_run.luau','w').write(s)
    subprocess.run(['python3','tools/test/bundle.py','out/swapact_run.luau'],cwd=R0,check=True)
    r=subprocess.run(['/root/lt/luau','out/test.luau'],cwd=R0,capture_output=True,text=True)
    if r.returncode or not r.stdout.startswith('{'): print(r.stdout[-1500:],r.stderr[-1500:]); sys.exit(1)
    return [json.loads(l) for l in r.stdout.splitlines()]
PART={k:v[3] for k,v in D['joints'].items()}
SZ={k:np.array(D['parts'][PART[k]]) for k in PART}
R6P={'Root':'RootJoint'}
def sz(n):
    j=BD[n]['j']; return {k:np.array(j[k if k in j else 'RootJoint'][2]) for k in PART if k in j or (k=='Root' and 'RootJoint' in j)}
