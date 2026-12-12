(function () {
  var STORAGE_KEY = "novelscore-theme";
  var LIGHT_BG = "#FAF8F3";
  var DARK_BG = "#131417";
  var root = document.documentElement;
  var saved = null;

  try {
    saved = localStorage.getItem(STORAGE_KEY);
  } catch (e) {}

  if (saved === "light" || saved === "dark") {
    root.dataset.theme = saved;
  }

  function effectiveTheme() {
    if (root.dataset.theme === "light" || root.dataset.theme === "dark") {
      return root.dataset.theme;
    }
    return window.matchMedia && window.matchMedia("(prefers-color-scheme: dark)").matches
      ? "dark"
      : "light";
  }

  function syncBrowserChrome() {
    var isDark = effectiveTheme() === "dark";
    var color = isDark ? DARK_BG : LIGHT_BG;

    root.style.colorScheme = isDark ? "dark" : "light";
    root.style.backgroundColor = color;

    var head = document.head;
    if (!head) return;

    var colorSchemeMeta = head.querySelector('meta[name="color-scheme"]');
    if (colorSchemeMeta) {
      if (root.dataset.theme === "light" || root.dataset.theme === "dark") {
        colorSchemeMeta.setAttribute("content", root.dataset.theme);
      } else {
        colorSchemeMeta.setAttribute("content", "light dark");
      }
    }

    var existingThemeMetas = head.querySelectorAll('meta[name="theme-color"]');
    for (var i = 0; i < existingThemeMetas.length; i++) {
      existingThemeMetas[i].parentNode.removeChild(existingThemeMetas[i]);
    }

    var meta = document.createElement("meta");
    meta.name = "theme-color";
    meta.content = color;
    head.appendChild(meta);
  }

  function updateButton(btn) {
    var isDark = effectiveTheme() === "dark";
    btn.setAttribute("aria-pressed", String(isDark));
    btn.innerHTML = isDark
      ? '<svg width="14" height="14" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"><circle cx="12" cy="12" r="5"/><line x1="12" y1="1" x2="12" y2="3"/><line x1="12" y1="21" x2="12" y2="23"/><line x1="4.22" y1="4.22" x2="5.64" y2="5.64"/><line x1="18.36" y1="18.36" x2="19.78" y2="19.78"/><line x1="1" y1="12" x2="3" y2="12"/><line x1="21" y1="12" x2="23" y2="12"/><line x1="4.22" y1="19.78" x2="5.64" y2="18.36"/><line x1="18.36" y1="5.64" x2="19.78" y2="4.22"/></svg><span>Light</span>'
      : '<svg width="14" height="14" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true"><path d="M21 12.79A9 9 0 1 1 11.21 3 7 7 0 0 0 21 12.79z"/></svg><span>Dark</span>';
  }

  syncBrowserChrome();

  if (window.matchMedia) {
    var mediaQuery = window.matchMedia("(prefers-color-scheme: dark)");
    var onSystemThemeChange = function () {
      if (root.dataset.theme !== "light" && root.dataset.theme !== "dark") {
        syncBrowserChrome();
        var btn = document.getElementById("theme-toggle");
        if (btn) updateButton(btn);
      }
    };
    if (mediaQuery.addEventListener) {
      mediaQuery.addEventListener("change", onSystemThemeChange);
    } else if (mediaQuery.addListener) {
      mediaQuery.addListener(onSystemThemeChange);
    }
  }

  document.addEventListener("DOMContentLoaded", function () {
    syncBrowserChrome();
    var btn = document.getElementById("theme-toggle");
    if (!btn) return;
    updateButton(btn);
    btn.addEventListener("click", function () {
      var next = effectiveTheme() === "dark" ? "light" : "dark";
      root.dataset.theme = next;
      try {
        localStorage.setItem(STORAGE_KEY, next);
      } catch (e) {}
      syncBrowserChrome();
      updateButton(btn);
    });
  });
})();
