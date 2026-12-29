import json
rows=json.load(open('bodies.json'))
print('return {'+','.join('{%r,%r,%.2f,%.2f,%.2f,%.2f,%.2f}'%(r['s'],r['role'],r['front'],r['back'],r['tail'],r['wide'],r['h']) for r in rows)+'}')
