import json,sys
C=[]; E='{ENTER}'; H='konnnichiha'
def add(g,id,steps,note,field='todo',delay=12,shot=()):
    C.append(dict(id=id,group=g,field=field,steps=steps,note=note,delay=delay,shot=list(shot),text=None))
a=lambda *x,**k: add('compose',*x,**k)
a('commit-enter',[H,E],'Enter commits kana and must not also submit the to-do',shot=[0])
a('convert',['kanji','_',E],'Space converts to kanji, Enter commits',shot=[1])
a('convert-twice',['kanji','_','_',E],'Second candidate, with the list open',shot=[2])
a('convert-number',['kisha','_','_','2',E],'Pick a candidate by its number')
a('convert-arrows',['kisha','_','_','{DOWN}{DOWN}','{UP}',E],'Move through the candidates')
a('convert-on',['kanji','_','wo','_',E],'Typing on commits the converted part')
a('esc-reverts',['kanji','_','{ESC}',E],'Esc goes back from kanji to kana')
a('esc-clears',[H,'{ESC}','{ESC}'],'Esc drops the composition; the panel must stay open')
a('esc-after-text',[H,E,'kanji','{ESC}','{ESC}'],'Esc keeps what was committed before')
a('back-romaji',['kyo','{BACK}','{BACK}','ka',E],'Backspace inside a syllable')
a('back-converted',['kanji','_','{BACK}',E],'Backspace after converting')
a('back-committed',[H,E,'{BACK}'],'Backspace removes one committed character')
a('left-insert',[H,'{LEFT}{LEFT}','ka',E],'Left arrow moves inside the composition',shot=[1])
a('home-end',[H,'{HOME}','a','{END}','n','n',E],'Home and End inside the composition')
a('delete-in',[H,'{HOME}{DEL}',E],'Delete inside the composition')
a('clauses',['watashihagakkouniikimasu','_','{RIGHT}','_','_',E],'Convert the second clause',shot=[2])
a('clause-resize',['kyouhaisyaniiku','_','{S-RIGHT}','_',E],'Change the length of a clause',shot=[2])
for k,n in ((6,'hiragana'),(7,'katakana'),(8,'half-width katakana'),(9,'full-width letters'),(10,'plain letters')):
    a(f'f{k}',['sumu-zu','{F%d}'%k,E],f'F{k} changes to {n}')
a('caret-middle',['tesuto',E,'{LEFT}',H,E],'Compose in the middle of committed text',shot=[3])
a('caret-start',['tesuto',E,'{HOME}','kanji','_',E],'Compose in front of committed text')
a('replace-selection',['tesuto',E,'{S-HOME}',H,E],'Composing replaces the selection')
a('replace-cancel',['tesuto',E,'{S-LEFT}','ka','{ESC}'],'Cancel after composing over a selection')
a('two-commits',['kanji','_',E,H,E],'Two commits in a row')
a('reopen-while-composing',[H,'{REOPEN}',H,E],'Close the panel in the middle of a composition')
a=lambda *x,**k: add('switch',*x,**k)
a('off-on',[H,E,'{IMEOFF}','abc','{IMEON}',H,E],'Input method off and on again')
a('off-only',['{IMEOFF}','hello_world'],'Plain English with the input method off')
a('shift-letter',['{S-A}','bc',E],'Capital letter starts plain letters')
a('punctuation',['hai,soudesu.',E],'Japanese comma and full stop')
a('digits',['2026nen','_',E],'Digits before kana')
for f in ('search','agenda'):
    add('fields',f+'-convert',['nihongo','_',E],'Convert and commit in the '+f+' field',field=f,shot=[1])
    add('fields',f+'-esc',[H,'{ESC}','{ESC}'],'Esc in the '+f+' field',field=f)
    add('fields',f+'-back',[H,'{BACK}',E],'Backspace in the '+f+' field',field=f)
S='''kyouhaiitenkidesune
ashitanogogosanjikarakaigigaarimasu
watashihamainichidenshadekaishaniikimasu
konohonhatotemoomoshirokattadesu
ekinochikakuniatarashiiresutorangadekimashita
shuumatsuhatomodachitoeigawomimashita
nihongonobenkyouhamuzukashiikedotanoshiidesu
pasokongakyuunitomattefairugakiemashita
amegafuttaraiedeyukkuriyasumimasu
chotto,matte.sugumodorimasukara.'''.split('\n')
for i,s in enumerate(S):
    add('long',f'sentence-{i+1}',[s,'_',E],s,shot=[1] if i==0 else ())
add('long','very-long',[''.join(S[:4]),'_',E],'Four sentences in one composition',shot=[1])
for i,s in enumerate(S[:6]): add('fast',f'fast-{i+1}',[s,E],'All keys at once: '+s,delay=0)
for i in range(6): add('fast',f'burst-{i+1}',[(H+E)*4],'Four commits without a pause',delay=0)
add('fast','shift-fast',['tesuto',E,'{S-HOME}',H,E],'Shift+Home let go at once, then composing',delay=0)
C[-1]['loose']=[3]
W='''nihon toukyou oosaka kyouto gakkou daigaku sensei gakusei kaisha shigoto denwa denki densha kuruma jitensha hikouki eki byouin
ginkou yuubinkyoku toshokan kouen resutoran ryouri asagohan hirugohan bangohan mizu ocha ko-hi- gyuunyuu tamago yasai kudamono sakana
niku kazoku chichi haha ani ane otouto imouto tomodachi kodomo otona namae jikan kyou ashita kinou raishuu sengetsu kotoshi
haru natsu aki fuyu tenki ame yuki kaze yama kawa umi sora hana ki inu neko tori atarashii furui ookii chiisai takai yasui
hayai osoi atsui samui omoshiroi tanoshii muzukashii kantan benri taisetsu taberu nomu iku kuru kaeru miru kiku hanasu yomu kaku
kau uru tsukuru tsukau oboeru wasureru hajimeru owaru arigatou sumimasen onegai mondai kotae shitsumon imi kotoba bunka rekishi
keizai seiji shakai kagaku ongaku eiga shashin ryokou konpyu-ta- inta-netto me-ru so-sharu patti- vaiorin wisuki- fakkusu zasshi hon'''.split()
assert len(W)==len(set(W))
for i,w in enumerate(W): add('phrases',f'word-{i+1:03}',[w,'_',E],w,delay=6)
K=[]
for c in ' k s t n h m y r w g z d b p'.split(' '):
    for v in 'aiueo':
        if (c,v) in (('y','i'),('y','e'),('w','i'),('w','u'),('w','e')): continue
        K.append(c+v)
K+=['nn']+[c+v for c in 'ky sh ch ny hy my ry gy j by py'.split() for v in 'auo']
K+='tta kka ssa ppa fa fi fe fo va vi vu ve vo ti di tu du she che je tsa wi we xa xi xu xe xo xya xyu xyo xtu ka- ki-'.split()
for i in range(0,len(K),10):
    b=K[i:i+10]; add('kana',f'kana-{i//10+1:02}',[''.join(b),E],' '.join(b),delay=6)
for c in C:
    if c['id'].startswith('replace-'): c['loose']=[3]
assert len({c['id'] for c in C})==len(C)
json.dump(C,open(sys.argv[1],'w',encoding='utf8'),ensure_ascii=False,indent=0)
from collections import Counter; print(len(C),Counter(c['group'] for c in C),len(K))
