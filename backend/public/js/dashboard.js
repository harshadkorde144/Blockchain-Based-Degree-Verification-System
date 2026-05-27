const certTableBody = document.getElementById("certTableBody");
const token = localStorage.getItem("token");
const API_BASE = "http://localhost:5000/api";

async function loadDashboard() {
    const token = localStorage.getItem("token");

    // Token nahi hai toh login pe bhejo
    if (!token) {
        alert("Please login first!");
        window.location.href = "/login.html";
        return;
    }

    try {
        const res = await fetch(`${API_BASE}/certificate/stats`, {
            headers: { "Authorization": "Bearer " + token }
        });

        // Token expired check
        if (res.status === 401) {
            localStorage.removeItem("token");
            alert("Session expired! Please login again.");
            window.location.href = "/login.html";
            return;
        }

        const data = await res.json();
        if (!data.success) throw new Error("Stats load nahi hui");

        document.getElementById("totalCertificates").innerText = data.totalCertificates || 0;
        document.getElementById("verifiedCertificates").innerText = data.verifiedCertificates || 0;
        document.getElementById("onBlockchain").innerText = (data.verifiedCertificates || 0) + " on blockchain";
        document.getElementById("pendingRequests").innerText = data.pendingRequests || 0;
        document.getElementById("pendingCount").innerText = (data.pendingRequests || 0) + " pending";

        // Institutions count
        const instRes = await fetch(`${API_BASE}/auth/list`, {
            headers: { "Authorization": "Bearer " + token }
        });
        const instData = await instRes.json();
        if (instData.success && instData.users) {
            document.getElementById("totalInstitutions").innerText = instData.users.length || 0;
        }

    } catch (err) {
        console.error("Dashboard error:", err);
        // Alert ki jagah console mein dikhao — zyada user friendly
        document.getElementById("totalCertificates").innerText = "—";
        document.getElementById("verifiedCertificates").innerText = "—";
        document.getElementById("pendingRequests").innerText = "—";
        document.getElementById("totalInstitutions").innerText = "—";
    }
}

// ----------------- Load Latest Certificates -----------------
async function loadLatestCertificates() {
    try {
        const res = await fetch(`${API_BASE}/certificate/list`, { headers: { "Authorization": "Bearer " + token } });
        const data = await res.json();

        certTableBody.innerHTML = '';
        if (data.success && data.certificates && data.certificates.length > 0) {
            data.certificates.forEach(cert => {
                const tr = document.createElement('tr');
                tr.innerHTML = `
                    <td>${cert.filename || "-"}</td>
                    <td>${cert.hash || "-"}</td>
                    <td>${new Date(cert.createdAt || cert.issuedAt || Date.now()).toLocaleString()}</td>
                `;
                certTableBody.appendChild(tr);
            });
        } else {
            certTableBody.innerHTML = `<tr><td colspan="3">No certificates issued yet.</td></tr>`;
        }
    } catch (err) {
        console.error(err);
        certTableBody.innerHTML = `<tr><td colspan="3">⚠️ Failed to load certificates</td></tr>`;
    }
}

window.onload = () => {
    loadDashboard();
    loadLatestCertificates();
};
