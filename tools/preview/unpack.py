import ast, base64, json, subprocess, sys
line = open(sys.argv[1], encoding='utf-8').read()
head = line.split('\n')[0]
if not head.startswith('COMPLETE'): print(line[:1800]); sys.exit(1)
rest = line[len(head):].strip()
if rest: print(rest[:1500])
out = ast.literal_eval(head[len('COMPLETE '):head.rindex(' None')])['results'][0]
if out[0] == 'Z':  # head.luau, zipped()
    raw = subprocess.run(['node', '-e', "const z=require('zlib'),c=[];process.stdin.on('data',d=>c.push(d)).on('end',()=>process.stdout.write(z.zstdDecompressSync(Buffer.concat(c))))"], input=base64.b64decode(out[1:]), stdout=subprocess.PIPE, check=True).stdout
    d = json.loads(raw)
    for s in d['shots']: s['parts'] = [d['pool'][i - 1] for i in s['parts']]
    out = json.dumps(d['shots'], ensure_ascii=False, separators=(',', ':'))
open(sys.argv[2], 'w').write(out)
