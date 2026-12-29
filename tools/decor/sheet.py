# Лист из кадров: python3 -I tools/decor/sheet.py выход колонок ширина файл...
import sys; from PIL import Image
out,n,w,*fs=sys.argv[1:]; n=int(n); w=int(w); I=[Image.open(f).convert('RGB') for f in fs]; I=[i.resize((w,round(i.height*w/i.width)),3) for i in I]; h=max(i.height for i in I)
S=Image.new('RGB',(n*(w+8)-8,-(-len(I)//n)*(h+8)-8),'white')
for k,i in enumerate(I): S.paste(i,(k%n*(w+8),k//n*(h+8)))
S.save(out,quality=92)
