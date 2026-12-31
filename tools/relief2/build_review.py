"""Render the local evidence review. Only reads captures. Run after verify.py."""
from pathlib import Path
import re
from html import escape
from shutil import copyfile

here = Path(__file__).resolve().parent
out = here.parents[1] / "qa/evidence/relief2"
doc = (here / "audit.md").read_text(encoding="utf-8")
intro, common, *maps = doc.split("\n## ")
ids = ("vesper", "jing", "brume", "station", "ship")
assert len(maps) == len(ids)
counts = {p: doc.count("[ ] **"+p) for p in ("P0", "P1", "P2")}
total = sum(counts.values())
assert total == 28
top = (here / "review.template.html").read_text(encoding="utf-8")
nav = []
sections = []
sources = set()
for group, key in zip(maps, ids):
    header, *items = group.split("\n- [ ] ")
    title, lead = header.strip().split("\n\n")
    nav.append(f'<a href="#{key}">{title}<small>{len(items):02}</small></a>')
    cards = []
    for index, raw in enumerate(items, 1):
        headline, observed, investigate, accept, links = raw.strip().split("\n  - ")
        priority, label = headline.strip("*").split("　")
        assert priority in counts
        check = investigate.split("　", 1)[1]
        test = accept.split("　", 1)[1]
        proof = re.findall(r'\[([^]]+)\]\(\.\./\.\./qa/evidence/relief2/([^)]+)\)', links)
        assert proof
        refs = []
        for i, (desc, url) in enumerate(proof, 1):
            assert (out / url).is_file(), url
            origin = '本轮' if url.startswith(('after/','fronts/','../surfaces/relief2_after/')) else '专项复测'
            refs.append(f'<a href="{url}" target="_blank" rel="noopener">{origin} · {escape(desc.split("/")[-1])} ↗</a>')
            sources.add(url)
        first = proof[0][1]
        cards.append(f"""<article data-level="{priority}" id="{key}-{index}">
          <div><a class="shot" target="_blank" rel="noopener" href="{first}">
          <img alt="{escape(label)}" loading="lazy" src="{first}"></a><div class="refs">{''.join(refs)}</div></div>
          <div class="detail"><span class="level {priority}">{priority}</span><b>{title}　{index:02}</b>
          <h3>{escape(label)}</h3><p>{escape(observed)}</p>
          <p><strong>待查</strong>{escape(check)}</p><p><strong>验收</strong>{escape(test)}</p></div></article>""")
    sections.append(f'<section id="{key}"><h2>{title}</h2><p>{lead}</p>{"".join(cards)}<p class="empty">此区没有符合筛选条件的项目。</p></section>')
common_html = "".join(f"<div><h3>{escape(a)}</h3>{escape(b)}</div>" for a,b in re.findall(r"^- \*\*(.*?)\*\*　(.+)$", common, re.M))
buttons = "".join(f'<button value="{k}" aria-pressed="{str(k=="all").lower()}">{k if k!="all" else "全部"}　{v}</button>' for k,v in {"all":total, **counts}.items())
for marker, value in {"NAV": "".join(nav), "MAPS":"".join(sections), "OTHER":common_html, "FILTER":buttons}.items():
    top = top.replace("{{"+marker+"}}",value)
assert "{{" not in top and len(sources) == 56, len(sources)
(out / "review.html").write_text(top, encoding="utf-8")
copyfile(here/"index.html", out/"index.html")
print(total, counts, len(sources), "linked frames")
