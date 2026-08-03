const root = document.getElementById('mdt-root');
const ticketBody = document.getElementById('ticket-body');
const emptyState = document.getElementById('empty-state');
const closeBtn = document.getElementById('close-btn');
let tickets = [];
let myServerId = -1;

function post(endpoint, payload = {}) {
    return fetch(`https://${GetParentResourceName()}/${endpoint}`, {
        method: 'POST',
        headers: { 'Content-Type': 'application/json; charset=UTF-8' },
        body: JSON.stringify(payload)
    });
}

function statusClass(status) {
    if (status === 'claimed') return 'status-claimed';
    return 'status-open';
}

function statusText(ticket) {
    if (ticket.status === 'claimed') {
        if (ticket.claimedBy === myServerId) return 'Claimed by you';
        return `Claimed by ${ticket.claimedByName || `EMS #${ticket.claimedBy}`}`;
    }
    return 'Open';
}

function createActionCell(ticket) {
    const wrap = document.createElement('div');

    const claimBtn = document.createElement('button');
    claimBtn.className = 'claim-btn';
    claimBtn.textContent = 'Claim';

    const canClaim = !ticket.claimedBy || ticket.claimedBy === myServerId;
    claimBtn.disabled = !canClaim;
    claimBtn.addEventListener('click', () => {
        post('claimTicket', { id: ticket.id });
    });
    wrap.appendChild(claimBtn);

    if (ticket.coords) {
        const routeBtn = document.createElement('button');
        routeBtn.className = 'route-btn';
        routeBtn.textContent = 'Route';
        routeBtn.addEventListener('click', () => {
            post('setWaypoint', { coords: ticket.coords });
        });
        wrap.appendChild(routeBtn);
    }

    return wrap;
}

function render() {
    ticketBody.innerHTML = '';
    if (!tickets.length) {
        emptyState.classList.remove('hidden');
        return;
    }

    emptyState.classList.add('hidden');
    tickets.forEach((ticket) => {
        const row = document.createElement('tr');

        const ticketCell = document.createElement('td');
        ticketCell.textContent = `#${ticket.id}`;
        row.appendChild(ticketCell);

        const playerCell = document.createElement('td');
        playerCell.textContent = ticket.playerName || `Player ${ticket.playerId}`;
        row.appendChild(playerCell);

        const causeCell = document.createElement('td');
        causeCell.textContent = ticket.cause || 'unknown';
        row.appendChild(causeCell);

        const statusCell = document.createElement('td');
        statusCell.className = statusClass(ticket.status);
        statusCell.textContent = statusText(ticket);
        row.appendChild(statusCell);

        const actionCell = document.createElement('td');
        actionCell.appendChild(createActionCell(ticket));
        row.appendChild(actionCell);

        ticketBody.appendChild(row);
    });
}

function open(payload) {
    tickets = payload.tickets || [];
    myServerId = payload.myServerId || -1;
    root.classList.remove('hidden');
    render();
}

function update(payload) {
    tickets = payload.tickets || [];
    myServerId = payload.myServerId || myServerId;
    render();
}

function close() {
    root.classList.add('hidden');
    post('close');
}

closeBtn.addEventListener('click', close);
window.addEventListener('keydown', (event) => {
    if (event.key === 'Escape') {
        close();
    }
});

window.addEventListener('message', (event) => {
    const data = event.data || {};
    if (data.action === 'open') {
        open(data);
    } else if (data.action === 'update') {
        update(data);
    } else if (data.action === 'close') {
        root.classList.add('hidden');
    }
});
