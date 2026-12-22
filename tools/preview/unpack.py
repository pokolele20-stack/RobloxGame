import ast, sys
line = open(sys.argv[1], encoding='utf-8').read()
head = line.split('\n')[0]
if not head.startswith('COMPLETE'): print(line[:1800]); sys.exit(1)
rest = line[len(head):].strip()
if rest: print(rest[:1500])
open(sys.argv[2], 'w').write(ast.literal_eval(head[len('COMPLETE '):head.rindex(' None')])['results'][0])
