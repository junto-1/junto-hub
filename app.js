/* Junto Hub — renders app cards from catalog.json */
(function () {
  'use strict';

  var INSTALL_CMD = 'irm https://raw.githubusercontent.com/junto-1/junto-hub/main/install.ps1 | iex';
  var INSTALL_SCRIPT_URL = 'https://raw.githubusercontent.com/junto-1/junto-hub/main/install.ps1';

  var grid = document.getElementById('app-grid');
  var loading = document.getElementById('loading');
  var patreonLink = document.getElementById('patreon-link');
  var footUser = document.getElementById('foot-user');
  var installCmdEl = document.getElementById('install-cmd');

  installCmdEl.textContent = INSTALL_CMD;

  function copyText(text, btn) {
    function done() {
      var old = btn.textContent;
      btn.textContent = 'Copiado';
      setTimeout(function () { btn.textContent = old; }, 1400);
    }
    if (navigator.clipboard && navigator.clipboard.writeText) {
      navigator.clipboard.writeText(text).then(done, function () { fallback(); });
    } else {
      fallback();
    }
    function fallback() {
      var ta = document.createElement('textarea');
      ta.value = text;
      ta.style.position = 'fixed';
      ta.style.opacity = '0';
      document.body.appendChild(ta);
      ta.select();
      try { document.execCommand('copy'); done(); } catch (e) { /* noop */ }
      document.body.removeChild(ta);
    }
  }

  function esc(s) {
    return String(s).replace(/[&<>"']/g, function (c) {
      return { '&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;', "'": '&#39;' }[c];
    });
  }

  function appSnippet(id) {
    return '& ([scriptblock]::Create((irm ' + INSTALL_SCRIPT_URL + '))) -App ' + id;
  }

  function cardHtml(app) {
    var tags = (app.tags || []).map(function (t) {
      return '<span class="tag">' + esc(t) + '</span>';
    }).join('');
    var repoUrl = 'https://github.com/' + app.repo;
    return '' +
      '<article class="card">' +
        '<div class="card-head"><h2>' + esc(app.name) + '</h2><span class="version">v' + esc(app.version) + '</span></div>' +
        '<div class="tagline">' + esc(app.tagline || '') + '</div>' +
        '<p class="desc">' + esc(app.description || '') + '</p>' +
        '<div class="tags">' + tags + '</div>' +
        '<div class="meta">' + esc(app.platform || '') + ' · ' + esc(app.license_model || '') + '</div>' +
        '<div class="card-actions">' +
          '<div class="snippet"><code>' + esc(appSnippet(app.id)) + '</code>' +
            '<button class="btn btn-ghost mini copy-snippet" type="button" data-cmd="' + esc(appSnippet(app.id)) + '">Copiar</button></div>' +
          '<div class="row">' +
            '<a class="btn btn-primary" href="' + esc(app.download_url) + '">Descargar .zip</a>' +
            '<a class="btn btn-ghost" href="' + esc(repoUrl) + '" target="_blank" rel="noopener">Repo</a>' +
          '</div>' +
        '</div>' +
      '</article>';
  }

  function render(catalog) {
    if (catalog.patreon_url) patreonLink.href = catalog.patreon_url;
    if (catalog.github_user) footUser.textContent = catalog.github_user;
    grid.innerHTML = (catalog.apps || []).map(cardHtml).join('');

    grid.querySelectorAll('.copy-snippet').forEach(function (btn) {
      btn.addEventListener('click', function () {
        copyText(btn.getAttribute('data-cmd'), btn);
      });
    });
  }

  document.getElementById('copy-install').addEventListener('click', function () {
    copyText(INSTALL_CMD, this);
  });

  fetch('catalog.json', { cache: 'no-store' })
    .then(function (r) {
      if (!r.ok) throw new Error('HTTP ' + r.status);
      return r.json();
    })
    .then(render)
    .catch(function (err) {
      loading.textContent = 'No se pudo cargar catalog.json (' + err.message + '). Sírvelo por HTTP, no file://.';
      loading.style.color = '#e07070';
    });
})();
