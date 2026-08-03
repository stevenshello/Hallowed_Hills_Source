(() => {
    const escapeHtml = (value) => String(value ?? '')
        .replace(/&/g, '&amp;').replace(/</g, '&lt;').replace(/>/g, '&gt;')
        .replace(/"/g, '&quot;').replace(/'/g, '&#39;');

    const overlay = document.createElement('div');
    overlay.id = 'identity-card-overlay';
    overlay.innerHTML = `
        <section class="identity-card-shell" aria-label="Player identification">
            <aside class="identity-portrait">
                <canvas class="portrait-mugshot" width="240" height="320" style="display: none;"></canvas>
                <svg class="portrait-avatar" viewBox="0 0 320 480" role="img" aria-label="Character portrait placeholder"><circle class="head" cx="160" cy="135" r="83"/><path class="body" d="M38 472c9-148 61-220 122-220s113 72 122 220Z"/></svg>
                <span class="portrait-stamp">CHARACTER RECORD</span>
            </aside>
            <main class="identity-details">
                <div class="identity-topline"><span data-field="documentType"></span><span class="identity-place">STATE OF SAN ANDREAS<br>OFFICIAL RECORD</span></div>
                <h1 class="identity-name" data-field="name"></h1>
                <div class="identity-grid">
                    <div class="identity-field"><span class="identity-label">Citizen ID</span><span class="identity-value" data-field="citizenid"></span></div>
                    <div class="identity-field"><span class="identity-label">Date of birth</span><span class="identity-value" data-field="birthdate"></span></div>
                    <div class="identity-field"><span class="identity-label">Gender</span><span class="identity-value" data-field="gender"></span></div>
                    <div class="identity-field"><span class="identity-label">Nationality</span><span class="identity-value" data-field="nationality"></span></div>
                    <div class="identity-field"><span class="identity-label">Occupation</span><span class="identity-value" data-field="job"></span></div>
                    <div class="identity-field"><span class="identity-label">Rank</span><span class="identity-value" data-field="rank"></span></div>
                    <div class="identity-field identity-field--wide"><span class="identity-label">Active licenses</span><span class="identity-value" data-field="licenses"></span></div>
                </div>
                <div class="identity-footer"><span>Presented for verification</span><span data-field="citizenid"></span></div>
            </main>
        </section>`;
    document.body.appendChild(overlay);

    const mugshotCanvas = overlay.querySelector('.portrait-mugshot');
    const svgAvatar = overlay.querySelector('.portrait-avatar');
    const ctx = mugshotCanvas ? mugshotCanvas.getContext('2d') : null;

    const setCard = (card) => {
        overlay.querySelectorAll('[data-field]').forEach((node) => {
            node.innerHTML = escapeHtml(card[node.dataset.field] || 'Not recorded');
        });

        // Try to load mugshot texture if provided
        if (card.mugshot && ctx) {
            const img = new Image();
            img.crossOrigin = 'anonymous';
            
            img.onload = () => {
                ctx.clearRect(0, 0, mugshotCanvas.width, mugshotCanvas.height);
                ctx.drawImage(img, 0, 0, mugshotCanvas.width, mugshotCanvas.height);
                mugshotCanvas.style.display = 'block';
                svgAvatar.style.display = 'none';
            };
            
            img.onerror = () => {
                console.log('[ID Card] Failed to load mugshot, using placeholder');
                mugshotCanvas.style.display = 'none';
                svgAvatar.style.display = 'block';
            };
            
            // Try various formats for the texture
            if (card.mugshot.startsWith('http') || card.mugshot.startsWith('nui://')) {
                img.src = card.mugshot;
            } else {
                // Assume it's a game texture dictionary name
                img.src = `https://nui-img/${card.mugshot}/${card.mugshot}`;
            }
        } else {
            mugshotCanvas.style.display = 'none';
            svgAvatar.style.display = 'block';
        }

        overlay.classList.add('visible');
    };
    
    window.addEventListener('message', (event) => {
        const message = event.data || {};
        if (message.action === 'showIdentityCard') setCard(message.card || {});
        if (message.action === 'hideIdentityCard') {
            overlay.classList.remove('visible');
            if (ctx) {
                ctx.clearRect(0, 0, mugshotCanvas.width, mugshotCanvas.height);
            }
        }
    });
})();
