const app = document.getElementById('app');
const list = document.getElementById('list');
const closeBtn = document.getElementById('closeBtn');

let tickets = [];
let messageText = '';

const post = async (event, payload = {}) => {
    const resource = typeof GetParentResourceName === 'function' ? GetParentResourceName() : 'qb-cityhall';
    const res = await fetch(`https://${resource}/${event}`, {
        method: 'POST',
        headers: { 'Content-Type': 'application/json; charset=UTF-8' },
        body: JSON.stringify(payload),
    });
    return res.json();
};

const safe = (value) => String(value ?? '')
    .replace(/&/g, '&amp;')
    .replace(/</g, '&lt;')
    .replace(/>/g, '&gt;')
    .replace(/"/g, '&quot;')
    .replace(/'/g, '&#39;');

const render = () => {
    if (!tickets.length) {
        list.innerHTML = `
            ${messageText ? `<p class="message">${safe(messageText)}</p>` : ''}
            <div class="empty">You do not have any tickets right now.</div>
        `;
        return;
    }

    const rows = tickets.map((t) => `
        <tr>
            <td>#${safe(t.id)}</td>
            <td>${safe(t.reason)}</td>
            <td>$${safe(t.amount)}</td>
            <td>${safe(t.officer_name || 'Unknown')}</td>
            <td><span class="status ${safe(t.status || 'unpaid')}">${safe(t.status || 'unpaid')}</span></td>
            <td>${safe(t.issued_at || '')}</td>
            <td>
                ${t.status === 'unpaid' ? `<button class="btn-pay" data-ticket-id="${safe(t.id)}">Pay</button>` : ''}
            </td>
        </tr>
    `).join('');

    list.innerHTML = `
        ${messageText ? `<p class="message">${safe(messageText)}</p>` : ''}
        <table>
            <thead>
                <tr>
                    <th>ID</th>
                    <th>Reason</th>
                    <th>Amount</th>
                    <th>Officer</th>
                    <th>Status</th>
                    <th>Issued</th>
                    <th>Action</th>
                </tr>
            </thead>
            <tbody>${rows}</tbody>
        </table>
    `;

    document.querySelectorAll('button[data-ticket-id]').forEach((btn) => {
        btn.addEventListener('click', async () => {
            const ticketId = Number(btn.dataset.ticketId);
            const res = await post('ticketpay:pay', { ticketId });
            if (!res || !res.ok) {
                messageText = (res && res.message) || 'Payment failed.';
                render();
                return;
            }
            tickets = res.tickets || [];
            messageText = res.message || 'Ticket paid.';
            render();
        });
    });
};

closeBtn.addEventListener('click', () => {
    post('ticketpay:close');
});

window.addEventListener('message', (event) => {
    const data = event.data || {};
    if (data.action === 'openTickets') {
        tickets = data.tickets || [];
        messageText = '';
        app.classList.remove('hidden');
        render();
    }
    if (data.action === 'closeTickets') {
        app.classList.add('hidden');
    }
});
