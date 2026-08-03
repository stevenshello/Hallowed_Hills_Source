document.addEventListener('DOMContentLoaded', () => {
    const config = {
        StandardEyeIcon: 'fas fa-eye',
        StandardColor: 'var(--hh-text, #fff7ff)',
        SuccessColor: '#ffffff',
    };

    const RESOURCE = typeof GetParentResourceName === 'function' ? GetParentResourceName() : 'qb-target';
    const targetWrapper = document.getElementById('target-wrapper');
    const targetEye = document.getElementById('target-eye');
    const targetLabel = document.getElementById('target-label');

    const iconMap = [
        [['truck', 'shipping-fast'], '🚚'],
        [['car', 'vehicle', 'taxi', 'bus'], '🚗'],
        [['trailer'], '▰'],
        [['warehouse', 'box', 'boxes', 'package', 'dolly'], '📦'],
        [['money', 'dollar', 'cash', 'credit-card', 'wallet'], '$'],
        [['key', 'lock', 'unlock'], '🔑'],
        [['wrench', 'tool', 'hammer', 'screwdriver'], '🔧'],
        [['gas', 'fuel', 'oil'], '⛽'],
        [['user', 'person', 'ped', 'id-card'], '👤'],
        [['users', 'people', 'group'], '👥'],
        [['briefcase', 'job', 'clipboard', 'list'], '▣'],
        [['map', 'location', 'marker', 'route', 'compass'], '◆'],
        [['door', 'home', 'house', 'building'], '⌂'],
        [['phone', 'radio'], '☎'],
        [['heart', 'medkit', 'hospital'], '+'],
        [['shield', 'police', 'badge'], '★'],
        [['gun', 'weapon'], '⚠'],
        [['food', 'burger', 'utensils'], '♨'],
        [['eye', 'target', 'crosshairs', 'bullseye'], '◉'],
        [['hand', 'grab', 'pickup'], '✋'],
        [['play', 'start'], '▶'],
        [['stop', 'xmark', 'times'], '×'],
        [['check', 'circle-check'], '✓'],
        [['info', 'question'], 'i'],
    ];

    const normalize = (value, fallback = '') => {
        if (value === null || value === undefined) return fallback;
        return String(value);
    };

    const iconToSymbol = (icon = '') => {
        const text = normalize(icon).toLowerCase();
        for (const [needles, symbol] of iconMap) {
            if (needles.some((needle) => text.includes(needle))) return symbol;
        }
        return '›';
    };

    const clearOptions = () => {
        targetLabel.replaceChildren();
        targetWrapper.classList.remove('has-options');
    };

    const setEyeIcon = (icon = config.StandardEyeIcon) => {
        targetEye.className = 'hh-eye';
        if (icon) targetEye.classList.add(...normalize(icon).split(/\s+/).filter(Boolean));
        targetEye.dataset.symbol = iconToSymbol(icon || config.StandardEyeIcon);
    };

    const postNui = (eventName, payload = '') => {
        fetch(`https://${RESOURCE}/${eventName}`, {
            method: 'POST',
            headers: { 'Content-Type': 'application/json; charset=UTF-8' },
            body: payload === '' ? '' : JSON.stringify(payload),
        }).catch((error) => console.error(`[qb-target HH UI] ${eventName} failed:`, error));
    };

    const revealOptions = () => {
        if (targetLabel.children.length > 0) {
            targetWrapper.classList.add('has-options');
            requestAnimationFrame(() => targetWrapper.classList.add('is-visible'));
        } else {
            targetWrapper.classList.remove('has-options');
        }
    };

    function OpenTarget() {
        clearOptions();
        setEyeIcon(config.StandardEyeIcon);
        targetEye.style.color = config.StandardColor;
        targetEye.classList.remove('target-success');
        targetWrapper.classList.add('is-open');
        targetWrapper.setAttribute('aria-hidden', 'false');
        requestAnimationFrame(() => targetWrapper.classList.add('is-visible'));
    }

    function CloseTarget() {
        clearOptions();
        targetWrapper.classList.remove('is-visible', 'is-open');
        targetWrapper.setAttribute('aria-hidden', 'true');
        targetEye.classList.remove('target-success');
        setEyeIcon(config.StandardEyeIcon);
    }

    function createTargetOption(index, itemData) {
        if (!itemData) return;

        const slot = Number(index) + 1;
        const label = normalize(itemData.label, 'Interact');
        const icon = normalize(itemData.icon || itemData.targeticon || 'fas fa-chevron-right');

        const targetOption = document.createElement('button');
        targetOption.type = 'button';
        targetOption.id = `target-option-${slot}`;
        targetOption.className = 'target-option';
        targetOption.dataset.targetIndex = String(slot);

        const iconBox = document.createElement('span');
        iconBox.className = 'target-option-icon';
        iconBox.textContent = iconToSymbol(icon);
        iconBox.setAttribute('aria-hidden', 'true');

        const labelBox = document.createElement('span');
        labelBox.className = 'target-option-label';
        labelBox.textContent = label;

        const actionPill = document.createElement('span');
        actionPill.className = 'target-option-pill';
        actionPill.textContent = 'Select';

        targetOption.append(iconBox, labelBox, actionPill);
        targetLabel.appendChild(targetOption);
    }

    function FoundTarget(item = {}) {
        if (item.data) setEyeIcon(item.data);
        targetEye.style.color = config.SuccessColor;
        targetEye.classList.add('target-success');
        targetLabel.replaceChildren();

        for (const [index, itemData] of Object.entries(item.options || {})) {
            createTargetOption(index, itemData);
        }

        revealOptions();
    }

    function ValidTarget(item = {}) {
        targetLabel.replaceChildren();

        for (const [index, itemData] of Object.entries(item.data || {})) {
            createTargetOption(index, itemData);
        }

        revealOptions();
    }

    function LeftTarget() {
        clearOptions();
        targetEye.style.color = config.StandardColor;
        targetEye.classList.remove('target-success');
        setEyeIcon(config.StandardEyeIcon);
    }

    function handleMouseDown(event) {
        if (event.button === 0) {
            const option = event.target.closest('[data-target-index]');
            if (option) {
                postNui('selectTarget', option.dataset.targetIndex);
                clearOptions();
            }
        }

        if (event.button === 2) {
            LeftTarget();
            postNui('leftTarget');
        }
    }

    function handleKeyDown(event) {
        if (event.key === 'Escape' || event.key === 'Backspace') {
            CloseTarget();
            postNui('closeTarget');
        }
    }

    window.addEventListener('message', (event) => {
        switch (event.data.response) {
            case 'openTarget':
                OpenTarget();
                break;
            case 'closeTarget':
                CloseTarget();
                break;
            case 'foundTarget':
                FoundTarget(event.data);
                break;
            case 'validTarget':
                ValidTarget(event.data);
                break;
            case 'leftTarget':
                LeftTarget();
                break;
            default:
                break;
        }
    });

    window.addEventListener('mousedown', handleMouseDown);
    window.addEventListener('keydown', handleKeyDown);

    window.addEventListener('unload', () => {
        window.removeEventListener('mousedown', handleMouseDown);
        window.removeEventListener('keydown', handleKeyDown);
    });
});
