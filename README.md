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
