# rifdent — website

A static site with no build step. It's plain HTML, CSS and JavaScript. You add content by editing
JSON and Markdown files in `content/`, so there's nothing to compile and nothing to install.

```
rifdent-site/
├── index.html        home: live visual, about, links, latest posts
├── posts.html        patch notes / technical writing
├── books.html        book reviews
├── gallery.html      abstract art
├── entry.html        renders any single post or review
├── assets/
│   ├── style.css     palette + type; colours are at the top, in :root
│   ├── visual.js     live WebGL port of the material family (material.frag)
│   ├── site.js       nav, markdown renderer, page loaders
│   └── favicon.svg
└── content/
    ├── site.json     name, about text, external links, footer
    ├── posts/        index.json + one .md file per post
    ├── books/        index.json + one .md file per review
    └── gallery/      index.json + image files
```

---

## 1. Previewing on your computer

The pages load their content with `fetch()`, which browsers block for files opened straight from disk.
If you double-click `index.html` you'll get "couldn't load…". Run a tiny local server instead.
Python is already installed on this machine:

```powershell
cd path\to\rifdent-site
python -m http.server 8000
```

Then open <http://localhost:8000>. Press `Ctrl+C` in the terminal to stop it.

---

## 2. Adding content

### Links, the about text and the name — `content/site.json`

```json
{
  "name": "rifdent",
  "about": "First paragraph.\n\nSecond paragraph (Markdown works).",
  "links": [
    { "label": "bandcamp", "url": "https://yourname.bandcamp.com" },
    { "label": "email",    "url": "mailto:you@example.com" }
  ],
  "footer": "made in a patcher"
}
```

For email, use `"user"` and `"domain"` instead of `"url"`:
`{ "label": "email", "user": "rifdent.music", "domain": "gmail.com" }`. The site joins them into a
`mailto:` link only when the page loads, so the full address never appears in any file, and
basic address-harvesting bots won't pick it up. A determined scraper still could, but Gmail's
spam filter handles the rest.
Each link appears on the home page. Add or remove as many as you like.

### A patch / technical post

1. Create `content/posts/my-new-patch.md` and write the post in Markdown.
2. Add an entry to the **top** of `content/posts/index.json`. The `slug` must match the file name, without `.md`:

```json
[
  {
    "slug": "my-new-patch",
    "title": "granular delay with feedback",
    "date": "2026-12-05",
    "tags": ["glsl", "analysis"],
    "summary": "one line shown in the list."
  },
  ...the older entries...
]
```

Lists sort by `date` (newest first), so the order in the file doesn't actually matter.
Add `"draft": true` to hide an entry without deleting it.

**Images:** put them in `content/posts/` (or a subfolder) and reference them from the post with
the path from the site root: `![patch screenshot](content/posts/img/my-patch.png)`.

**Patch files:** drop the `.maxpat` / `.zip` into `content/posts/files/` and link it:
`[download the patch](content/posts/files/granular.maxpat)`.

**Embeds:** paste the raw `<iframe …>` from Bandcamp, YouTube, SoundCloud and so on on its own line,
with a blank line before and after.

### A book review

Same as posts, but in `content/books/`. The extra fields are `author` and an optional `rating` from 1 to 5:

```json
{ "slug": "the-book", "title": "The Book", "author": "A. Writer", "date": "2026-12-05",
  "rating": 4, "summary": "one line." }
```

### Gallery artwork

1. Put the image in `content/gallery/`. JPG, PNG, WebP and SVG all work. Keep JPGs under about 1–2 MB;
   2000px on the long edge is plenty.
2. Add an entry to `content/gallery/index.json`:

```json
{ "file": "untitled-04.jpg", "title": "untitled 04", "year": "2026",
  "medium": "ink + jitter capture", "alt": "short description for screen readers",
  "note": "optional extra line shown in the enlarged view" }
```

The gallery shows items in the order they appear in the file.
The gallery starts with the three images you sent, converted to WebP. Edit their titles and captions in `index.json`.

### Markdown you can use

`# heading`, `**bold**`, `*italic*`, `` `code` ``, fenced ```` ``` ```` code blocks, `[link](url)`,
`![image](url)`, `- lists`, `1. lists`, `> quotes`, `---` for a rule, and raw HTML blocks.

### Dark / light mode

The **light / dark** button at the end of the navigation switches modes. The site always opens in
dark, and remembers a visitor's choice in their browser after that. Light mode uses the **paper**
palette from your `palettes.toml`. Its colours are in the `:root[data-theme="light"]` block in
`assets/style.css`, and the live visual follows whichever mode is active.

### Re-theming

The six colour variables at the top of `assets/style.css` are the **ossuary** palette from your
`presets/palettes.toml`. To switch the whole site, including the live visual, to another palette
(`cold`, `oxide`, `ash`, `sodium`), paste its six hex values over them.
`--accent` is rationed: it's only the small square that marks the current page, and the
material's oxidised fibres once its damage builds up.

The visual's parameters are near the top of `assets/visual.js`. The `P = {...}` line follows
`presets/material.toml`: steps, size, comb, fibre, beads, spine, grain, vignette and extremity.

---

## 3. Deploying for free

Any static host works. Two good free options are below. **GitHub Pages** is recommended because you get
version history of every change and can edit posts straight in the browser.
Cloudflare Pages and Netlify are also free and work the same way.

### Option A — GitHub Pages (recommended)

You don't need to use git on the command line for any of this.

**One-time setup**

1. Create a free account at <https://github.com/signup>.
2. Click **+** (top right) → **New repository**.
   - Repository name: `rifdent` (or anything you like).
   - Visibility: **Public**. Pages is free for public repos.
   - Leave "Add a README" unticked.
   - Click **Create repository**.
3. On the empty repo page, click **uploading an existing file**.
4. Open the `rifdent-site` folder in File Explorer, select **everything inside it**
   (`index.html`, `assets`, `content`, and the rest) and drag it into the browser window.
   Drag the *contents*, not the `rifdent-site` folder itself, so `index.html` ends up at the top level of the repo.
   - `.nojekyll` is a hidden file. If you can't see it, turn on *View → Show → Hidden items*
     in File Explorer. It stops GitHub from processing the files, and the site works without it
     too, but it's better included.
5. Click **Commit changes**.
6. Go to **Settings** → **Pages** (left sidebar).
   - Under *Build and deployment* → *Source*, choose **Deploy from a branch**.
   - Branch: **main**, folder: **/ (root)** → **Save**.
7. Wait about a minute and refresh the page. A link appears at the top:
   `https://<your-username>.github.io/rifdent/`. That's your live site.

**Adding a post later (all in the browser)**

1. In the repo, open `content/posts/` → **Add file** → **Create new file**.
   Name it `my-new-patch.md`, write the post and click **Commit changes**.
2. Open `content/posts/index.json`, click the ✏️ pencil, add the entry and commit.
3. For images, open the folder → **Add file** → **Upload files**.
4. The live site updates within a minute or two.

**Using a custom domain like `rifdent.com`** (the domain itself costs money, roughly £10/yr; hosting stays free)

1. Buy the domain from any registrar, such as Cloudflare Registrar, Porkbun or Namecheap.
2. In the repo: **Settings → Pages → Custom domain**, type `rifdent.com` and click **Save**.
3. At your registrar's DNS settings, add:
   - Four `A` records for `@` pointing to `185.199.108.153`, `185.199.109.153`,
     `185.199.110.153` and `185.199.111.153`
   - A `CNAME` record for `www` pointing to `<your-username>.github.io`
4. Once the DNS check passes (minutes to a few hours), tick **Enforce HTTPS**.

**Optional: working with git locally instead of uploading through the browser**

Git is already installed on this machine. From inside `rifdent-site`:

```powershell
git init -b main
```

```powershell
git add .
```

```powershell
git commit -m "first version"
```

```powershell
git remote add origin https://github.com/<your-username>/rifdent.git
```

```powershell
git push -u origin main
```

After that, each update is `git add .`, then `git commit -m "new post"`, then `git push`.

### Option B — Netlify Drop (fastest, about 2 minutes)

1. Go to <https://app.netlify.com/drop> and sign up for free.
2. Drag the whole `rifdent-site` folder onto the page.
3. You get a live URL like `https://random-name.netlify.app`. Rename it under
   **Site configuration → Change site name**, for example `rifdent.netlify.app`.
4. To update, open the site in Netlify → **Deploys** → drag the folder in again.

This is simpler at first, but every update means re-uploading the whole folder. You can later connect
Netlify to a GitHub repo so it redeploys on every commit, which gives you the same workflow as Option A.

### Option C — Cloudflare Pages

Free, with unlimited bandwidth. Go to <https://dash.cloudflare.com> → **Workers & Pages** → **Create** → **Pages**,
then either **Upload assets** (drag the folder in) or **Connect to Git** (pick the GitHub repo from Option A).
Leave the build command empty and set the output directory to `/`.

---

## Notes

- The home page object is your **F · impossible material** shader, ported from GLSL 3.30
  to WebGL2 and rendered live in the visitor's browser. Without audio, slow internal oscillators
  drive it. Events arrive every 5–12 s and erupt into spines, and beads bud over minutes and stay
  (the memory rule). It renders at reduced resolution and adapts that resolution to keep slower
  machines smooth, and it pauses when scrolled offscreen or when the tab is hidden.
- The **listen** button asks for microphone access. While it's on, a small live analysis
  (rms, low band, spectral flux with an adaptive threshold, centroid) drives pressure, coherence,
  brightness, impact and events instead. Nothing is recorded or sent anywhere. Browsers only allow
  microphone access on `https://` or `localhost`, which all of the hosts above provide.
- A browser without WebGL2 shows the plain ground colour, and the rest of the page works as normal.
- Visitors who have *reduce motion* turned on in their OS settings get a still frame instead of the animation.
- The one external dependency is the fonts (Inter and IBM Plex Mono) from Google Fonts. If they fail
  to load, the site falls back to system fonts.
