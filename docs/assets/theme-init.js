(function () {
    var root = document.documentElement;
    var theme = null;
    var sidebar = null;
    try {
        theme = localStorage.getItem('rcm-theme');
        sidebar = localStorage.getItem('rcm-sidebar');
    } catch (e) {}

    if (theme !== 'light' && theme !== 'dark') {
        theme = window.matchMedia && matchMedia('(prefers-color-scheme: dark)').matches ? 'dark' : 'light';
    }
    root.setAttribute('data-theme', theme);

    var wide = window.matchMedia && matchMedia('(min-width: 960px)').matches;
    root.setAttribute('data-sidebar', wide && sidebar !== 'closed' ? 'open' : 'closed');
})();