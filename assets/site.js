/* rifdent — shared page logic. No build step: content lives in /content as JSON + Markdown. */
(function () {
  const NAV = [
    { href: "posts.html", label: "patches", c: "posts" },
    { href: "books.html", label: "books", c: "books" },
    { href: "gallery.html", label: "gallery", c: "gallery" },
  ];
  const page = document.body.dataset.page;
  const $ = (s, el = document) => el.querySelector(s);
  const esc = (s) => String(s ?? "").replace(/[&<>"']/g, (c) => ({ "&": "&amp;", "<": "&lt;", ">": "&gt;", '"': "&quot;", "'": "&#39;" }[c]));

  async function getJSON(p) { const r = await fetch(p, { cache: "no-cache" }); if (!r.ok) throw new Error(p); return r.json(); }
  async function getText(p) { const r = await fetch(p, { cache: "no-cache" }); if (!r.ok) throw new Error(p); return r.text(); }

  function fmtDate(d) {
    if (!d) return "";
    const [y, m, day] = String(d).split("-");
    return `${y}.${m}${day ? "." + day : ""}`;
  }
  const byDate = (a, b) => String(b.date || "").localeCompare(String(a.date || ""));

  /* ---------- header + footer ---------- */
  function chrome(site) {
    const name = esc((site.name || "rifdent").toLowerCase());
    const section = page === "entry" ? new URLSearchParams(location.search).get("c") : page;
    const head = document.createElement("header");
    head.className = "site-head";
    head.innerHTML = `
      <div class="wrap">
        <a class="name" href="index.html">${name}</a>
        <nav class="nav mono" aria-label="Main">
          ${NAV.map((n) => `<a href="${n.href}"${n.c === section ? ' aria-current="page"' : ""}>${n.label}</a>`).join("")}
          <button type="button" class="theme-toggle mono" data-theme-toggle></button>
        </nav>
      </div>`;
    document.body.prepend(head);
    themeToggle($("[data-theme-toggle]", head));

    const foot = document.createElement("footer");
    foot.className = "site-foot mono";
    foot.innerHTML = `<div class="wrap"><span>${name} · ${new Date().getFullYear()}</span><span>${esc(site.footer || "")}</span></div>`;
    document.body.append(foot);
  }

  /* ---------- dark / light ----------
     The theme is set before the page paints by the small script in each page's <head>.
     This button flips it, remembers the choice, and tells visual.js to re-read the palette. */
  function themeToggle(btn) {
    const root = document.documentElement;
    const label = () => {
      const t = root.dataset.theme === "light" ? "light" : "dark";
      btn.textContent = t === "dark" ? "light" : "dark";
      btn.setAttribute("aria-label", `switch to ${btn.textContent} mode`);
      const meta = $('meta[name="theme-color"]');
      if (meta) meta.content = getComputedStyle(root).getPropertyValue("--ground").trim();
    };
    label();
    btn.addEventListener("click", () => {
      root.dataset.theme = root.dataset.theme === "light" ? "dark" : "light";
      try { localStorage.setItem("rifdent-theme", root.dataset.theme); } catch (e) {}
      label();
      window.dispatchEvent(new Event("rifdent:theme"));
    });
  }

  /* ---------- tiny markdown renderer ----------
     Supports: # headings, paragraphs, **bold**, *italic*, `code`, ```fenced blocks```,
     [links](url), ![images](url), - lists, 1. lists, > quotes, --- rules, | tables |,
     and raw HTML blocks (lines starting with <, e.g. Bandcamp/YouTube embeds). */
  function inline(s) {
    const stash = [];
    const keep = (html) => `\u0000${stash.push(html) - 1}\u0000`;
    s = s.replace(/`([^`]+)`/g, (_, c) => keep(`<code>${esc(c)}</code>`));
    s = s.replace(/!\[([^\]]*)\]\(([^)\s]+)(?:\s+"([^"]*)")?\)/g, (_, alt, src) => keep(`<img src="${src}" alt="${esc(alt)}" loading="lazy">`));
    s = s.replace(/\[([^\]]+)\]\(([^)\s]+)\)/g, (_, t, href) => keep(`<a href="${href}"${/^https?:/.test(href) ? ' target="_blank" rel="noopener"' : ""}>${inline(t)}</a>`));
    s = s.replace(/\*\*([^*]+)\*\*/g, "<strong>$1</strong>");
    s = s.replace(/(^|[^*\w])\*([^*\s][^*]*)\*/g, "$1<em>$2</em>");
    s = s.replace(/(^|[^\w])_([^_\s][^_]*)_(?!\w)/g, "$1<em>$2</em>");
    return s.replace(/\u0000(\d+)\u0000/g, (_, i) => stash[i]);
  }
  function md(src) {
    const L = src.replace(/\r/g, "").split("\n");
    const out = [];
    let i = 0;
    const isBlockStart = (l) => /^(#{1,6}\s|```|>|\s*[-*]\s|\s*\d+\.\s|---\s*$|<|\|)/.test(l);
    const cells = (l) => l.trim().replace(/^\||\|$/g, "").split("|").map((c) => c.trim());
    while (i < L.length) {
      const l = L[i];
      if (!l.trim()) { i++; continue; }
      if (l.startsWith("```")) {
        const body = []; i++;
        while (i < L.length && !L[i].startsWith("```")) body.push(L[i++]);
        i++;
        out.push(`<pre><code>${esc(body.join("\n"))}</code></pre>`);
        continue;
      }
      let m;
      if ((m = l.match(/^(#{1,6})\s+(.*)$/))) { const n = Math.min(m[1].length + 1, 6); out.push(`<h${n}>${inline(m[2])}</h${n}>`); i++; continue; }
      if (/^---\s*$/.test(l)) { out.push("<hr>"); i++; continue; }
      if (l.startsWith(">")) {
        const body = []; while (i < L.length && L[i].startsWith(">")) body.push(L[i++].replace(/^>\s?/, ""));
        out.push(`<blockquote>${md(body.join("\n"))}</blockquote>`); continue;
      }
      if (l.startsWith("|")) {
        const rows = []; while (i < L.length && L[i].startsWith("|")) rows.push(L[i++]);
        const head = cells(rows[0]);
        const body = rows.slice(/^\|?\s*:?-/.test(rows[1] || "") ? 2 : 1);
        out.push(`<table><thead><tr>${head.map((c) => `<th>${inline(c)}</th>`).join("")}</tr></thead><tbody>${body.map((r) => `<tr>${cells(r).map((c) => `<td>${inline(c)}</td>`).join("")}</tr>`).join("")}</tbody></table>`);
        continue;
      }
      if (/^\s*([-*]|\d+\.)\s/.test(l)) {
        const ordered = /^\s*\d+\./.test(l); const items = [];
        while (i < L.length && /^\s*([-*]|\d+\.)\s/.test(L[i])) items.push(L[i++].replace(/^\s*([-*]|\d+\.)\s+/, ""));
        const tag = ordered ? "ol" : "ul";
        out.push(`<${tag}>${items.map((t) => `<li>${inline(t)}</li>`).join("")}</${tag}>`); continue;
      }
      if (l.startsWith("<")) {
        const body = []; while (i < L.length && L[i].trim()) body.push(L[i++]);
        out.push(body.join("\n")); continue;
      }
      const para = []; while (i < L.length && L[i].trim() && !isBlockStart(L[i])) para.push(L[i++]);
      out.push(`<p>${inline(para.join(" "))}</p>`);
    }
    return out.join("\n");
  }

  /* ---------- list pages ---------- */
  function listItem(c, e) {
    const by = e.author ? ` <span class="by">— ${esc(e.author)}</span>` : "";
    return `<li><a href="entry.html?c=${c}&s=${encodeURIComponent(e.slug)}">
      <span class="date mono">${fmtDate(e.date)}</span>
      <span><span class="t">${esc(e.title)}</span>${by}
      ${e.summary ? `<span class="s">${esc(e.summary)}</span>` : ""}</span></a></li>`;
  }
  async function renderList(c, el, limit) {
    try {
      let items = (await getJSON(`content/${c}/index.json`)).filter((e) => !e.draft).sort(byDate);
      if (limit) items = items.slice(0, limit);
      el.innerHTML = items.length ? items.map((e) => listItem(c, e)).join("") : `<li class="empty mono">nothing yet</li>`;
    } catch (err) {
      el.innerHTML = `<li class="empty mono">couldn't load content/${c}/index.json</li>`;
    }
  }

  /* ---------- single entry ---------- */
  async function renderEntry() {
    const q = new URLSearchParams(location.search);
    const c = q.get("c"), s = q.get("s");
    const main = $("main .wrap");
    if (!["posts", "books"].includes(c) || !s) { main.innerHTML = "<h1>not found</h1>"; return; }
    try {
      const meta = (await getJSON(`content/${c}/index.json`)).find((e) => e.slug === s);
      if (!meta) throw new Error("missing");
      const body = await getText(`content/${c}/${s}.md`);
      document.title = `${meta.title} — rifdent`;
      const bits = [
        meta.author && esc(meta.author),
        meta.year && esc(String(meta.year)),
        fmtDate(meta.date),
        meta.rating && `<span aria-label="${meta.rating} out of 5">${meta.rating}/5</span>`,
        ...(meta.tags || []).map(esc),
      ].filter(Boolean);
      main.innerHTML = `
        <article>
          <h1>${esc(meta.title)}</h1>
          <p class="entry-meta mono">${bits.map((b) => `<span>${b}</span>`).join("")}</p>
          <div class="prose">${md(body)}</div>
          <a class="back mono" href="${c}.html">← ${c === "books" ? "books" : "patches"}</a>
        </article>`;
    } catch (err) {
      main.innerHTML = `<h1>not found</h1><p class="lede">no entry called “${esc(s)}”.</p>`;
    }
  }

  /* ---------- gallery ---------- */
  async function renderGallery() {
    const grid = $("#gallery");
    let items = [];
    try { items = (await getJSON("content/gallery/index.json")).filter((e) => !e.draft); } catch (e) {}
    if (!items.length) { grid.innerHTML = `<p class="empty mono">nothing yet</p>`; return; }
    grid.innerHTML = items.map((g, i) => `
      <button type="button" data-i="${i}" aria-label="Open ${esc(g.title)}">
        <figure><img src="content/gallery/${esc(g.file)}" alt="${esc(g.alt || g.title)}" loading="lazy">
        <figcaption class="mono"><span>${esc(g.title)}</span><span>${esc(g.year || "")}</span></figcaption></figure>
      </button>`).join("");

    const dlg = $("#lightbox");
    let cur = 0;
    const show = (i) => {
      cur = (i + items.length) % items.length;
      const g = items[cur];
      $("img", dlg).src = `content/gallery/${g.file}`;
      $("img", dlg).alt = g.alt || g.title;
      $(".cap-t", dlg).innerHTML = `<b>${esc(g.title)}</b>${g.year ? " · " + esc(g.year) : ""}${g.medium ? " · " + esc(g.medium) : ""}${g.note ? ` · ${esc(g.note)}` : ""}`;
    };
    grid.addEventListener("click", (e) => {
      const b = e.target.closest("button[data-i]"); if (!b) return;
      show(+b.dataset.i); dlg.showModal();
    });
    $("[data-prev]", dlg).onclick = () => show(cur - 1);
    $("[data-next]", dlg).onclick = () => show(cur + 1);
    $("[data-close]", dlg).onclick = () => dlg.close();
    $(".stage", dlg).addEventListener("click", (e) => { if (e.target.tagName !== "IMG") dlg.close(); });
    dlg.addEventListener("keydown", (e) => {
      if (e.key === "ArrowLeft") show(cur - 1);
      if (e.key === "ArrowRight") show(cur + 1);
    });
  }

  /* ---------- home ---------- */
  function renderHome(site) {
    const about = $("#about");
    if (about && site.about) about.innerHTML = md(site.about);
    const links = $("#links");
    if (links) links.innerHTML = (site.links || []).map((l) => {
      // email is stored as user + domain and only joined here, so the address
      // never appears whole in the site's files (stops basic scrapers)
      const url = l.url || (l.user && l.domain ? `mailto:${l.user}@${l.domain}` : "#");
      return `<li><a href="${esc(url)}"${/^https?:/.test(url) ? ' target="_blank" rel="noopener"' : ""}>${esc(l.label)}</a></li>`;
    }).join("");
    renderList("posts", $("#latest-posts"), 3);
    renderList("books", $("#latest-books"), 3);
  }

  /* ---------- boot ---------- */
  (async function () {
    let site = {};
    try { site = await getJSON("content/site.json"); } catch (e) {}
    chrome(site);
    if (page === "home") renderHome(site);
    if (page === "posts") renderList("posts", $("#list"));
    if (page === "books") renderList("books", $("#list"));
    if (page === "gallery") renderGallery();
    if (page === "entry") renderEntry();
  })();
})();
