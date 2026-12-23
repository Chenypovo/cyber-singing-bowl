"""Build app/web/pet.html from the bowl code in index.html, so both share one source."""
import pathlib,re
root=pathlib.Path(__file__).parent
s=(root.parent/'index.html').read_text()
core=s[s.index('/* ---------- feel'):s.index('/* ---------- pets')]
head=s[s.index('const rng='):s.index('/* ---------- feel')]
mallets=re.findall(r"cur\('(<svg.*?</svg>)'\)",s)[0]
core=core.replace("$('vol').value**1.5","volume**1.5")
assert "$('" not in core
t=(root/'pet.template.html').read_text()
(root/'web/pet.html').write_text(t.replace('/*CORE*/',head+core).replace('/*MALLET*/',mallets))
