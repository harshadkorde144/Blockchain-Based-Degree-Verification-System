// ----------------- Login -----------------
async function login() {
    const username = document.getElementById("username").value;
    const password = document.getElementById("password").value;

    try {
        const res = await fetch("/api/auth/login", {
            method: "POST",
            headers: { "Content-Type": "application/json" },
            body: JSON.stringify({ username, password })
        });

        const data = await res.json();
        if (data.success) {
            localStorage.setItem("token", data.token);
            alert("✅ Logged in as " + (data.role || "user"));
        } else {
            alert("❌ " + (data.message || "Login failed"));
        }
    } catch (err) {
        console.error(err);
        alert("⚠️ Server error. Try again later.");
    }
}

// ----------------- Upload Certificate -----------------
async function uploadCertificate() {
    const file = document.getElementById("file").files[0];
    const studentName = document.getElementById("studentName").value;
    const courseName = document.getElementById("courseName").value;
    const status = document.getElementById("status");
    const result = document.getElementById("result");

    if (!file) return alert("⚠️ Please select a file first!");
    if (!studentName || !courseName) return alert("⚠️ Enter student & course name");

    try {
        // Generate SHA-256 hash
        const buffer = await file.arrayBuffer();
        const hashBuffer = await crypto.subtle.digest("SHA-256", buffer);
        const hashHex = Array.from(new Uint8Array(hashBuffer))
            .map(b => b.toString(16).padStart(2, "0"))
            .join("");

        // Send to backend
        const token = localStorage.getItem("token");
        const res = await fetch("/api/certificate/issue", {
            method: "POST",
            headers: {
                "Content-Type": "application/json",
                "Authorization": `Bearer ${token}`
            },
            body: JSON.stringify({ filename: file.name, studentName, courseName, hash: hashHex })
        });

        const data = await res.json();
        if (data.success) {
            status.innerHTML = `✅ Certificate Issued!<br>Hash: ${hashHex}`;
            status.style.color = "green";
            result.innerHTML = `PDF: <a href="${data.pdf}" target="_blank">${file.name}</a><br>Tx Hash: ${data.txHash || "-"}`;
            loadLatestCertificates();
        } else {
            status.innerText = "❌ Error issuing certificate!";
            status.style.color = "red";
        }
    } catch (err) {
        console.error(err);
        status.innerText = "⚠️ Something went wrong!";
        status.style.color = "red";
    }
}

// ----------------- Verify Certificate -----------------
async function verifyCertificate() {
    const file = document.getElementById("file").files[0];
    const result = document.getElementById("result");

    if (!file) return alert("⚠️ Please select a file first!");

    try {
        const buffer = await file.arrayBuffer();
        const hashBuffer = await crypto.subtle.digest("SHA-256", buffer);
        const hashHex = Array.from(new Uint8Array(hashBuffer))
            .map(b => b.toString(16).padStart(2, "0"))
            .join("");

        const res = await fetch(`/api/certificate/verify/${hashHex}`);
        const data = await res.json();

        if (data.valid) {
            result.innerHTML = `✅ Certificate is Valid!<br>
                                PDF: <a href="/certificates/${hashHex}.pdf" target="_blank">Open PDF</a><br>
                                Tx Hash: ${data.certificate?.txHash || "-"}`;
            result.style.color = "green";
        } else {
            result.innerText = "❌ Invalid Certificate";
            result.style.color = "red";
        }
    } catch (err) {
        console.error(err);
        result.innerText = "⚠️ Verification failed!";
        result.style.color = "red";
    }
}

// ----------------- Load Latest Certificates -----------------
async function loadLatestCertificates() {
    try {
        const res = await fetch('/api/certificate/list');
        const data = await res.json();

        const tbody = document.getElementById('certTableBody');
        tbody.innerHTML = '';

        if (data.success && data.certificates?.length > 0) {
            data.certificates.forEach(cert => {
                const tr = document.createElement('tr');
                tr.innerHTML = `
                    <td>${cert.filename || "-"}</td>
                    <td>${cert.hash || "-"}</td>
                    <td>${new Date(cert.createdAt || cert.issuedAt || Date.now()).toLocaleString()}</td>
                `;
                tbody.appendChild(tr);
            });
        } else {
            tbody.innerHTML = `<tr><td colspan="3">No certificates issued yet.</td></tr>`;
        }
    } catch (err) {
        console.error(err);
        document.getElementById('certTableBody').innerHTML =
            `<tr><td colspan="3">⚠️ Failed to load certificates</td></tr>`;
    }
}

// Load latest certificates on page load
window.onload = () => {
    loadLatestCertificates();
};
