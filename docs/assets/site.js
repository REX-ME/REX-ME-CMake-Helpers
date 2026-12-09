(function () {
    'use strict';

    var root = document.documentElement;
    var NAV = window.RCM_NAV || [];
    var page = location.pathname.split('/').pop() || 'index.html';
    var wide = window.matchMedia('(min-width: 960px)');

    var ICONS = {
        menu: '<line x1="3" y1="6" x2="21" y2="6"/><line x1="3" y1="12" x2="21" y2="12"/><line x1="3" y1="18" x2="21" y2="18"/>',
        moon: '<path d="M21 12.79A9 9 0 1 1 11.21 3 7 7 0 0 0 21 12.79z"/>',
        sun: '<circle cx="12" cy="12" r="5"/><line x1="12" y1="1" x2="12" y2="3"/><line x1="12" y1="21" x2="12" y2="23"/><line x1="4.22" y1="4.22" x2="5.64" y2="5.64"/><line x1="18.36" y1="18.36" x2="19.78" y2="19.78"/><line x1="1" y1="12" x2="3" y2="12"/><line x1="21" y1="12" x2="23" y2="12"/><line x1="4.22" y1="19.78" x2="5.64" y2="18.36"/><line x1="18.36" y1="5.64" x2="19.78" y2="4.22"/>',
        chevron: '<polyline points="9 18 15 12 9 6"/>'
    };

    function icon(name, cls) {
        return '<svg class="icon ' + (cls || '') + '" viewBox="0 0 24 24" fill="none" stroke="currentColor" ' +
            'stroke-width="2" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true">' + ICONS[name] + '</svg>';
    }

    function el(tag, cls, html) {
        var node = document.createElement(tag);
        if (cls) node.className = cls;
        if (html) node.innerHTML = html;
        return node;
    }

    function esc(text) {
        return text.replace(/&/g, '&amp;').replace(/</g, '&lt;').replace(/>/g, '&gt;');
    }

    function load(key, fallback) {
        try {
            var value = localStorage.getItem(key);
            return value === null ? fallback : value;
        } catch (e) {
            return fallback;
        }
    }

    function save(key, value) {
        try { localStorage.setItem(key, value); } catch (e) {}
    }

    function buildTopbar() {
        document.getElementById('topbar').innerHTML =
            '<button class="icon-btn" id="menu-toggle" type="button" aria-controls="sidebar" aria-label="Toggle navigation">' + icon('menu') + '</button>' +
            '<a class="brand" href="index.html"><span class="brand-mark">RCM</span><span class="brand-text">REX-ME CMake Helpers</span></a>' +
            '<span class="spacer"></span>' +
            '<button class="icon-btn" id="theme-toggle" type="button">' + icon('moon', 'icon-moon') + icon('sun', 'icon-sun') + '</button>';
    }

    function initTheme() {
        var button = document.getElementById('theme-toggle');

        function label() {
            var next = root.getAttribute('data-theme') === 'dark' ? 'light' : 'dark';
            button.setAttribute('aria-label', 'Switch to ' + next + ' mode');
            button.title = 'Switch to ' + next + ' mode';
        }

        button.addEventListener('click', function () {
            var next = root.getAttribute('data-theme') === 'dark' ? 'light' : 'dark';
            root.setAttribute('data-theme', next);
            save('rcm-theme', next);
            label();
        });
        label();
    }

    function initSidebar() {
        var menu = document.getElementById('menu-toggle');
        var nav = document.getElementById('sidebar');
        var backdrop = document.getElementById('backdrop');

        function setSidebar(open, persist) {
            root.setAttribute('data-sidebar', open ? 'open' : 'closed');
            menu.setAttribute('aria-expanded', String(open));
            if (persist && wide.matches) save('rcm-sidebar', open ? 'open' : 'closed');
        }

        menu.addEventListener('click', function () {
            setSidebar(root.getAttribute('data-sidebar') !== 'open', true);
        });
        backdrop.addEventListener('click', function () { setSidebar(false, false); });
        document.addEventListener('keydown', function (e) {
            if (e.key === 'Escape' && !wide.matches) setSidebar(false, false);
        });
        nav.addEventListener('click', function (e) {
            if (!wide.matches && e.target.closest('a')) setSidebar(false, false);
        });
        wide.addEventListener('change', function () {
            setSidebar(wide.matches && load('rcm-sidebar', 'open') !== 'closed', false);
        });
        setSidebar(root.getAttribute('data-sidebar') === 'open', false);
    }

    function buildNav() {
        var nav = document.getElementById('sidebar');
        var state = {};
        try { state = JSON.parse(load('rcm-nav', '{}')) || {}; } catch (e) { state = {}; }

        function remember(key, open) {
            state[key] = open;
            save('rcm-nav', JSON.stringify(state));
        }

        function wanted(key, fallback) {
            return Object.prototype.hasOwnProperty.call(state, key) ? !!state[key] : fallback;
        }

        function bind(button, sub, key, open) {
            function set(value, persist) {
                button.setAttribute('aria-expanded', String(value));
                sub.classList.toggle('open', value);
                sub.inert = !value;
                if (persist) remember(key, value);
            }
            button.addEventListener('click', function () {
                set(!sub.classList.contains('open'), true);
            });
            set(open, false);
        }

        function collapsible(inner) {
            var sub = el('div', 'nav-sub');
            var wrap = el('div', 'nav-sub-inner');
            wrap.appendChild(inner);
            sub.appendChild(wrap);
            return sub;
        }

        function buildItem(item, groupTitle) {
            var li = el('li', 'nav-item');
            var current = item.href === page;
            var row = el('div', 'nav-row');
            var link = el('a', 'nav-link' + (current ? ' active' : ''), esc(item.title));
            link.href = item.href;
            if (current) link.setAttribute('aria-current', 'page');
            row.appendChild(link);
            li.appendChild(row);

            if (item.children && item.children.length) {
                var toggle = el('button', 'nav-chevron', icon('chevron', 'chev'));
                toggle.type = 'button';
                toggle.setAttribute('aria-label', 'Toggle sections of ' + item.title);
                row.appendChild(toggle);

                var list = el('ul', 'nav-list nav-children');
                item.children.forEach(function (child) {
                    var childItem = el('li');
                    var childLink = el('a', 'nav-link nav-child', esc(child.title));
                    childLink.href = item.href + '#' + child.id;
                    childItem.appendChild(childLink);
                    list.appendChild(childItem);
                });
                var sub = collapsible(list);
                li.appendChild(sub);
                bind(toggle, sub, groupTitle + '/' + item.title, current || wanted(groupTitle + '/' + item.title, false));
            }
            return li;
        }

        NAV.forEach(function (group) {
            var section = el('section', 'nav-group');
            var title = el('button', 'nav-group-title', '<span>' + esc(group.title) + '</span>' + icon('chevron', 'chev'));
            title.type = 'button';

            var list = el('ul', 'nav-list');
            group.items.forEach(function (item) { list.appendChild(buildItem(item, group.title)); });
            var sub = collapsible(list);

            section.appendChild(title);
            section.appendChild(sub);
            nav.appendChild(section);

            var containsCurrent = group.items.some(function (item) { return item.href === page; });
            bind(title, sub, group.title, containsCurrent || wanted(group.title, true));
        });
    }

    function initScrollSpy() {
        var items = [];
        [].forEach.call(document.querySelectorAll('.nav-child'), function (link) {
            var parts = link.getAttribute('href').split('#');
            if (parts[0] !== page) return;
            var heading = document.getElementById(parts[1]);
            if (heading) items.push({ link: link, heading: heading });
        });
        if (!items.length) return;

        function update() {
            var current = null;
            items.forEach(function (item) {
                if (item.heading.getBoundingClientRect().top <= 90) current = item;
            });
            items.forEach(function (item) { item.link.classList.toggle('active', item === current); });
        }

        var ticking = false;
        window.addEventListener('scroll', function () {
            if (ticking) return;
            ticking = true;
            requestAnimationFrame(function () { ticking = false; update(); });
        }, { passive: true });
        update();
    }

    var RULES = {
        cmake: /(#\[\[[\s\S]*?\]\])|(#[^\n]*)|("(?:\\[\s\S]|[^"\\])*")|(\$\{[^}\n]*\}|\$<[A-Z_]+[:>])|(\b[A-Za-z_][A-Za-z0-9_]*(?=\())|(\b[A-Z][A-Z0-9_]{2,}\b)/g,
        sh: /(#[^\n]*)|("(?:\\[\s\S]|[^"\\])*"|'[^']*')/g
    };
    var CLASSES = {
        cmake: ['c', 'c', 's', 'v', 'f', 'k'],
        sh: ['c', 's']
    };

    function highlight(code, lang) {
        var rule = RULES[lang];
        if (!rule) return;
        var classes = CLASSES[lang];
        var text = code.textContent;
        var out = '';
        var last = 0;
        var match;
        rule.lastIndex = 0;
        while ((match = rule.exec(text)) !== null) {
            var group = 1;
            while (match[group] === undefined) group++;
            out += esc(text.slice(last, match.index));
            out += '<span class="t-' + classes[group - 1] + '">' + esc(match[0]) + '</span>';
            last = match.index + match[0].length;
        }
        code.innerHTML = out + esc(text.slice(last));
    }

    function enhanceCode() {
        [].forEach.call(document.querySelectorAll('pre > code'), function (code) {
            var match = /language-(\w+)/.exec(code.className);
            highlight(code, match ? match[1] : 'text');
        });
    }

    function addAnchors() {
        [].forEach.call(document.querySelectorAll('.doc h2[id], .doc h3[id]'), function (heading) {
            var anchor = el('a', 'anchor', '#');
            anchor.href = '#' + heading.id;
            anchor.setAttribute('aria-label', 'Link to this section');
            heading.appendChild(anchor);
        });
    }

    buildTopbar();
    initTheme();
    buildNav();
    initSidebar();
    enhanceCode();
    addAnchors();
    initScrollSpy();

    requestAnimationFrame(function () {
        requestAnimationFrame(function () { root.classList.add('ready'); });
    });
})();