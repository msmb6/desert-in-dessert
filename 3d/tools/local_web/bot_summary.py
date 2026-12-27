from run import dd_out,dd_text
import json;d=json.load(open(dd_out('bot.json')));print(round(d['real']),'초 게임',round(d['play']/60),'분',d['st'],'fps',d['fps'],'객체',d['objs']); L=d['log']
for k,x in enumerate(L):
    e=L[k+1][0] if k+1<len(L) else d['play']/60
    print(x[0],'+%.1f'%(e-x[0]),*x[1:]) 
print('하트',d['hearts'],'\n이야기',d['story'],'\n선물',d['gave'],'\n오류',d['errs'][:5],len(d['errs']))
