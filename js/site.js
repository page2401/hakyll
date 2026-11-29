(function () {
  var lastMermaidDark = null;
  var isApplyingTheme = false;
  var searchIndexCache = null;
  var searchLoadingPromise = null;

  function isDarkTheme() {
    var root = document.documentElement;
    var dt = root.getAttribute('data-theme');
    if (dt === 'dark') return true;
    if (dt === 'light') return false;
    return root.classList.contains('dark');
  }

  function applyTheme(theme) {
    isApplyingTheme = true;
    try {
      var root = document.documentElement;
      root.setAttribute('data-theme', theme);
      root.classList.toggle('dark', theme === 'dark');
      try {
        localStorage.setItem('hakyll-benchmark-theme', theme);
      } catch (_) {}
      updateToggleLabel();
    } finally {
      isApplyingTheme = false;
    }
  }

  function updateToggleLabel() {
    var btn = document.getElementById('theme-toggle');
    if (!btn) return;
    btn.textContent = isDarkTheme() ? '浅色模式' : '深色模式';
  }

  function renderMath() {
    if (!window.katex) return;
    var mathSpans = document.querySelectorAll('.math.inline, .math.display');
    mathSpans.forEach(function (el) {
      if (el.dataset.katexRendered === '1') return;
      var tex = (el.textContent || '').trim();
      if (!tex) return;
      var isDisplay = el.classList.contains('display');
      try {
        window.katex.render(tex, el, {
          displayMode: isDisplay,
          throwOnError: false,
          strict: false
        });
        el.dataset.katexRendered = '1';
      } catch (err) {
        console.error('KaTeX render error:', err);
      }
    });
  }

  function applyLineHighlights() {
    var blocks = document.querySelectorAll('div.sourceCode[data-hl]');
    blocks.forEach(function (block) {
      var spec = block.getAttribute('data-hl') || '';
      var lineSet = {};
      spec.split(',').forEach(function (part) {
        var trimmed = part.trim();
        if (!trimmed) return;
        var range = trimmed.split('-');
        if (range.length === 2) {
          var start = parseInt(range[0], 10);
          var end = parseInt(range[1], 10);
          for (var n = start; n <= end; n++) {
            lineSet[n] = true;
          }
        } else {
          var single = parseInt(trimmed, 10);
          if (!isNaN(single)) lineSet[single] = true;
        }
      });
      var spans = block.querySelectorAll('pre.sourceCode > code > span[id]');
      spans.forEach(function (sp, idx) {
        var lineNum = idx + 1;
        if (lineSet[lineNum]) {
          sp.classList.add('hl-line');
        }
      });
    });
  }

  function prepareMermaidBlocks() {
    var targets = document.querySelectorAll(
      'pre.mermaid, pre > code.language-mermaid, pre > code.mermaid'
    );
    targets.forEach(function (el) {
      var pre = el.tagName === 'PRE' ? el : el.closest('pre');
      if (!pre || pre.dataset.mermaidPrepared === '1') return;
      var raw = (el.textContent || '').trim();
      if (!raw) return;
      var wrapper = document.createElement('div');
      wrapper.className = 'hakyll-mermaid';
      wrapper.setAttribute('data-mermaid-src', raw);
      pre.replaceWith(wrapper);
    });
  }

  async function renderMermaid(force) {
    if (!window.mermaid) return;
    prepareMermaidBlocks();
    var nodes = document.querySelectorAll('.hakyll-mermaid[data-mermaid-src]');
    if (!nodes.length) return;

    var dark = isDarkTheme();
    if (!force && lastMermaidDark === dark && nodes[0].querySelector('svg')) {
      return;
    }
    lastMermaidDark = dark;

    window.mermaid.initialize({
      startOnLoad: false,
      theme: dark ? 'dark' : 'default',
      securityLevel: 'loose'
    });

    for (var i = 0; i < nodes.length; i++) {
      var container = nodes[i];
      var src = container.getAttribute('data-mermaid-src');
      if (!src) continue;
      var id = 'hakyll-mermaid-' + Date.now() + '-' + i;
      try {
        var out = await window.mermaid.render(id, src);
        container.innerHTML = out.svg;
      } catch (err) {
        console.error('Mermaid render error:', err);
      }
    }
  }

  function getSiteRootPrefix() {
    var raw = (document.body && document.body.getAttribute('data-root')) || '.';
    return raw.replace(/\/+$/, '');
  }

  function loadSearchIndex() {
    if (searchIndexCache) return Promise.resolve(searchIndexCache);
    if (searchLoadingPromise) return searchLoadingPromise;
    var url = getSiteRootPrefix() + '/search_index.json';
    searchLoadingPromise = fetch(url)
      .then(function (resp) {
        if (!resp.ok) throw new Error('Failed to load search_index.json');
        return resp.json();
      })
      .then(function (data) {
        searchIndexCache = Array.isArray(data.docs) ? data.docs : [];
        return searchIndexCache;
      })
      .catch(function (err) {
        console.error('Search index error:', err);
        searchLoadingPromise = null;
        return [];
      });
    return searchLoadingPromise;
  }

  function escapeHtml(str) {
    return str
      .replace(/&/g, '&amp;')
      .replace(/</g, '&lt;')
      .replace(/>/g, '&gt;')
      .replace(/"/g, '&quot;');
  }

  function makeSnippet(text, query) {
    var lower = text.toLowerCase();
    var qLower = query.toLowerCase();
    var pos = lower.indexOf(qLower);
    if (pos === -1) {
      return escapeHtml(text.slice(0, 110)) + (text.length > 110 ? '…' : '');
    }
    var start = Math.max(0, pos - 36);
    var end = Math.min(text.length, pos + query.length + 64);
    var prefix = start > 0 ? '…' : '';
    var suffix = end < text.length ? '…' : '';
    return prefix + escapeHtml(text.slice(start, end)) + suffix;
  }

  function initSearch() {
    var input = document.getElementById('search-input');
    var panel = document.getElementById('search-results');
    if (!input || !panel) return;

    function runQuery() {
      var q = (input.value || '').trim();
      if (!q) {
        panel.hidden = true;
        panel.innerHTML = '';
        return;
      }
      loadSearchIndex().then(function (docs) {
        var terms = q.toLowerCase().split(/\s+/).filter(Boolean);
        var rootPrefix = getSiteRootPrefix();
        var matches = docs.filter(function (doc) {
          var hay = ((doc.title || '') + ' ' + (doc.text || '')).toLowerCase();
          return terms.every(function (t) {
            return hay.indexOf(t) !== -1;
          });
        });

        if (!matches.length) {
          panel.innerHTML = '<div class="search-empty">未找到匹配章节：' + escapeHtml(q) + '</div>';
          panel.hidden = false;
          return;
        }

        panel.innerHTML = matches
          .slice(0, 8)
          .map(function (doc) {
            var href = rootPrefix + '/' + (doc.location || '');
            return (
              '<a class="search-hit" href="' +
              escapeHtml(href) +
              '">' +
              '<div class="search-hit-title">' +
              escapeHtml(doc.title || doc.location || '首页') +
              '</div>' +
              '<div class="search-hit-snippet">' +
              makeSnippet(doc.text || '', terms[0]) +
              '</div>' +
              '</a>'
            );
          })
          .join('');
        panel.hidden = false;
      });
    }

    input.addEventListener('focus', function () {
      void loadSearchIndex();
      if ((input.value || '').trim()) runQuery();
    });
    input.addEventListener('input', runQuery);

    document.addEventListener('keydown', function (ev) {
      if (ev.key === '/' && document.activeElement !== input) {
        var tag = document.activeElement && document.activeElement.tagName;
        if (tag !== 'INPUT' && tag !== 'TEXTAREA') {
          ev.preventDefault();
          input.focus();
        }
      } else if (ev.key === 'Escape') {
        panel.hidden = true;
      }
    });

    document.addEventListener('click', function (ev) {
      if (!panel.hidden && !ev.target.closest('.search-box')) {
        panel.hidden = true;
      }
    });
  }

  function init() {
    var saved = null;
    try {
      saved = localStorage.getItem('hakyll-benchmark-theme');
    } catch (_) {}
    if (saved === 'dark' || saved === 'light') {
      applyTheme(saved);
    } else {
      updateToggleLabel();
    }

    window.addEventListener('message', function (ev) {
      var data = ev.data;
      if (!data || typeof data !== 'object') return;
      var t = data.theme || data.colorScheme;
      if (t === 'dark' || t === 'light') {
        applyTheme(t);
        void renderMermaid(true);
      }
    });

    var btn = document.getElementById('theme-toggle');
    if (btn) {
      btn.addEventListener('click', function () {
        var next = isDarkTheme() ? 'light' : 'dark';
        applyTheme(next);
        void renderMermaid(true);
      });
    }

    applyLineHighlights();
    renderMath();
    void renderMermaid(true);
    initSearch();

    var observer = new MutationObserver(function () {
      if (isApplyingTheme) return;
      updateToggleLabel();
      void renderMermaid(false);
    });
    observer.observe(document.documentElement, {
      attributes: true,
      attributeFilter: ['data-theme', 'class']
    });
  }

  if (document.readyState === 'loading') {
    document.addEventListener('DOMContentLoaded', init);
  } else {
    init();
  }
})();
