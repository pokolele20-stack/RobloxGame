# wr.py: json подбора -> SwapMoves.luau
import json,sys,re
R=''
def num(x):
    if isinstance(x,bool): return 'true' if x else 'false'
    s=f'{x:.3f}'.rstrip('0').rstrip('.'); return '0' if s in('-0','') else s
def val(x):
    if isinstance(x,dict) and 'v' in x: return 'V3('+', '.join(num(a) for a in x['v'])+')'
    if isinstance(x,str): return f'"{x}"'
    if isinstance(x,list): return '{ '+', '.join(val(a) for a in x)+' }'
    if isinstance(x,dict): 
        o=[k for k in ('a','b','at','palm','dir','yaw','tip','over','out','step','toe') if k in x]; return '{ '+', '.join(f'{k} = {val(x[k])}' for k in o)+' }'
    return num(x)
HEAD='''--!strict
-- Движения смены мест: что делает каждый на каждой доле секунды. Считает SwapAct. Точки в осях саней (-Z вперёд), руки от плеча и ноги от бедра: x наружу.
-- Задумка написана руками, числа доведены подбором (tools/preview/swapfit): суставы не быстрее нормы, опоры на месте, тела не проходят сквозь сани и друг друга.
local M: { [string]: any } = {}
local V3 = Vector3.new

'''
NOTE={'over':'''-- Стойка на ладонях. Каюр встаёт на сиденье лицом назад, прыгает другу на ладони, перекатывается над ним и садится на задок. Друг ловит его с выпада, поднимает и сходит под ним через спинку на козлы.''','frog':'''-- Чехарда. Друг согнулся на спинке, каюр с разбега кладёт ладони ему на лопатки и перелетает, ноги врозь. Друг ныряет вперёд у него под ногами и ловит поводья.''','flag':'''-- За бортом. Каюр повисает снаружи на вожжах, ноги на краю лавки, хватается за спинку и обходит её по воздуху. Друг прыгает со спинки сальто через пустую лавку.'''}
def role(r):
    r.setdefault('sit',SIT[id(r)]) if id(r) in SIT else None
    o='{\n'
    for k in ('mass','yaw','pitch','roll','lean','twist','side','look','seat','sit'): o+=f'\t\t{k} = {val(r[k])},\n'
    for k in ('LH','RH','LF','RF'):
        l=r[k]; o+=f'\t\t{k} = {{\n\t\t\tfree = {val(l["free"])},\n\t\t\thold = {val(l["hold"])}, turn = {val(l["turn"])},'+(f' mid = {val(l["mid"])},' if l.get('mid') else '')+f'\n\t\t}},\n'
    return o+'\t}'
SIT={}
def write(ms):
    for m in ms.values(): SIT[id(m['old'])]=[[-9,-1],[1.2,9]]; SIT[id(m['new'])]=[[-9,-1],[1.34,9]]
    P=R+'src/client/SwapMoves.luau'; src=open(P).read(); a=src.index('-- Стойка на ладонях.'); b=src.index('-- Те же движения на других санях'); s=''
    for w,m in ms.items():
        ex=''.join(f' {k} = {val(m[k])},' for k in ('let','meet','off','out') if m.get(k) is not None)
        s+=NOTE.get(w,'')+f'\nM.{w} = {{\n\tfrom = {num(m["from"])}, over = {num(m["over"])}, high = {num(m.get("high",1.2))}, far = {num(m.get("far",2.4))},{ex}\n'+(f'\tpalms = {val(m["palms"])},\n' if w!='flag' else '')+f'\told = {role(m["old"])},\n\tnew = {role(m["new"])},\n'+(f'\tback = {val(m["new"]["back"])},\n' if m['new'].get('back') else '')+'}\n\n'
    open(P,'w').write(src[:a]+s+src[b:])
if __name__=='__main__':
    ms={'over':json.load(open(R+'out/cur.json')),'frog':json.load(open(R+'out/opt_frog.json')),'flag':json.load(open(R+'out/opt_flag.json'))}
    ms['over'].update(let=.02,meet=.28,off=.64); ms['frog'].update(let=.02,meet=.28,off=.45); ms['flag'].update(out=True,let=.3,meet=.4,off=.8)
    write(ms)
