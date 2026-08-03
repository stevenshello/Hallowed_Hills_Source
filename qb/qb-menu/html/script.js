let buttonParams = [];
let menuItems = [];
let activeIndex = -1;
let visibleButtonIds = [];

const RESOURCE = typeof GetParentResourceName === 'function' ? GetParentResourceName() : 'qb-menu';
const INVENTORY_IMAGE_BASES = [
    'nui://qb-inventory/html/images/',
    'https://cfx-nui-qb-inventory/html/images/',
    'nui://lj-inventory/html/images/',
    'https://cfx-nui-lj-inventory/html/images/',
    'nui://ps-inventory/html/images/',
    'https://cfx-nui-ps-inventory/html/images/'
];

const $ = (selector) => document.querySelector(selector);
const $$ = (selector) => Array.from(document.querySelectorAll(selector));

const normalizeText = (value, fallback = '') => {
    if (value === null || value === undefined) return fallback;
    return String(value);
};

const escapeHtml = (value) => normalizeText(value)
    .replace(/&/g, '&amp;')
    .replace(/</g, '&lt;')
    .replace(/>/g, '&gt;')
    .replace(/"/g, '&quot;')
    .replace(/'/g, '&#039;');

const safeJsonAttribute = (value) => escapeHtml(encodeURIComponent(JSON.stringify(value)));

const isDirectSource = (value = '') => {
    const src = normalizeText(value).trim();
    return src.startsWith('http://') ||
        src.startsWith('https://') ||
        src.startsWith('nui://') ||
        src.startsWith('./') ||
        src.startsWith('../') ||
        src.startsWith('/') ||
        src.startsWith('data:image/');
};

const isLikelyIconClass = (value = '') => {
    const icon = normalizeText(value).trim();
    return icon.startsWith('fa ') ||
        icon.startsWith('fas ') ||
        icon.startsWith('far ') ||
        icon.startsWith('fab ') ||
        icon.startsWith('fa-') ||
        icon.includes(' fa-');
};

const hasImageExtension = (value = '') => /\.(png|jpe?g|webp|gif|svg)$/i.test(normalizeText(value).trim());

const asPlainValue = (value) => {
    if (value === null || value === undefined || value === '') return '';
    if (typeof value === 'string' || typeof value === 'number') return normalizeText(value).trim();
    return '';
};

const pickFrom = (obj, keys = []) => {
    if (!obj || typeof obj !== 'object') return '';
    for (const key of keys) {
        const value = asPlainValue(obj[key]);
        if (value) return value;
    }
    return '';
};

const getArgs = (item = {}) => {
    if (item.args && typeof item.args === 'object') return item.args;
    if (item.params && item.params.args && typeof item.params.args === 'object') return item.params.args;
    return {};
};

const getNestedItem = (item = {}) => {
    const args = getArgs(item);
    if (item.item && typeof item.item === 'object') return item.item;
    if (item.itemData && typeof item.itemData === 'object') return item.itemData;
    if (args.item && typeof args.item === 'object') return args.item;
    if (args.itemData && typeof args.itemData === 'object') return args.itemData;
    if (args.data && args.data.item && typeof args.data.item === 'object') return args.data.item;
    return {};
};

const getItemName = (item = {}) => {
    const keys = ['item', 'itemName', 'item_name', 'name', 'id'];
    const top = pickFrom(item, keys);
    if (top && !isLikelyIconClass(top) && !top.includes('://')) return top;

    const nested = pickFrom(getNestedItem(item), keys);
    if (nested && !isLikelyIconClass(nested) && !nested.includes('://')) return nested;

    const args = pickFrom(getArgs(item), keys);
    if (args && !isLikelyIconClass(args) && !args.includes('://')) return args;

    return '';
};

const getDirectImage = (item = {}) => {
    const keys = ['image', 'img', 'picture', 'thumbnail', 'iconImage'];
    return pickFrom(item, keys) || pickFrom(getNestedItem(item), keys) || pickFrom(getArgs(item), keys);
};

const ensureImageFile = (value = '') => {
    const text = normalizeText(value).trim();
    if (!text) return '';
    return hasImageExtension(text) ? text : `${text}.png`;
};

const convertNuiToHttps = (src = '') => {
    const match = normalizeText(src).match(/^nui:\/\/([^/]+)\/(.+)$/i);
    if (!match) return '';
    return `https://cfx-nui-${match[1]}/${match[2]}`;
};

const unique = (items = []) => [...new Set(items.filter(Boolean))];

const getImageCandidates = (item = {}) => {
    const directImage = getDirectImage(item);
    const itemName = getItemName(item);
    const candidates = [];

    if (directImage) {
        const value = normalizeText(directImage).trim();
        if (isDirectSource(value)) {
            candidates.push(value);
            const httpsFallback = convertNuiToHttps(value);
            if (httpsFallback) candidates.push(httpsFallback);
        } else {
            const file = ensureImageFile(value);
            INVENTORY_IMAGE_BASES.forEach((base) => candidates.push(`${base}${file}`));
        }
    }

    if (itemName) {
        const file = ensureImageFile(itemName);
        INVENTORY_IMAGE_BASES.forEach((base) => candidates.push(`${base}${file}`));
    }

    return unique(candidates);
};

const renderFontIcon = (icon, isHeader = false) => {
    const value = normalizeText(icon).trim();
    if (!value || isDirectSource(value)) {
        return isHeader ? '<i class="fa-solid fa-layer-group"></i>' : '<i class="fa-solid fa-chevron-right"></i>';
    }

    if (isLikelyIconClass(value)) {
        return `<i class="${escapeHtml(value)}"></i>`;
    }

    return '<i class="fa-solid fa-cube"></i>';
};

const fallbackMediaHtml = (icon, isHeader = false) => renderFontIcon(icon, isHeader);

const renderMedia = (item = {}, isHeader = false) => {
    const imageCandidates = getImageCandidates(item);
    const icon = item.icon;

    if (imageCandidates.length && !isHeader) {
        return `
            <div class="mediaBox itemMedia hasImage" data-fallback="${escapeHtml(fallbackMediaHtml(icon, isHeader))}">
                <img class="itemImage" src="${escapeHtml(imageCandidates[0])}" alt="" loading="eager" data-candidates="${safeJsonAttribute(imageCandidates)}" data-candidate-index="0" />
            </div>
        `;
    }

    if (isDirectSource(icon)) {
        const iconCandidates = unique([icon, convertNuiToHttps(icon)]);
        return `
            <div class="mediaBox iconMedia hasImage" data-fallback="<i class=&quot;fa-solid fa-chevron-right&quot;></i>">
                <img class="itemImage" src="${escapeHtml(iconCandidates[0])}" alt="" loading="eager" data-candidates="${safeJsonAttribute(iconCandidates)}" data-candidate-index="0" />
            </div>
        `;
    }

    return `<div class="mediaBox iconMedia">${renderFontIcon(icon, isHeader)}</div>`;
};

const getPriceText = (item = {}) => {
    const args = getArgs(item);
    const nested = getNestedItem(item);
    const raw = item.price ?? item.cost ?? item.value ?? nested.price ?? nested.cost ?? nested.value ?? args.price ?? args.cost ?? args.value;
    if (raw === null || raw === undefined || raw === '') return '';
    if (typeof raw === 'number') return `$${raw.toLocaleString('en-US')}`;
    const text = normalizeText(raw).trim();
    return text.startsWith('$') ? text : `$${text}`;
};

const getCountText = (item = {}) => {
    const args = getArgs(item);
    const nested = getNestedItem(item);
    const raw = item.amount ?? item.count ?? item.qty ?? item.quantity ?? nested.amount ?? nested.count ?? nested.qty ?? nested.quantity ?? args.amount ?? args.count ?? args.qty ?? args.quantity;
    if (raw === null || raw === undefined || raw === '') return '';
    return `x${normalizeText(raw)}`;
};

const getStockText = (item = {}) => {
    const args = getArgs(item);
    const nested = getNestedItem(item);
    const raw = item.stock ?? nested.stock ?? args.stock;
    if (raw === null || raw === undefined || raw === '') return '';
    return `Stock ${normalizeText(raw)}`;
};

const renderMetaBadges = (item = {}, isMenuHeader = false) => {
    if (isMenuHeader) return '';

    const args = getArgs(item);
    const nested = getNestedItem(item);
    const badges = [];
    const price = getPriceText(item);
    const count = getCountText(item);
    const stock = getStockText(item);
    const category = item.category || item.type || nested.category || nested.type || args.category || args.type;

    if (price) badges.push(`<span class="metaBadge priceBadge">${escapeHtml(price)}</span>`);
    if (count) badges.push(`<span class="metaBadge countBadge">${escapeHtml(count)}</span>`);
    if (stock) badges.push(`<span class="metaBadge stockBadge">${escapeHtml(stock)}</span>`);
    if (category) badges.push(`<span class="metaBadge categoryBadge">${escapeHtml(category)}</span>`);

    return badges.length ? `<div class="metaRow">${badges.join('')}</div>` : '';
};

const setVisible = (state) => {
    const container = $('#container');
    if (!container) return;

    container.setAttribute('aria-hidden', state ? 'false' : 'true');

    if (state) {
        container.classList.add('is-mounted');
        requestAnimationFrame(() => container.classList.add('is-visible'));
    } else {
        container.classList.remove('is-visible');
        window.setTimeout(() => {
            if (!container.classList.contains('is-visible')) {
                container.classList.remove('is-mounted');
            }
        }, 180);
    }
};

const updateHeaderFromData = (data = []) => {
    const firstVisible = data.find((item) => item && !item.hidden);
    const firstHeader = data.find((item) => item && !item.hidden && item.isMenuHeader);
    const title = firstHeader?.header || firstVisible?.header || 'City Menu';
    const sub = firstHeader?.txt || firstHeader?.text || 'Select an option below';

    $('#contextTitle').textContent = normalizeText(title, 'City Menu');
    $('#contextSub').textContent = normalizeText(sub, 'Select an option below');
};

const showPreviewForElement = (target) => {
    const preview = $('#imageHover');
    const image = $('#image');
    if (!target || !preview || !image) return;

    const rawIndex = target.getAttribute('data-index');
    const item = menuItems[rawIndex];
    const candidates = item ? getImageCandidates(item) : [];

    if (candidates.length && !target.classList.contains('menuHeader')) {
        image.src = candidates[0];
        image.dataset.candidates = encodeURIComponent(JSON.stringify(candidates));
        image.dataset.candidateIndex = '0';
        preview.classList.add('is-visible');
    } else {
        preview.classList.remove('is-visible');
        image.removeAttribute('src');
        image.removeAttribute('data-candidates');
    }
};

const refreshActiveButton = () => {
    $$('.menuItem').forEach((item) => item.classList.remove('active'));

    if (activeIndex < 0 || activeIndex >= visibleButtonIds.length) {
        const preview = $('#imageHover');
        if (preview) preview.classList.remove('is-visible');
        return;
    }

    const target = document.getElementById(visibleButtonIds[activeIndex]);
    if (!target) return;

    target.classList.add('active');
    target.scrollIntoView({ block: 'nearest', behavior: 'smooth' });
    showPreviewForElement(target);
};

const moveActive = (direction) => {
    if (!visibleButtonIds.length) return;

    if (activeIndex === -1) {
        activeIndex = direction > 0 ? 0 : visibleButtonIds.length - 1;
    } else {
        activeIndex = (activeIndex + direction + visibleButtonIds.length) % visibleButtonIds.length;
    }

    refreshActiveButton();
};

const setupImageFallbacks = () => {
    $$('.itemImage, #image').forEach((image) => {
        image.onerror = () => {
            let candidates = [];
            try {
                candidates = JSON.parse(decodeURIComponent(image.dataset.candidates || '%5B%5D'));
            } catch (e) {
                candidates = [];
            }

            const currentIndex = parseInt(image.dataset.candidateIndex || '0', 10);
            const nextIndex = Number.isNaN(currentIndex) ? 1 : currentIndex + 1;

            if (nextIndex < candidates.length) {
                image.dataset.candidateIndex = String(nextIndex);
                image.src = candidates[nextIndex];
                return;
            }

            const parent = image.parentElement;
            if (parent && parent.classList.contains('mediaBox')) {
                parent.classList.remove('hasImage');
                parent.innerHTML = parent.dataset.fallback || '<i class="fa-solid fa-cube"></i>';
            } else {
                image.removeAttribute('src');
            }
        };
    });
};

const getButtonRender = ({ id, index, item, header, message, isMenuHeader, isDisabled, hotkey }) => {
    const itemClass = isMenuHeader ? 'menuHeader' : 'menuAction';
    const disabledClass = isDisabled ? 'is-disabled' : '';
    const hasItemImage = getImageCandidates(item).length && !isMenuHeader ? 'withItemImage' : '';
    const actionPill = isMenuHeader ? 'SECTION' : isDisabled ? 'LOCKED' : 'OPEN';
    const safeHeader = escapeHtml(header || 'Option');
    const safeMessage = message ? escapeHtml(message) : '';
    const metaBadges = renderMetaBadges(item, isMenuHeader);

    return `
        <div class="menuItem ${itemClass} ${disabledClass} ${hasItemImage}" id="${id}" data-index="${index}">
            <div class="hotkey">${hotkey}</div>
            ${renderMedia(item, isMenuHeader)}
            <div class="menuCopy">
                <div class="header">${safeHeader}</div>
                ${safeMessage ? `<div class="text">${safeMessage}</div>` : ''}
                ${metaBadges}
            </div>
            <div class="actionPill">${actionPill}</div>
        </div>
    `;
};

const wireMenuEvents = () => {
    setupImageFallbacks();

    $$('.menuItem').forEach((item) => {
        item.addEventListener('click', () => {
            if (!item.classList.contains('menuHeader') && !item.classList.contains('is-disabled')) {
                postData(item.getAttribute('data-index'));
            }
        });

        item.addEventListener('mouseenter', () => {
            const targetId = item.getAttribute('id');
            activeIndex = visibleButtonIds.indexOf(targetId);
            refreshActiveButton();
        });
    });
};

const openMenu = (data = []) => {
    let html = '';
    let hotkeyNumber = 1;
    buttonParams = [];
    menuItems = [];
    visibleButtonIds = [];
    activeIndex = -1;

    updateHeaderFromData(data);

    data.forEach((item, index) => {
        if (!item || item.hidden) return;

        const id = `button-${index}`;
        const header = normalizeText(item.header, 'Option');
        const message = normalizeText(item.txt || item.text, '');
        const isMenuHeader = !!item.isMenuHeader;
        const isDisabled = !!item.disabled;
        const hotkey = isMenuHeader ? '◆' : String(hotkeyNumber).padStart(2, '0');

        menuItems[index] = item;
        if (item.params) buttonParams[index] = item.params;
        if (!isMenuHeader && !isDisabled) {
            visibleButtonIds.push(id);
            hotkeyNumber += 1;
        }

        html += getButtonRender({ id, index, item, header, message, isMenuHeader, isDisabled, hotkey });
    });

    $('#buttons').innerHTML = html;
    wireMenuEvents();
    setVisible(true);

    if (visibleButtonIds.length) {
        activeIndex = 0;
        refreshActiveButton();
    }
};

const closeMenu = () => {
    const buttons = $('#buttons');
    if (buttons) buttons.innerHTML = '';

    const preview = $('#imageHover');
    if (preview) preview.classList.remove('is-visible');

    buttonParams = [];
    menuItems = [];
    visibleButtonIds = [];
    activeIndex = -1;
    setVisible(false);
};

const postNui = (endpoint, payload = {}) => {
    fetch(`https://${RESOURCE}/${endpoint}`, {
        method: 'POST',
        headers: { 'Content-Type': 'application/json; charset=UTF-8' },
        body: JSON.stringify(payload)
    }).catch(() => {});
};

const postData = (id) => {
    const parsed = parseInt(id, 10);
    if (Number.isNaN(parsed)) return;

    postNui('clickedButton', parsed + 1);
    closeMenu();
};

const cancelMenu = () => {
    postNui('closeMenu');
    closeMenu();
};

window.addEventListener('message', (event) => {
    const data = event.data || {};

    switch (data.action) {
        case 'OPEN_MENU':
        case 'SHOW_HEADER':
            openMenu(Array.isArray(data.data) ? data.data : []);
            break;
        case 'CLOSE_MENU':
            closeMenu();
            break;
        default:
            break;
    }
});

document.addEventListener('keyup', (event) => {
    if (!$('#container')?.classList.contains('is-mounted')) return;

    if (event.key === 'Escape') {
        cancelMenu();
        return;
    }

    if (event.key === 'ArrowDown') {
        moveActive(1);
        return;
    }

    if (event.key === 'ArrowUp') {
        moveActive(-1);
        return;
    }

    if (event.key === 'Enter' && activeIndex >= 0 && visibleButtonIds[activeIndex]) {
        const target = document.getElementById(visibleButtonIds[activeIndex]);
        if (target) postData(target.getAttribute('data-index'));
    }
});
