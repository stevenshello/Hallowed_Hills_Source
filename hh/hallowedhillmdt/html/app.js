const app = document.getElementById('app');
const tabs = [...document.querySelectorAll('.tab')];
const navButtons = [...document.querySelectorAll('nav button[data-tab]')];
const closeBtn = document.getElementById('closeBtn');

const state = {
    data: null,
    tickets: [],
    doj: {
        dashboard: null,
        cases: [],
        caseDetail: null,
        message: { text: '', error: false },
    },
};

const post = async (event, payload = {}) => {
    const resource = typeof GetParentResourceName === 'function' ? GetParentResourceName() : 'hallowed_hillsmdt';
    try {
        const res = await fetch(`https://${resource}/${event}`, {
            method: 'POST',
            headers: { 'Content-Type': 'application/json; charset=UTF-8' },
            body: JSON.stringify(payload),
        });
        return await res.json();
    } catch (err) {
        return { ok: false, message: err?.message || 'Request failed.' };
    }
};

const setTab = (id) => {
    tabs.forEach((t) => t.classList.toggle('active', t.id === id));
};

const setDojMessage = (text, error = false) => {
    state.doj.message = { text: text || '', error: !!error };
    const el = document.getElementById('dojMessage');
    if (el) {
        el.textContent = state.doj.message.text || '';
        el.style.color = state.doj.message.error ? '#e74c3c' : '#2ecc71';
    }
};

const getDojAccess = () => state.data?.dojAccess || { canView: false, actions: {}, primaryRoleLabel: 'No DOJ/DOC Role' };
const canDoj = (action) => !!getDojAccess().actions?.[action];

navButtons.forEach((btn) => {
    btn.addEventListener('click', () => setTab(btn.dataset.tab));
});

closeBtn.addEventListener('click', () => post('close'));

const renderDashboard = () => {
    const d = state.data;
    const threat = d.threat || { label: 'Green', color: '#2ecc71' };
    document.getElementById('dashboard').innerHTML = `
        <div class="grid two">
            <div class="card">
                <h3>Announcement</h3>
                <p>${(d.announcement && d.announcement.text) || 'No active announcement.'}</p>
            </div>
            <div class="card">
                <h3>Threat Level</h3>
                <p><span class="pill" style="background:${threat.color};color:#fff">${threat.label}</span></p>
            </div>
            <div class="card">
                <h3>On-Duty Officers (${d.duty.length})</h3>
                <table><thead><tr><th>Name</th><th>Callsign</th><th>Dept</th><th>Grade</th></tr></thead><tbody>
                    ${d.duty.map(o => `<tr><td>${o.name}</td><td>${o.callsign}</td><td>${o.job}</td><td>${o.grade}</td></tr>`).join('') || '<tr><td colspan="4">No officers on duty</td></tr>'}
                </tbody></table>
            </div>
            <div class="card">
                <h3>Recent Totals</h3>
                <p>Warrants: ${d.warrants.length}</p>
                <p>BOLOs: ${d.bolos.length}</p>
                <p>Incidents: ${d.incidents.length}</p>
            </div>
        </div>
    `;
};

const safeText = (value) => String(value ?? '')
    .replace(/&/g, '&amp;')
    .replace(/</g, '&lt;')
    .replace(/>/g, '&gt;')
    .replace(/"/g, '&quot;')
    .replace(/'/g, '&#39;');

const renderSearch = () => {
    document.getElementById('search').innerHTML = `
        <div class="card">
            <h3>Records Lookup</h3>
            <input id="recordsQuery" placeholder="Search warrants, houses, businesses/LLCs, warehouses..." />
            <button id="searchRecordsBtn">Search Records</button>
            <div id="recordsResults"><p>No records loaded yet.</p></div>
        </div>
        <div class="grid two" style="margin-top:10px;">
            <div class="card">
                <h3>Citizen Lookup</h3>
                <input id="citizenQuery" placeholder="Name fragment..." />
                <button id="searchCitizenBtn">Search Citizen</button>
                <div id="citizenResults"></div>
            </div>
            <div class="card">
                <h3>Plate Lookup</h3>
                <input id="plateQuery" maxlength="8" placeholder="Plate..." />
                <button id="searchPlateBtn">Search Plate</button>
                <div id="plateResults"></div>
            </div>
        </div>
    `;

    document.getElementById('searchRecordsBtn').onclick = async () => {
        const query = document.getElementById('recordsQuery').value;
        const res = await post('searchRecords', { query });
        if (!res.ok) {
            document.getElementById('recordsResults').innerHTML = `<p>${safeText(res.message || 'Search failed.')}</p>`;
            return;
        }

        const records = res.records || {};
        const warrants = records.warrants || [];
        const houses = records.houses || [];
        const businesses = records.businesses || [];
        const warehouses = records.warehouses || [];

        const renderSection = (title, headers, bodyHtml) => `
            <div style="margin-top:10px;">
                <h4>${safeText(title)}</h4>
                <table>
                    <thead><tr>${headers.map((h) => `<th>${safeText(h)}</th>`).join('')}</tr></thead>
                    <tbody>${bodyHtml}</tbody>
                </table>
            </div>
        `;

        const warrantRows = warrants.map((w) => `
            <tr>
                <td>${safeText(w.source)}</td>
                <td>${safeText(w.id)}</td>
                <td>${safeText(w.target)}${w.target_cid ? ` (${safeText(w.target_cid)})` : ''}</td>
                <td>${safeText(w.warrant_type)}</td>
                <td>${safeText(w.status)}</td>
                <td>${safeText(w.reason)}</td>
            </tr>
        `).join('') || '<tr><td colspan="6">No warrants found.</td></tr>';

        const houseRows = houses.map((h) => `
            <tr>
                <td>${safeText(h.id)}</td>
                <td>${safeText(h.label)}</td>
                <td>${safeText(h.house)}</td>
                <td>${safeText(h.owner_name)} (${safeText(h.citizenid)})</td>
                <td>${safeText(h.tier)}</td>
                <td>${safeText(h.price)}</td>
            </tr>
        `).join('') || '<tr><td colspan="6">No houses found.</td></tr>';

        const businessRows = businesses.map((b) => `
            <tr>
                <td>${safeText(b.source)}</td>
                <td>${safeText(b.business_id)}</td>
                <td>${safeText(b.business_type)}</td>
                <td>${safeText(b.owner_name || '')}${b.owner_cid ? ` (${safeText(b.owner_cid)})` : ''}</td>
                <td>${safeText(b.balance)}</td>
            </tr>
        `).join('') || '<tr><td colspan="5">No businesses/LLCs found.</td></tr>';

        const warehouseRows = warehouses.map((w) => `
            <tr>
                <td>${safeText(w.source)}</td>
                <td>${safeText(w.warehouse_id)}</td>
                <td>${safeText(w.owner)}</td>
                <td>${safeText(w.storage_level ?? '')}</td>
            </tr>
        `).join('') || '<tr><td colspan="4">No private warehouses found.</td></tr>';

        document.getElementById('recordsResults').innerHTML = `
            <p>Warrants: ${warrants.length} | Houses: ${houses.length} | Businesses/LLCs: ${businesses.length} | Warehouses: ${warehouses.length}</p>
            ${renderSection('Warrants', ['Source', 'ID', 'Target', 'Type', 'Status', 'Reason'], warrantRows)}
            ${renderSection('Houses', ['ID', 'Label', 'House', 'Owner', 'Tier', 'Price'], houseRows)}
            ${renderSection('Businesses / LLCs', ['Source', 'Business', 'Type', 'Owner', 'Balance'], businessRows)}
            ${renderSection('Private Warehouses', ['Source', 'Warehouse', 'Owner', 'Level'], warehouseRows)}
        `;
    };

    document.getElementById('searchCitizenBtn').onclick = async () => {
        const query = document.getElementById('citizenQuery').value;
        const res = await post('searchCitizen', { query });
        if (!res.ok) {
            document.getElementById('citizenResults').innerHTML = `<p>${safeText(res.message || 'Citizen lookup failed.')}</p>`;
            return;
        }
        const rows = res.results || [];
        if (!rows.length) {
            document.getElementById('citizenResults').innerHTML = '<p>No results.</p>';
            return;
        }

        const html = `
            <table>
                <thead>
                    <tr>
                        <th>Name</th>
                        <th>Citizen ID</th>
                        <th>Phone</th>
                        <th>DOB / Age</th>
                        <th>Driver License</th>
                        <th>Warrants</th>
                        <th>Cases</th>
                        <th>Charges</th>
                    </tr>
                </thead>
                <tbody>
                    ${rows.map((r) => `
                        <tr>
                            <td>${safeText(r.firstname)} ${safeText(r.lastname)}</td>
                            <td>${safeText(r.citizenid)}</td>
                            <td>${safeText(r.phone)}</td>
                            <td>${safeText(r.dob || 'Unknown')} / ${safeText(r.age ?? 'Unknown')}</td>
                            <td>${safeText(r.driver_license_status || 'Unknown')}</td>
                            <td>${safeText(r.active_warrants ?? 0)}</td>
                            <td>P:${safeText(r.pending_cases ?? 0)} | Pr:${safeText(r.previous_cases ?? 0)}</td>
                            <td>
                                Pending: ${safeText(r.pending_charges || 'None')}<br/>
                                Previous: ${safeText(r.previous_charges || 'None')}
                            </td>
                        </tr>
                    `).join('')}
                </tbody>
            </table>
        `;
        document.getElementById('citizenResults').innerHTML = html;
    };

    document.getElementById('searchPlateBtn').onclick = async () => {
        const plate = document.getElementById('plateQuery').value;
        const res = await post('searchPlate', { plate });
        const result = res.result || {};
        if (!res.ok && !result.plate) {
            document.getElementById('plateResults').innerHTML = `<p>${safeText(res.message || 'Plate lookup failed.')}</p>`;
            return;
        }

        if (result.valid === false) {
            document.getElementById('plateResults').innerHTML = `
                <p><strong>Plate:</strong> ${safeText(result.plate || plate || 'Unknown')}</p>
                <p><strong>Status:</strong> INVALID / NOT REGISTERED</p>
                <p>${safeText(res.message || 'Plate not found.')}</p>
            `;
            return;
        }

        const insurance = result.insurance || {};
        document.getElementById('plateResults').innerHTML = `
            <p><strong>Plate:</strong> ${safeText(result.plate)} | <strong>Vehicle:</strong> ${safeText(result.vehicle)}</p>
            <p><strong>Valid:</strong> Yes | <strong>Stolen:</strong> ${result.stolen ? 'Yes' : 'No'}${result.stolen ? ` (${safeText(result.stolen_hits ?? 0)} hit)` : ''}</p>
            <p><strong>Insurance:</strong> ${safeText(insurance.status || 'Unknown')} | <strong>Claim Fee Due:</strong> $${safeText(insurance.claim_fee_due ?? 0)}</p>
            <p><strong>Owner:</strong> ${safeText(result.owner)} (${safeText(result.citizenid)}) | <strong>DOB / Age:</strong> ${safeText(result.owner_dob || 'Unknown')} / ${safeText(result.owner_age ?? 'Unknown')}</p>
            <p><strong>Driver License:</strong> ${safeText(result.driver_license_status || 'Unknown')} | <strong>Phone:</strong> ${safeText(result.owner_phone || 'Unknown')}</p>
            <p><strong>Vehicle State:</strong> ${safeText(result.state_label || 'Unknown')} | <strong>Garage:</strong> ${safeText(result.garage || 'N/A')} | <strong>Depot Fee:</strong> $${safeText(result.depotprice ?? 0)}</p>
            <p><strong>Warrants:</strong> ${safeText(result.active_warrants ?? 0)} | <strong>Pending Cases:</strong> ${safeText(result.pending_cases ?? 0)} | <strong>Previous Cases:</strong> ${safeText(result.previous_cases ?? 0)}</p>
            <p><strong>Pending Charges:</strong> ${safeText(result.pending_charges || 'None')}</p>
            <p><strong>Previous Charges:</strong> ${safeText(result.previous_charges || 'None')}</p>
        `;
    };
};

const renderWarrants = () => {
    document.getElementById('warrants').innerHTML = `
        <div class="grid two">
            <div class="card">
                <h3>Create Warrant</h3>
                <input id="wSuspect" placeholder="Suspect Name" />
                <input id="wCharges" placeholder="Charges" />
                <select id="wType"><option value="arrest">Arrest</option><option value="search">Search</option></select>
                <textarea id="wNotes" placeholder="Notes"></textarea>
                <button id="createWarrantBtn">Create</button>
            </div>
            <div class="card">
                <h3>Warrant List</h3>
                <table><thead><tr><th>ID</th><th>Suspect</th><th>Type</th><th>Status</th><th>Action</th></tr></thead><tbody>
                    ${state.data.warrants.map(w => `<tr><td>${w.id}</td><td>${w.suspect_name}</td><td>${w.warrant_type}</td><td><span class="pill ${w.status}">${w.status}</span></td><td>${w.status === 'active' ? `<button data-resolve="${w.id}">Resolve</button>` : ''}</td></tr>`).join('') || '<tr><td colspan="5">No warrants</td></tr>'}
                </tbody></table>
            </div>
        </div>
    `;

    document.getElementById('createWarrantBtn').onclick = async () => {
        await post('createWarrant', {
            suspect_name: document.getElementById('wSuspect').value,
            charges: document.getElementById('wCharges').value,
            warrant_type: document.getElementById('wType').value,
            notes: document.getElementById('wNotes').value,
        });
        await init();
        setTab('warrants');
    };

    document.querySelectorAll('[data-resolve]').forEach((btn) => {
        btn.onclick = async () => {
            await post('resolveWarrant', { id: Number(btn.dataset.resolve) });
            await init();
            setTab('warrants');
        };
    });
};

const renderBolos = () => {
    document.getElementById('bolos').innerHTML = `
        <div class="grid two">
            <div class="card">
                <h3>Create BOLO</h3>
                <select id="bType"><option value="person">Person</option><option value="vehicle">Vehicle</option></select>
                <input id="bTarget" placeholder="Name / Plate / Description" />
                <textarea id="bNotes" placeholder="Notes"></textarea>
                <button id="createBoloBtn">Create</button>
            </div>
            <div class="card">
                <h3>BOLO List</h3>
                <table><thead><tr><th>ID</th><th>Type</th><th>Target</th><th>Status</th></tr></thead><tbody>
                    ${state.data.bolos.map(b => `<tr><td>${b.id}</td><td>${b.bolo_type}</td><td>${b.target}</td><td><span class="pill ${b.status}">${b.status}</span></td></tr>`).join('') || '<tr><td colspan="4">No BOLOs</td></tr>'}
                </tbody></table>
            </div>
        </div>
    `;

    document.getElementById('createBoloBtn').onclick = async () => {
        await post('createBolo', {
            bolo_type: document.getElementById('bType').value,
            target: document.getElementById('bTarget').value,
            notes: document.getElementById('bNotes').value,
        });
        await init();
        setTab('bolos');
    };
};

const renderIncidents = () => {
    document.getElementById('incidents').innerHTML = `
        <div class="grid two">
            <div class="card">
                <h3>Create Incident</h3>
                <input id="iTitle" placeholder="Incident title" />
                <textarea id="iDetails" placeholder="Incident details"></textarea>
                <button id="createIncidentBtn">Create</button>
            </div>
            <div class="card">
                <h3>Incidents</h3>
                <table><thead><tr><th>ID</th><th>Title</th><th>Officer</th><th>Date</th></tr></thead><tbody>
                    ${state.data.incidents.map(i => `<tr><td>${i.id}</td><td>${i.title}</td><td>${i.officer_name}</td><td>${i.created_at}</td></tr>`).join('') || '<tr><td colspan="4">No incidents</td></tr>'}
                </tbody></table>
            </div>
        </div>
    `;

    document.getElementById('createIncidentBtn').onclick = async () => {
        await post('createIncident', {
            title: document.getElementById('iTitle').value,
            details: document.getElementById('iDetails').value,
        });
        await init();
        setTab('incidents');
    };
};

const renderTickets = async () => {
    const access = getDojAccess();
    const canIssue = !!(access.roles && access.roles.police);
    const ticketRes = await post('getOfficerTickets');
    state.tickets = ticketRes && ticketRes.ok ? (ticketRes.tickets || []) : [];

    const rows = state.tickets.map((t) => `
        <tr>
            <td>${safeText(t.id)}</td>
            <td>${safeText(t.target_name || 'Unknown')} (${safeText(t.citizenid || '')})</td>
            <td>$${safeText(t.amount)}</td>
            <td>${safeText(t.reason)}</td>
            <td>${safeText(t.officer_name || 'Unknown')}</td>
            <td><span class="pill ${safeText(t.status || 'unpaid')}">${safeText(t.status || 'unpaid')}</span></td>
            <td>${safeText(t.issued_at || '')}</td>
        </tr>
    `).join('');

    document.getElementById('tickets').innerHTML = `
        <div class="grid two">
            <div class="card">
                <h3>Issue Ticket</h3>
                <input id="tCitizenId" placeholder="Target Citizen ID" ${canIssue ? '' : 'disabled'} />
                <input id="tTargetName" placeholder="Target Name (optional)" ${canIssue ? '' : 'disabled'} />
                <input id="tAmount" type="number" min="1" max="100000" placeholder="Amount (e.g. 500)" ${canIssue ? '' : 'disabled'} />
                <textarea id="tReason" placeholder="Reason" ${canIssue ? '' : 'disabled'}></textarea>
                <button id="createTicketBtn" ${canIssue ? '' : 'disabled'}>Issue Ticket</button>
                <small>${canIssue ? 'Use this to issue payable tickets directly from MDT.' : 'Only police can issue tickets.'}</small>
            </div>
            <div class="card">
                <h3>Recent Tickets</h3>
                <table>
                    <thead><tr><th>ID</th><th>Target</th><th>Amount</th><th>Reason</th><th>Officer</th><th>Status</th><th>Issued</th></tr></thead>
                    <tbody>${rows || '<tr><td colspan="7">No tickets found.</td></tr>'}</tbody>
                </table>
            </div>
        </div>
    `;

    const btn = document.getElementById('createTicketBtn');
    if (btn && canIssue) {
        btn.onclick = async () => {
            const payload = {
                citizenid: document.getElementById('tCitizenId').value,
                target_name: document.getElementById('tTargetName').value,
                amount: Number(document.getElementById('tAmount').value || 0),
                reason: document.getElementById('tReason').value,
            };
            const res = await post('createTicket', payload);
            if (!res || !res.ok) {
                alert((res && res.message) || 'Failed to issue ticket.');
                return;
            }
            alert(res.message || 'Ticket issued.');
            await renderTickets();
        };
    }
};

const renderCode = () => {
    let html = '<div class="card"><h3>Criminal Code</h3>';

    state.data.criminalCode.forEach(chapter => {
        html += `<div class="chapter-section"><h4>${chapter.chapter}: ${chapter.title}</h4>`;

        if (chapter.sections && chapter.sections.length > 0) {
            html += '<table class="charges-table"><thead><tr><th>Section</th><th>Code</th><th>Charge</th><th>Fine</th><th>Jail</th><th>Notes</th></tr></thead><tbody>';

            chapter.sections.forEach(section => {
                if (section.charges && section.charges.length > 0) {
                    section.charges.forEach(charge => {
                        html += `<tr>
                            <td>${section.section}</td>
                            <td>${charge.code || 'N/A'}</td>
                            <td>${charge.title || 'N/A'}</td>
                            <td>$${charge.fine !== undefined ? charge.fine : 'N/A'}</td>
                            <td>${charge.jail !== undefined ? charge.jail + 'm' : 'N/A'}</td>
                            <td>${charge.notes || ''}</td>
                        </tr>`;
                    });
                }
            });

            html += '</tbody></table>';
        }

        html += '</div>';
    });

    html += '</div>';
    document.getElementById('code').innerHTML = html;
};

const renderManage = () => {
    const announcementDisabled = !state.data.canManage;
    const threatDisabled = !state.data.canSetThreat;
    document.getElementById('manage').innerHTML = `
        <div class="grid two">
            <div class="card">
                <h3>Announcement</h3>
                <textarea id="mAnnouncement" ${announcementDisabled ? 'disabled' : ''}>${(state.data.announcement && state.data.announcement.text) || ''}</textarea>
                <button id="setAnnouncementBtn" ${announcementDisabled ? 'disabled' : ''}>Update Announcement</button>
            </div>
            <div class="card">
                <h3>Threat Level</h3>
                <select id="mThreat" ${threatDisabled ? 'disabled' : ''}>
                    <option value="green">Green</option>
                    <option value="amber">Amber</option>
                    <option value="red">Red</option>
                    <option value="martial">Martial</option>
                </select>
                <button id="setThreatBtn" ${threatDisabled ? 'disabled' : ''}>Update Threat Level</button>
                <small>Threat level changes require Sergeant+.</small>
            </div>
        </div>
    `;

    const tSel = document.getElementById('mThreat');
    if (tSel && state.data.threat && state.data.threat.level_key) {
        tSel.value = state.data.threat.level_key;
    }

    const aBtn = document.getElementById('setAnnouncementBtn');
    if (aBtn) {
        aBtn.onclick = async () => {
            await post('setAnnouncement', { text: document.getElementById('mAnnouncement').value });
            await init();
            setTab('manage');
        };
    }

    const tBtn = document.getElementById('setThreatBtn');
    if (tBtn) {
        tBtn.onclick = async () => {
            await post('setThreatLevel', { key: document.getElementById('mThreat').value });
            await init();
            setTab('manage');
        };
    }
};

const loadDojDashboard = async () => {
    if (!canDoj('viewDashboard')) {
        state.doj.dashboard = null;
        return false;
    }

    const res = await post('dojGetDashboard');
    if (!res || !res.ok) {
        state.doj.dashboard = null;
        setDojMessage((res && res.message) || 'DOJ/DOC dashboard unavailable.', true);
        return false;
    }
    state.doj.dashboard = res.counts || {};
    if (!state.doj.message.text || state.doj.message.error) {
        setDojMessage('DOJ/DOC data loaded.', false);
    }
    return true;
};

const loadDojCases = async (filters = {}) => {
    if (!canDoj('listCases')) {
        state.doj.cases = [];
        return false;
    }

    const payload = {
        search: filters.search || '',
        status: filters.status || '',
        limit: filters.limit || 50,
    };
    const res = await post('dojListCases', payload);
    if (!res || !res.ok) {
        state.doj.cases = [];
        setDojMessage((res && res.message) || 'Case list unavailable.', true);
        return false;
    }
    state.doj.cases = res.rows || [];
    return true;
};

const loadDojCaseDetail = async (ref) => {
    if (!canDoj('getCaseDetail')) {
        state.doj.caseDetail = null;
        return false;
    }

    const cleanRef = (ref || '').trim();
    if (!cleanRef) {
        setDojMessage('Enter a case number or ID first.', true);
        return false;
    }
    const res = await post('dojGetCaseDetail', { ref: cleanRef });
    if (!res || !res.ok) {
        state.doj.caseDetail = null;
        setDojMessage((res && res.message) || 'Case detail unavailable.', true);
        return false;
    }
    state.doj.caseDetail = res;
    setDojMessage(`Loaded case ${res.case_data?.case_number || cleanRef}.`, false);
    return true;
};

const renderDojDoc = () => {
    const access = getDojAccess();
    const counts = state.doj.dashboard || {};
    const rows = state.doj.cases || [];
    const detail = state.doj.caseDetail || {};
    const caseData = detail.case_data || null;
    const detailRef = caseData ? (caseData.case_number || caseData.id) : '';
    const caseEvents = detail.case_events || [];
    const warrantRequests = detail.warrant_requests || [];
    const caseWarrants = detail.warrants || [];
    const caseEvidence = detail.evidence || [];
    const caseHearings = detail.hearings || [];
    const casePleaDeals = detail.plea_deals || [];

    if (!access.canView) {
        document.getElementById('dojdoc').innerHTML = `
            <div class="grid two">
                <div class="card">
                    <h3>DOJ/DOC Access</h3>
                    <p>Your current job does not have DOJ/DOC access.</p>
                    <p id="dojMessage" style="margin-top:8px;"></p>
                </div>
            </div>
        `;
        setDojMessage('No DOJ/DOC access for this role.', true);
        return;
    }

    const cards = [];
    cards.push(`
        <div class="card">
            <h3>DOJ/DOC Dashboard</h3>
            <p>Role: ${access.primaryRoleLabel || 'Unknown'}</p>
            <p>Open Cases: ${counts.open_cases ?? '-'}</p>
            <p>Pending Warrant Requests: ${counts.pending_warrant_requests ?? '-'}</p>
            <p>Active Warrants: ${counts.active_warrants ?? '-'}</p>
            <p>Incarcerated: ${counts.incarcerated ?? '-'}</p>
            <p>Active Probation: ${counts.active_probation ?? '-'}</p>
            <button id="dojRefreshBtn">Refresh DOJ/DOC</button>
        </div>
    `);

    if (canDoj('createCase')) {
        cards.push(`
            <div class="card">
                <h3>Create Case</h3>
                <select id="dojCaseType">
                    <option value="criminal">Criminal</option>
                    <option value="civil">Civil</option>
                    <option value="appeal">Appeal</option>
                </select>
                <input id="dojCaseTitle" placeholder="Case title" />
                <input id="dojDefCid" placeholder="Defendant citizenid (optional)" />
                <input id="dojDefName" placeholder="Defendant name (optional)" />
                <textarea id="dojCaseDetails" placeholder="Case details"></textarea>
                <button id="dojCreateCaseBtn">Create Case</button>
            </div>
        `);
    }

    if (canDoj('listCases')) {
        cards.push(`
            <div class="card">
                <h3>Cases</h3>
                <input id="dojCaseSearch" placeholder="Search case number/title/defendant" />
                <select id="dojCaseStatus">
                    <option value="">Any Status</option>
                    <option value="open">Open</option>
                    <option value="pending_trial">Pending Trial</option>
                    <option value="trial">Trial</option>
                    <option value="closed">Closed</option>
                </select>
                <button id="dojSearchCasesBtn">Search Cases</button>
                <table>
                    <thead><tr><th>Case</th><th>Type</th><th>Status</th><th>Defendant</th><th>Action</th></tr></thead>
                    <tbody>
                        ${rows.map(r => `<tr><td>${r.case_number || r.id}</td><td>${r.case_type || 'n/a'}</td><td>${r.status || 'n/a'}</td><td>${r.defendant_name || '-'}</td><td><button data-case-ref="${r.case_number || r.id}">Open</button></td></tr>`).join('') || '<tr><td colspan="5">No cases found.</td></tr>'}
                    </tbody>
                </table>
            </div>
        `);
    }

    if (canDoj('getCaseDetail')) {
        const actionBlocks = [];
        if (canDoj('updateCaseStatus')) {
            actionBlocks.push(`
                <select id="dojNewStatus">
                    <option value="open">Open</option>
                    <option value="filed">Filed</option>
                    <option value="pending_trial">Pending Trial</option>
                    <option value="trial">Trial</option>
                    <option value="closed">Closed</option>
                </select>
                <button id="dojUpdateStatusBtn">Update Status</button>
            `);
        }
        if (canDoj('addCaseEvent')) {
            actionBlocks.push(`
                <input id="dojEventType" placeholder="Event type (e.g. note, filing, disposition)" />
                <textarea id="dojEventData" placeholder="Event data"></textarea>
                <button id="dojAddEventBtn">Add Event</button>
            `);
        }
        if (canDoj('requestWarrant')) {
            actionBlocks.push(`
                <input id="dojWarrantCid" placeholder="Target citizenid" />
                <input id="dojWarrantName" placeholder="Target name" />
                <textarea id="dojWarrantReason" placeholder="Warrant reason"></textarea>
                <button id="dojRequestWarrantBtn">Request Warrant</button>
            `);
        }
        if (canDoj('submitEvidence')) {
            actionBlocks.push(`
                <input id="dojEvidenceItem" placeholder="Evidence item name" />
                <textarea id="dojEvidenceDetails" placeholder="Evidence details"></textarea>
                <button id="dojSubmitEvidenceBtn">Submit Evidence</button>
            `);
        }
        if (canDoj('scheduleHearing')) {
            actionBlocks.push(`
                <input id="dojHearingTime" placeholder="Hearing datetime: YYYY-MM-DD HH:MM:SS" />
                <button id="dojScheduleHearingBtn">Schedule Hearing</button>
            `);
        }
        if (canDoj('createPleaDeal')) {
            actionBlocks.push(`
                <input id="dojPleaSummary" placeholder="Plea offer summary" />
                <textarea id="dojPleaTerms" placeholder="Plea terms and sentence recommendation"></textarea>
                <input id="dojPleaToCid" placeholder="Offer to citizenid (optional)" />
                <input id="dojPleaToName" placeholder="Offer to name (optional)" />
                <input id="dojPleaExpiryHours" placeholder="Expiry hours (optional)" />
                <button id="dojCreatePleaBtn">Create Plea Offer</button>
            `);
        }
        if (canDoj('updatePleaDealStatus')) {
            actionBlocks.push(`
                <input id="dojPleaId" placeholder="Plea ID" />
                <select id="dojPleaStatus">
                    <option value="proposed">Proposed</option>
                    <option value="countered">Countered</option>
                    <option value="accepted">Accepted</option>
                    <option value="rejected">Rejected</option>
                    <option value="withdrawn">Withdrawn</option>
                </select>
                <textarea id="dojPleaNotes" placeholder="Plea review notes (optional)"></textarea>
                <button id="dojUpdatePleaBtn">Update Plea Status</button>
            `);
        }

        cards.push(`
            <div class="card">
                <h3>Case Detail & Actions</h3>
                <input id="dojDetailRef" placeholder="Case number or ID" value="${detailRef || ''}" />
                <button id="dojLoadDetailBtn">Load Case</button>
                <div id="dojCaseDetailBody">
                    ${caseData ? `
                        <p><strong>${caseData.case_number || caseData.id}</strong> - ${caseData.title || ''}</p>
                        <p>Type: ${caseData.case_type || 'n/a'} | Status: ${caseData.status || 'n/a'}</p>
                        <p>Defendant: ${caseData.defendant_name || '-'} (${caseData.defendant_cid || '-'})</p>
                        <p>Events: ${caseEvents.length} | Warrants: ${caseWarrants.length} | Evidence: ${caseEvidence.length} | Hearings: ${caseHearings.length} | Plea Deals: ${casePleaDeals.length}</p>
                    ` : '<p>No case loaded.</p>'}
                </div>
                <hr />
                ${actionBlocks.join('') || '<p>Read-only case access for your role.</p>'}
                <p id="dojMessage" style="margin-top:8px;"></p>
            </div>
        `);

        if (caseData) {
            cards.push(`
                <div class="card">
                    <h3>Case Events</h3>
                    <table>
                        <thead><tr><th>ID</th><th>Type</th><th>Actor</th><th>Data</th><th>Time</th></tr></thead>
                        <tbody>
                            ${caseEvents.map(e => `<tr><td>${e.id || '-'}</td><td>${e.event_type || '-'}</td><td>${e.actor_name || '-'}</td><td>${e.event_data || '-'}</td><td>${e.created_at || '-'}</td></tr>`).join('') || '<tr><td colspan="5">No events logged.</td></tr>'}
                        </tbody>
                    </table>
                </div>
            `);

            cards.push(`
                <div class="card">
                    <h3>Warrants</h3>
                    <h4>Requests</h4>
                    <table>
                        <thead><tr><th>ID</th><th>Type</th><th>Target</th><th>Status</th><th>Requested By</th><th>Time</th></tr></thead>
                        <tbody>
                            ${warrantRequests.map(w => `<tr><td>${w.id || '-'}</td><td>${w.request_type || '-'}</td><td>${w.target_name || '-'} (${w.target_cid || '-'})</td><td>${w.status || '-'}</td><td>${w.requested_by_name || '-'}</td><td>${w.created_at || '-'}</td></tr>`).join('') || '<tr><td colspan="6">No warrant requests.</td></tr>'}
                        </tbody>
                    </table>
                    <h4 style="margin-top:10px;">Issued Warrants</h4>
                    <table>
                        <thead><tr><th>ID</th><th>Type</th><th>Target</th><th>Status</th><th>Issued By</th><th>Expires</th></tr></thead>
                        <tbody>
                            ${caseWarrants.map(w => `<tr><td>${w.id || '-'}</td><td>${w.warrant_type || '-'}</td><td>${w.target_name || '-'} (${w.target_cid || '-'})</td><td>${w.status || '-'}</td><td>${w.issued_by_name || '-'}</td><td>${w.expires_at || '-'}</td></tr>`).join('') || '<tr><td colspan="6">No issued warrants.</td></tr>'}
                        </tbody>
                    </table>
                </div>
            `);

            cards.push(`
                <div class="card">
                    <h3>Evidence</h3>
                    <table>
                        <thead><tr><th>UID</th><th>Item</th><th>Holder</th><th>Submitted By</th><th>Time</th></tr></thead>
                        <tbody>
                            ${caseEvidence.map(ev => `<tr><td>${ev.evidence_uid || '-'}</td><td>${ev.item_name || '-'}</td><td>${ev.holder || '-'}</td><td>${ev.created_by_name || '-'}</td><td>${ev.created_at || '-'}</td></tr>`).join('') || '<tr><td colspan="5">No evidence submitted.</td></tr>'}
                        </tbody>
                    </table>
                </div>
            `);

            cards.push(`
                <div class="card">
                    <h3>Hearings</h3>
                    <table>
                        <thead><tr><th>ID</th><th>Type</th><th>Courtroom</th><th>Scheduled For</th><th>Status</th></tr></thead>
                        <tbody>
                            ${caseHearings.map(h => `<tr><td>${h.id || '-'}</td><td>${h.hearing_type || '-'}</td><td>${h.courtroom || '-'}</td><td>${h.scheduled_for || '-'}</td><td>${h.status || '-'}</td></tr>`).join('') || '<tr><td colspan="5">No hearings scheduled.</td></tr>'}
                        </tbody>
                    </table>
                </div>
            `);

            if (canDoj('viewPleaDeals')) {
                cards.push(`
                    <div class="card">
                        <h3>Plea Deals</h3>
                        <table>
                            <thead><tr><th>ID</th><th>Status</th><th>Summary</th><th>Offered By</th><th>Offered To</th><th>Expires</th></tr></thead>
                            <tbody>
                                ${casePleaDeals.map(p => `<tr><td>${p.id || '-'}</td><td>${p.status || '-'}</td><td>${p.offer_summary || '-'}</td><td>${p.offered_by_name || '-'}</td><td>${p.offered_to_name || '-'} (${p.offered_to_cid || '-'})</td><td>${p.expires_at || '-'}</td></tr>`).join('') || '<tr><td colspan="6">No plea deals recorded.</td></tr>'}
                            </tbody>
                        </table>
                    </div>
                `);
            }
        }
    }

    document.getElementById('dojdoc').innerHTML = `<div class="grid two">${cards.join('')}</div>`;

    const refreshBtn = document.getElementById('dojRefreshBtn');
    if (refreshBtn) {
        refreshBtn.onclick = async () => {
            await loadDojDashboard();
            await loadDojCases();
            renderDojDoc();
        };
    }

    const createCaseBtn = document.getElementById('dojCreateCaseBtn');
    if (createCaseBtn) {
        createCaseBtn.onclick = async () => {
            const res = await post('dojCreateCase', {
                case_type: document.getElementById('dojCaseType').value,
                title: document.getElementById('dojCaseTitle').value,
                details: document.getElementById('dojCaseDetails').value,
                defendant_cid: document.getElementById('dojDefCid').value,
                defendant_name: document.getElementById('dojDefName').value,
            });
            if (!res || !res.ok) {
                setDojMessage((res && res.message) || 'Failed creating case.', true);
                return;
            }
            await loadDojDashboard();
            await loadDojCases();
            setDojMessage(`Case created: ${res.case_number || res.case_id}`, false);
            renderDojDoc();
        };
    }

    const searchCasesBtn = document.getElementById('dojSearchCasesBtn');
    if (searchCasesBtn) {
        searchCasesBtn.onclick = async () => {
            await loadDojCases({
                search: document.getElementById('dojCaseSearch').value,
                status: document.getElementById('dojCaseStatus').value,
                limit: 50,
            });
            renderDojDoc();
        };
    }

    document.querySelectorAll('[data-case-ref]').forEach((btn) => {
        btn.onclick = async () => {
            await loadDojCaseDetail(btn.dataset.caseRef);
            renderDojDoc();
        };
    });

    const loadDetailBtn = document.getElementById('dojLoadDetailBtn');
    if (loadDetailBtn) {
        loadDetailBtn.onclick = async () => {
            await loadDojCaseDetail(document.getElementById('dojDetailRef').value);
            renderDojDoc();
        };
    }

    const getDetailRef = () => (document.getElementById('dojDetailRef')?.value || '').trim();

    const updateStatusBtn = document.getElementById('dojUpdateStatusBtn');
    if (updateStatusBtn) {
        updateStatusBtn.onclick = async () => {
            const ref = getDetailRef();
            if (!ref) return setDojMessage('Load a case first.', true);
            const res = await post('dojUpdateCaseStatus', {
                case_number: ref,
                status: document.getElementById('dojNewStatus').value,
            });
            if (!res || !res.ok) return setDojMessage((res && res.message) || 'Status update failed.', true);
            await loadDojCaseDetail(ref);
            await loadDojCases();
            setDojMessage('Case status updated.', false);
            renderDojDoc();
        };
    }

    const addEventBtn = document.getElementById('dojAddEventBtn');
    if (addEventBtn) {
        addEventBtn.onclick = async () => {
            const ref = getDetailRef();
            if (!ref) return setDojMessage('Load a case first.', true);
            const res = await post('dojAddCaseEvent', {
                case_number: ref,
                event_type: document.getElementById('dojEventType').value,
                event_data: document.getElementById('dojEventData').value,
            });
            if (!res || !res.ok) return setDojMessage((res && res.message) || 'Event create failed.', true);
            await loadDojCaseDetail(ref);
            setDojMessage('Case event added.', false);
            renderDojDoc();
        };
    }

    const requestWarrantBtn = document.getElementById('dojRequestWarrantBtn');
    if (requestWarrantBtn) {
        requestWarrantBtn.onclick = async () => {
            const ref = getDetailRef();
            if (!ref) return setDojMessage('Load a case first.', true);
            const res = await post('dojRequestWarrant', {
                case_number: ref,
                request_type: 'arrest',
                target_cid: document.getElementById('dojWarrantCid').value,
                target_name: document.getElementById('dojWarrantName').value,
                reason: document.getElementById('dojWarrantReason').value,
            });
            if (!res || !res.ok) return setDojMessage((res && res.message) || 'Warrant request failed.', true);
            await loadDojCaseDetail(ref);
            await loadDojDashboard();
            setDojMessage(`Warrant request created: ${res.request_id}`, false);
            renderDojDoc();
        };
    }

    const submitEvidenceBtn = document.getElementById('dojSubmitEvidenceBtn');
    if (submitEvidenceBtn) {
        submitEvidenceBtn.onclick = async () => {
            const ref = getDetailRef();
            if (!ref) return setDojMessage('Load a case first.', true);
            const res = await post('dojSubmitEvidence', {
                case_number: ref,
                item_name: document.getElementById('dojEvidenceItem').value,
                details: document.getElementById('dojEvidenceDetails').value,
            });
            if (!res || !res.ok) return setDojMessage((res && res.message) || 'Evidence submit failed.', true);
            await loadDojCaseDetail(ref);
            setDojMessage(`Evidence submitted: ${res.evidence_uid}`, false);
            renderDojDoc();
        };
    }

    const scheduleHearingBtn = document.getElementById('dojScheduleHearingBtn');
    if (scheduleHearingBtn) {
        scheduleHearingBtn.onclick = async () => {
            const ref = getDetailRef();
            if (!ref) return setDojMessage('Load a case first.', true);
            const res = await post('dojScheduleHearing', {
                case_number: ref,
                hearing_type: 'arraignment',
                courtroom: 'Courtroom A',
                scheduled_for: document.getElementById('dojHearingTime').value,
            });
            if (!res || !res.ok) return setDojMessage((res && res.message) || 'Hearing scheduling failed.', true);
            await loadDojCaseDetail(ref);
            setDojMessage(`Hearing scheduled: ${res.hearing_id}`, false);
            renderDojDoc();
        };
    }

    const createPleaBtn = document.getElementById('dojCreatePleaBtn');
    if (createPleaBtn) {
        createPleaBtn.onclick = async () => {
            const ref = getDetailRef();
            if (!ref) return setDojMessage('Load a case first.', true);
            const res = await post('dojCreatePleaDeal', {
                case_number: ref,
                offer_summary: document.getElementById('dojPleaSummary').value,
                terms_text: document.getElementById('dojPleaTerms').value,
                offered_to_cid: document.getElementById('dojPleaToCid').value,
                offered_to_name: document.getElementById('dojPleaToName').value,
                expiry_hours: document.getElementById('dojPleaExpiryHours').value,
            });
            if (!res || !res.ok) return setDojMessage((res && res.message) || 'Plea offer create failed.', true);
            await loadDojCaseDetail(ref);
            setDojMessage(`Plea offer created: #${res.plea_id}`, false);
            renderDojDoc();
        };
    }

    const updatePleaBtn = document.getElementById('dojUpdatePleaBtn');
    if (updatePleaBtn) {
        updatePleaBtn.onclick = async () => {
            const ref = getDetailRef();
            if (!ref) return setDojMessage('Load a case first.', true);
            const pleaId = Number((document.getElementById('dojPleaId')?.value || '').trim());
            if (!pleaId) return setDojMessage('Enter a valid plea ID first.', true);
            const res = await post('dojUpdatePleaDealStatus', {
                plea_id: pleaId,
                status: document.getElementById('dojPleaStatus').value,
                review_notes: document.getElementById('dojPleaNotes').value,
            });
            if (!res || !res.ok) return setDojMessage((res && res.message) || 'Plea status update failed.', true);
            await loadDojCaseDetail(ref);
            setDojMessage(`Plea #${res.plea_id} set to ${res.status}.`, false);
            renderDojDoc();
        };
    }

    setDojMessage(state.doj.message.text, state.doj.message.error);
};

const renderAll = () => {
    renderDashboard();
    renderSearch();
    renderWarrants();
    renderBolos();
    renderIncidents();
    renderTickets();
    renderDojDoc();
    renderCode();
    renderManage();
};

const init = async () => {
    const data = await post('init');
    if (!data || !data.ok) {
        document.getElementById('dashboard').innerHTML = `<div class="card"><h3>MDT Error</h3><p>${(data && data.message) || 'Failed loading data.'}</p></div>`;
        return;
    }
    state.data = data;
    state.doj.caseDetail = null;
    await loadDojDashboard();
    await loadDojCases();
    renderAll();
};

window.addEventListener('message', (event) => {
    const data = event.data || {};
    if (data.action === 'open') {
        app.classList.remove('hidden');
        init();
        setTab('dashboard');
    }
    if (data.action === 'close') {
        app.classList.add('hidden');
    }
});
