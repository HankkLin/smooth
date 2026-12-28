import json,re,sys
W='/tmp/claude-0/w/'
K=dict(zip("ㄅㄆㄇㄈㄉㄊㄋㄌㄍㄎㄏㄐㄑㄒㄓㄔㄕㄖㄗㄘㄙㄧㄨㄩㄚㄛㄜㄝㄞㄟㄠㄡㄢㄣㄤㄥㄦˊˇˋ˙","1qaz2wsxedcrfv5tgbyhnujm8ik,9ol.0p;/-6347"))
def keys(syl):
    s=''.join(K[c] for c in syl)
    return s if syl[-1] in 'ˊˇˋ˙' else s+'_'
# cross-check the key map with the key column of McBopomofo's own table
n=0; odd=[]; syl=set()
for l in open(W+'BPMFBase.txt',encoding='utf8'):
    p=l.split()
    if len(p)<5: continue
    if keys(p[1]).rstrip('_')!=p[3]: odd.append(p); continue
    n+=1
    if p[4]=='big5' and len(p[1])>1: syl.add(p[1])
print('key map checked on',n,'characters;',len(syl),'syllables; rows that differ:',odd[:5],len(odd))
m={}
for l in open(W+'BPMFMappings.txt',encoding='utf8'):
    p=l.split(); m.setdefault(p[0],[]).append(p[1:])
ONE={'這':'ㄓㄜˋ','又':'ㄧㄡˋ','我':'ㄨㄛˇ','要':'ㄧㄠˋ','跟':'ㄍㄣ','他':'ㄊㄚ','說':'ㄕㄨㄛ','到':'ㄉㄠˋ','坐':'ㄗㄨㄛˋ','高':'ㄍㄠ','鐵':'ㄊㄧㄝˇ','你':'ㄋㄧˇ','不':'ㄅㄨˊ','太':'ㄊㄞˋ','累':'ㄌㄟˋ','本':'ㄅㄣˇ','書':'ㄕㄨ','的':'ㄉㄜ˙','想':'ㄒㄧㄤˇ','給':'ㄍㄟˇ','就':'ㄐㄧㄡˋ','再':'ㄗㄞˋ','去':'ㄑㄩˋ','了':'ㄌㄜ˙','新':'ㄒㄧㄣ','跟':'ㄍㄣ','很':'ㄏㄣˇ','好':'ㄏㄠˇ','三':'ㄙㄢ','點':'ㄉㄧㄢˇ','請':'ㄑㄧㄥˇ','問':'ㄨㄣˋ','下':'ㄒㄧㄚˋ','雨':'ㄩˇ','時':'ㄕˊ','間':'ㄐㄧㄢ','天':'ㄊㄧㄢ'}
used=set()
m['我們']=[['ㄨㄛˇ','ㄇㄣ˙']]; m['大家']=[['ㄉㄚˋ','ㄐㄧㄚ']]; m['一起']=[['ㄧˋ','ㄑㄧˇ']]
occ=[]
for l in open(W+'phrase.occ',encoding='utf8'):
    p=l.split()
    if len(p)==2 and p[1].lstrip('-').isdigit(): occ.append((int(p[1]),p[0]))
occ.sort(reverse=True)
def read(t):
    out=[];i=0
    while i<len(t):
        for j in range(len(t),i,-1):
            if t[i:j] in m: out+=m[t[i:j]][0]; i=j; break
        else:
            if t[i] not in ONE: sys.exit('no reading for '+t[i:])
            out.append(ONE[t[i]]); i+=1
    return out
C=[]
def add(g,id,steps,note,field='todo',delay=12,shot=(),text=None):
    C.append(dict(id=id,group=g,field=field,steps=steps,note=note,delay=delay,shot=list(shot),text=text))
def z(t): return ''.join(map(keys,read(t)))
nh='su3cl3'; E='{ENTER}'
# editing and composing
a=lambda *x,**k: add('compose',*x,**k)
a('commit-enter',[nh,E],'Enter commits and must not also submit the to-do',shot=[0])
a('half-syllable',['su','3',E],'Loose symbols, then a finished character')
a('esc-clears',[nh,'{ESC}'],'Esc drops the composition; the panel must stay open')
a('esc-after-text',[nh,E,nh,'{ESC}'],'Esc keeps what was committed before')
a('back-symbol',['su','{BACK}','{BACK}','cl3',E],'Backspace removes loose symbols')
a('back-character',[nh,'{BACK}',E],'Backspace removes a converted character')
a('back-all',[nh,'{BACK}{BACK}','cl3',E],'Backspace empties the composition, then typing goes on')
a('back-committed',[nh,E,'{BACK}'],'Backspace removes one committed character')
a('left-insert',[nh,'{LEFT}','a83',E],'Left arrow moves inside the composition',shot=[1])
a('home-end',[z('今天天氣'),'{HOME}',nh,'{END}',nh,E],'Home and End inside the composition')
a('delete-in',[z('今天天氣'),'{HOME}{DEL}',E],'Delete inside the composition')
a('candidate-2',[nh,'{DOWN}','2',E],'Candidate list, second choice',shot=[1])
a('candidate-esc',[nh,'{DOWN}','{ESC}',E],'Leave the candidate list, then commit')
a('candidate-page',['u4','{DOWN}','{PGDN}','1',E],'Next page of candidates',shot=[2])
a('candidate-arrows',['u4','{DOWN}','{DOWN}{DOWN}',E,E],'Pick a candidate with the arrows')
a('caret-middle',[z('測試'),E,'{LEFT}',nh,E],'Compose in the middle of committed text',shot=[3])
a('caret-start',[z('測試'),E,'{HOME}',nh,E],'Compose in front of committed text')
a('replace-selection',[z('測試'),E,'{S-HOME}',nh,E],'Composing replaces the selection')
a('replace-cancel',[z('測試'),E,'{S-LEFT}',nh,'{ESC}'],'Cancel after composing over a selection')
a('two-commits',[nh,E,z('謝謝'),E],'Two commits in a row')
a('reopen-while-composing',[nh,'{REOPEN}',nh,E],'Close the panel in the middle of a composition')
# switching
a=lambda *x,**k: add('switch',*x,**k)
a('english-chinese',[nh,E,'{SHIFT}','abc','{SHIFT}',nh,E],'Shift to English and back')
a('english-inside',[nh,'{SHIFT}','abc','{SHIFT}',E],'Shift to English while composing')
a('english-only',['{SHIFT}','hello_world'],'Plain English through the input method')
a('shift-letter',[nh,'{S-A}',nh,E],'Capital letter while composing')
a('punctuation',[nh,'{S-,}','{S-.}','{S-/}',E],'Shift with punctuation keys')
a('digits-english',['{SHIFT}','12345'],'Digits in English mode')
# other fields. Enter in the search opens a result, so commits there need the to-do check to pass first.
for f in ('search','agenda'):
    add('fields',f+'-phrase',[z('測試輸入'),E],'Commit in the '+f+' field',field=f,shot=[0])
    add('fields',f+'-esc',[nh,'{ESC}'],'Esc in the '+f+' field',field=f)
    add('fields',f+'-back',[nh,'{BACK}',E],'Backspace in the '+f+' field',field=f)
    add('fields',f+'-candidate',[nh,'{DOWN}','2',E],'Candidates in the '+f+' field',field=f,shot=[1])
# long sentences
S=['今天天氣很好我們一起去公園散步','請問這附近有沒有便宜又好吃的餐廳','我明天下午三點要跟同事開會','他說這個問題其實沒有那麼簡單','台北到高雄坐高鐵大概要兩個小時','希望你可以早點回家休息不要太累','這本書的內容非常有趣我想推薦給大家','如果明天下雨我們就改天再去','電腦突然當機所以我的檔案不見了','學習新的語言需要時間跟耐心']
for i,s in enumerate(S):
    print(s,' '.join(read(s)))
    add('long',f'sentence-{i+1}',[z(s),E],s,text=s,shot=[0] if i==0 else ())
add('long','very-long',[z(''.join(S[:4])),E],'Longer than the composition can hold',text=''.join(S[:4]),shot=[0])
for i,s in enumerate(S[:6]):
    add('fast',f'fast-{i+1}',[z(s),E],'All keys at once: '+s,delay=0,text=s)
for i in range(6):
    add('fast',f'burst-{i+1}',[(nh+E)*4],'Four commits without a pause',delay=0)
add('fast','shift-fast',[z('測試'),E,'{S-HOME}',nh,E],'Shift+Home let go at once, then composing',delay=0)
C[-1]['loose']=[3]
# common phrases
P=[]
for c,t in occ:
    if 2<=len(t)<=5 and len(m.get(t,[]))==1 and all('\u4e00'<=x<='\u9fff' for x in t): P.append(t)
    if len(P)==300: break
for i,t in enumerate(P): add('phrases',f'phrase-{i+1:03}',[z(t),E],t,text=t,delay=6)
# every syllable, ten at a time
L=sorted(syl)
for i in range(0,len(L),10):
    b=L[i:i+10]; add('syllables',f'syllables-{i//10+1:03}',[''.join(map(keys,b)),E],' '.join(b),delay=6)
for c in C:
    if c['id'].startswith('replace-'): c['loose']=[3]
ids=[c['id'] for c in C]; assert len(set(ids))==len(ids)
json.dump(C,open(sys.argv[1],'w',encoding='utf8'),ensure_ascii=False,indent=0)
from collections import Counter; print(Counter(c['group'] for c in C),len(C)); print(P[:30]); print([c for c in C if c['id']=='sentence-1'])
