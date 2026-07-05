/* ===========================
   PantauHidro - Cloud IoT Script (Firebase RTDB)
   =========================== */

// ─── Firebase Configuration ───
// ⚠️  WAJIB DIISI sebelum digunakan!
//
// Langkah konfigurasi:
//   1. Buka Firebase Console → pilih project Anda
//   2. Realtime Database → tab "Data"
//   3. Salin URL database (contoh: https://nama-proyek-default-rtdb.asia-southeast1.firebasedatabase.app/)
//   4. Tempelkan di bawah sebagai nilai databaseURL
//
// Lihat README.md → "Konfigurasi Web Dashboard" untuk panduan lengkap.
const firebaseConfig = {
    databaseURL: "MASUKKAN_DATABASE_URL_DI_SINI"
    // Contoh:
    // databaseURL: "https://nama-proyek-default-rtdb.asia-southeast1.firebasedatabase.app/"
};

// Initialize Firebase
firebase.initializeApp(firebaseConfig);
const db = firebase.database();

// ─── Configuration ───
const CONFIG = {
    gaugeAnimDuration: 1200,
};

// ─── State ───
let state = {
    isConnected: false,
    sensors: { ph: 5.9, ec: 1.6, temp: 24.5, waterLevel: 78 },
    pumps: { circulation: false, nutrient: false, phUp: false, phDown: false },
    chartData: { labels: [], ph: [], ec: [] },
    autoConfig: {
        enabled: false, ecMin: 1.2, ecMax: 2.0,
        ecDoseSec: 5, ecWaitMin: 5, phMin: 5.5, phMax: 6.5, maxRetries: 3
    },
    autoState: { status: 'IDLE', lastAction: '-', retryCount: 0, sensorEc: 0, sensorPh: 0 },
};

let historyChart = null;

// ─── Init ───
document.addEventListener('DOMContentLoaded', () => {
    initGauges();
    initChart();
    initPumpControls();
    initSmartSystem();
    generateChartHistory();
    updateUI();
    
    if(firebaseConfig.databaseURL !== "MASUKKAN_DATABASE_URL_DI_SINI") {
        setupFirebaseListeners();
    } else {
        showToast('⚠️', 'Setup: Masukkan Database URL di script.js');
        document.getElementById('demoBadge').classList.add('visible');
    }
});

// ===========================
//  Firebase Listeners
// ===========================

function setupFirebaseListeners() {
    // Monitor connection state
    const connectedRef = db.ref(".info/connected");
    connectedRef.on("value", (snap) => {
        if (snap.val() === true) {
            updateConnectionStatusUI('online');
            showToast('✅', 'Terhubung ke Firebase Cloud');
        } else {
            updateConnectionStatusUI('offline');
        }
    });

    // Listen to Sensors
    const sensorsRef = db.ref("sensors");
    sensorsRef.on("value", (snapshot) => {
        const data = snapshot.val();
        if (data) {
            state.sensors = {
                ph: data.ph ?? state.sensors.ph,
                ec: data.ec ?? state.sensors.ec,
                temp: data.temp ?? state.sensors.temp,
                waterLevel: data.waterLevel ?? state.sensors.waterLevel,
            };
            updateUI();
            appendChartData(state.sensors.ph, state.sensors.ec);
        }
    });

    // Listen to Pumps
    const pumpsRef = db.ref("pumps");
    pumpsRef.on("value", (snapshot) => {
        const data = snapshot.val();
        if (data) {
            state.pumps = {
                circulation: data.circulation ?? false,
                nutrient: data.nutrient ?? false,
                phUp: data.phUp ?? false,
                phDown: data.phDown ?? false,
            };

            // Update toggle UI
            const toggle = document.getElementById('toggleCirculation');
            if (toggle && toggle.checked !== state.pumps.circulation) {
                toggle.checked = state.pumps.circulation;
                updatePumpUI('circulation', state.pumps.circulation);
            }

            // Update Dose buttons UI
            const doseBtns = { phUp: 'btnPhUp', phDown: 'btnPhDown', nutrient: 'btnNutrient' };
            Object.entries(doseBtns).forEach(([key, btnId]) => {
                const btn = document.getElementById(btnId);
                const isOn = state.pumps[key];
                if (btn) {
                    btn.disabled = isOn;
                    btn.textContent = isOn ? 'Dosing...' : (key === 'nutrient' ? 'Dosis 100ml' : 'Dosis 10ml');
                }
                const control = document.getElementById('control' + key.charAt(0).toUpperCase() + key.slice(1));
                if (control) control.classList.toggle('active', isOn);
            });
        }
    });

    // ─── Listen to Auto Config ───
    const autoConfigRef = db.ref('autoConfig');
    autoConfigRef.on('value', (snap) => {
        const d = snap.val();
        if (!d) return;
        state.autoConfig = {
            enabled:    d.enabled    ?? false,
            ecMin:      d.ec?.min    ?? 1.2,
            ecMax:      d.ec?.max    ?? 2.0,
            ecDoseSec:  d.ec?.doseSec ?? 5,
            ecWaitMin:  d.ec?.waitMin ?? 5,
            phMin:      d.ph?.min    ?? 5.5,
            phMax:      d.ph?.max    ?? 6.5,
            maxRetries: d.maxRetries ?? 3,
        };
        syncSmartUIFromState();
    });

    // ─── Listen to Auto State (ESP32 status) ───
    const autoStateRef = db.ref('autoState');
    autoStateRef.on('value', (snap) => {
        const d = snap.val();
        if (!d) return;
        state.autoState = {
            status:     d.status         ?? 'IDLE',
            lastAction: d.lastAction     ?? '-',
            retryCount: d.retryCount     ?? 0,
            sensorEc:   d.sensorEc       ?? 0,
            sensorPh:   d.sensorPh       ?? 0,
        };
        updateMachineStatusUI();
    });

    // ─── Listen to Auto Log (last 10 entries) ───
    const autoLogRef = db.ref('autoLog').orderByKey().limitToLast(10);
    autoLogRef.on('value', (snap) => {
        const data = snap.val();
        if (!data) return;
        const entries = Object.entries(data)
            .map(([k, v]) => ({ key: k, ...v }))
            .sort((a, b) => b.key.localeCompare(a.key)); // newest first
        renderAutoLog(entries);
    });
}

function updateConnectionStatusUI(status) {
    const headerDot = document.querySelector('#headerConnection .pulse-dot');
    headerDot.className = 'pulse-dot';

    if (status === 'online') {
        headerDot.classList.add('online');
        state.isConnected = true;
        document.getElementById('demoBadge').classList.remove('visible');
    } else {
        headerDot.classList.add('offline');
        state.isConnected = false;
        document.getElementById('demoBadge').classList.add('visible');
    }
}

// ===========================
//  Toast Notification
// ===========================

function showToast(icon, message) {
    const toast = document.getElementById('toast');
    document.getElementById('toastIcon').textContent = icon;
    document.getElementById('toastMessage').textContent = message;
    toast.classList.add('visible');
    setTimeout(() => toast.classList.remove('visible'), 3000);
}

// ===========================
//  Gauge Rendering
// ===========================

const gauges = {};

function initGauges() {
    gauges.ph = createGauge('gaugePhCanvas', {
        min: 0, max: 14, value: 5.9,
        color: '#00e676', label: 'pH',
        optimalMin: 5.5, optimalMax: 6.5,
    });
    gauges.ec = createGauge('gaugeEcCanvas', {
        min: 0, max: 5, value: 1.6,
        color: '#00e676', label: 'EC',
        optimalMin: 1.2, optimalMax: 2.0,
    });
    gauges.temp = createGauge('gaugeTempCanvas', {
        min: 10, max: 40, value: 24.5,
        color: '#00e676', label: '°C',
        optimalMin: 20, optimalMax: 28,
    });
    gauges.water = createGauge('gaugeWaterCanvas', {
        min: 0, max: 100, value: 78,
        color: '#00e676', label: '%',
        optimalMin: 60, optimalMax: 100,
    });
}

function createGauge(canvasId, options) {
    const canvas = document.getElementById(canvasId);
    const ctx = canvas.getContext('2d');
    const dpr = window.devicePixelRatio || 1;

    canvas.width = 220 * dpr;
    canvas.height = 140 * dpr;
    canvas.style.width = '220px';
    canvas.style.height = '140px';
    ctx.scale(dpr, dpr);

    const gauge = { canvas, ctx, ...options, currentValue: 0, targetValue: options.value };
    animateGauge(gauge);
    return gauge;
}

function animateGauge(gauge) {
    const startValue = gauge.currentValue;
    const endValue = gauge.targetValue;
    const startTime = performance.now();

    function tick(now) {
        const elapsed = now - startTime;
        const progress = Math.min(elapsed / CONFIG.gaugeAnimDuration, 1);
        const eased = Math.sin((progress * Math.PI) / 2); // easeOutSine
        gauge.currentValue = startValue + (endValue - startValue) * eased;
        drawGauge(gauge);
        if (progress < 1) requestAnimationFrame(tick);
    }
    requestAnimationFrame(tick);
}

function drawGauge(gauge) {
    const { ctx, min, max, currentValue, color, optimalMin, optimalMax } = gauge;
    const w = 220, h = 140;
    const cx = w / 2, cy = h - 10;
    const radius = 85;
    const lineWidth = 14;
    const startAngle = Math.PI;
    const endAngle = 2 * Math.PI;

    ctx.clearRect(0, 0, w, h);

    // Background arc
    ctx.beginPath();
    ctx.arc(cx, cy, radius, startAngle, endAngle);
    ctx.strokeStyle = 'rgba(255, 255, 255, 0.06)';
    ctx.lineWidth = lineWidth;
    ctx.lineCap = 'round';
    ctx.stroke();

    // Optimal range highlight
    const optMinAngle = startAngle + ((optimalMin - min) / (max - min)) * Math.PI;
    const optMaxAngle = startAngle + ((optimalMax - min) / (max - min)) * Math.PI;
    ctx.beginPath();
    ctx.arc(cx, cy, radius, optMinAngle, optMaxAngle);
    ctx.strokeStyle = 'rgba(0, 230, 118, 0.08)';
    ctx.lineWidth = lineWidth + 8;
    ctx.lineCap = 'butt';
    ctx.stroke();

    // Value arc
    const valueAngle = startAngle + ((currentValue - min) / (max - min)) * Math.PI;
    const gradient = ctx.createLinearGradient(cx - radius, cy, cx + radius, cy);

    let gaugeColor = color;
    if (currentValue < optimalMin || currentValue > optimalMax) {
        gaugeColor = currentValue < optimalMin ? '#ffd740' : '#ff9800';
        if (currentValue < optimalMin * 0.7 || currentValue > optimalMax * 1.3) {
            gaugeColor = '#ff5252';
        }
    }

    gradient.addColorStop(0, gaugeColor + '40');
    gradient.addColorStop(0.5, gaugeColor);
    gradient.addColorStop(1, gaugeColor);

    ctx.beginPath();
    ctx.arc(cx, cy, radius, startAngle, valueAngle);
    ctx.strokeStyle = gradient;
    ctx.lineWidth = lineWidth;
    ctx.lineCap = 'round';
    ctx.stroke();

    // Glow effect
    ctx.beginPath();
    ctx.arc(cx, cy, radius, startAngle, valueAngle);
    ctx.strokeStyle = gaugeColor + '20';
    ctx.lineWidth = lineWidth + 12;
    ctx.lineCap = 'round';
    ctx.stroke();

    // Needle dot
    const needleX = cx + radius * Math.cos(valueAngle);
    const needleY = cy + radius * Math.sin(valueAngle);

    ctx.beginPath();
    ctx.arc(needleX, needleY, 4, 0, 2 * Math.PI);
    ctx.fillStyle = '#fff';
    ctx.fill();
    ctx.beginPath();
    ctx.arc(needleX, needleY, 8, 0, 2 * Math.PI);
    ctx.fillStyle = gaugeColor + '30';
    ctx.fill();

    // Scale marks
    for (let i = 0; i <= 10; i++) {
        const angle = startAngle + (i / 10) * Math.PI;
        const innerR = radius - lineWidth / 2 - 8;
        const outerR = radius - lineWidth / 2 - 4;
        const x1 = cx + innerR * Math.cos(angle);
        const y1 = cy + innerR * Math.sin(angle);
        const x2 = cx + outerR * Math.cos(angle);
        const y2 = cy + outerR * Math.sin(angle);

        ctx.beginPath();
        ctx.moveTo(x1, y1);
        ctx.lineTo(x2, y2);
        ctx.strokeStyle = 'rgba(255,255,255,0.15)';
        ctx.lineWidth = 1;
        ctx.stroke();
    }
}

function updateGauge(key, value) {
    if (!gauges[key]) return;
    gauges[key].targetValue = value;
    animateGauge(gauges[key]);
}

// ===========================
//  History Chart
// ===========================

function initChart() {
    const ctx = document.getElementById('historyChart').getContext('2d');
    historyChart = new Chart(ctx, {
        type: 'line',
        data: {
            labels: [],
            datasets: [
                {
                    label: 'pH',
                    data: [],
                    borderColor: '#29b6f6',
                    backgroundColor: 'rgba(41, 182, 246, 0.08)',
                    borderWidth: 2,
                    fill: true,
                    tension: 0.4,
                    pointRadius: 0,
                    pointHoverRadius: 5,
                    pointHoverBackgroundColor: '#29b6f6',
                },
                {
                    label: 'EC',
                    data: [],
                    borderColor: '#ffd740',
                    backgroundColor: 'rgba(255, 215, 64, 0.05)',
                    borderWidth: 2,
                    fill: true,
                    tension: 0.4,
                    pointRadius: 0,
                    pointHoverRadius: 5,
                    pointHoverBackgroundColor: '#ffd740',
                },
            ],
        },
        options: {
            responsive: true,
            maintainAspectRatio: false,
            interaction: { mode: 'index', intersect: false },
            plugins: { legend: { display: false } },
            scales: {
                x: { grid: { color: 'rgba(255,255,255,0.04)' }, ticks: { color: '#4a5568', font: { size: 11 } } },
                y: { grid: { color: 'rgba(255,255,255,0.04)' }, ticks: { color: '#4a5568', font: { size: 11 } }, min: 0, max: 8 },
            },
        },
    });

    const optimalPlugin = {
        id: 'optimalRange',
        beforeDraw(chart) {
            const { ctx, chartArea: { top, bottom, left, right }, scales: { y } } = chart;
            const yMin = y.getPixelForValue(5.5);
            const yMax = y.getPixelForValue(6.5);
            ctx.save();
            ctx.fillStyle = 'rgba(0, 230, 118, 0.06)';
            ctx.fillRect(left, yMax, right - left, yMin - yMax);
            ctx.fillStyle = 'rgba(0, 230, 118, 0.4)';
            ctx.font = '10px Inter';
            ctx.textAlign = 'right';
            ctx.fillText('Optimal Range', right - 6, yMax + 14);
            ctx.restore();
        },
    };
    historyChart.config.plugins = [optimalPlugin];
    historyChart.update();
}

function generateChartHistory() {
    const labels = [];
    const phData = [];
    const ecData = [];
    const now = new Date();

    for (let i = 24; i >= 0; i--) {
        const time = new Date(now - i * 60 * 60 * 1000);
        labels.push(time.getHours().toString().padStart(2, '0') + ':00');
        phData.push(5.5 + Math.sin(i * 0.3) * 0.4 + Math.random() * 0.3);
        ecData.push(1.2 + Math.sin(i * 0.2) * 0.3 + Math.random() * 0.2);
    }
    historyChart.data.labels = labels;
    historyChart.data.datasets[0].data = phData;
    historyChart.data.datasets[1].data = ecData;
    historyChart.update('none');
}

function appendChartData(ph, ec) {
    const now = new Date();
    const label = now.getHours().toString().padStart(2, '0') + ':' + now.getMinutes().toString().padStart(2, '0');
    historyChart.data.labels.push(label);
    historyChart.data.datasets[0].data.push(ph);
    historyChart.data.datasets[1].data.push(ec);

    if (historyChart.data.labels.length > 48) {
        historyChart.data.labels.shift();
        historyChart.data.datasets[0].data.shift();
        historyChart.data.datasets[1].data.shift();
    }
    historyChart.update('none');
}

// ===========================
//  Pump Controls
// ===========================

function initPumpControls() {
    // Circulation is still a toggle
    const toggle = document.getElementById('toggleCirculation');
    if (toggle) {
        toggle.addEventListener('change', () => {
            const isOn = toggle.checked;
            updatePumpUI('circulation', isOn);
            sendPumpCommand('circulation', isOn);
        });
    }

    // Others are Dose buttons
    const doseBtns = {
        btnPhUp: 'phUp',
        btnPhDown: 'phDown',
        btnNutrient: 'nutrient'
    };

    Object.entries(doseBtns).forEach(([btnId, pumpKey]) => {
        const btn = document.getElementById(btnId);
        if (btn) {
            btn.addEventListener('click', () => {
                // Send true to trigger dose, ESP32 will auto-turn-off
                btn.disabled = true;
                btn.textContent = 'Dosing...';
                const control = document.getElementById('control' + pumpKey.charAt(0).toUpperCase() + pumpKey.slice(1));
                if (control) control.classList.add('active');
                
                sendPumpCommand(pumpKey, true);
            });
        }
    });
}

function updatePumpUI(pumpKey, isOn) {
    if (pumpKey === 'circulation') {
        const label = document.getElementById('circulationLabel');
        const control = document.getElementById('controlCirculation');
        if (label) {
            label.textContent = isOn ? 'ON' : 'OFF';
            label.className = 'toggle-label' + (isOn ? ' on' : '');
        }
        if (control) {
            control.classList.toggle('active', isOn);
        }
    }
}

function sendPumpCommand(pumpKey, isOn) {
    if (firebaseConfig.databaseURL === "MASUKKAN_DATABASE_URL_DI_SINI") {
        showToast('⚠️', 'Konfigurasi Firebase belum diisi');
        return;
    }

    // Write to Firebase
    db.ref('pumps/' + pumpKey).set(isOn).then(() => {
        const names = { circulation: 'Pompa Sirkulasi', nutrient: 'Nutrisi A+B', phUp: 'pH Up', phDown: 'pH Down' };
        showToast('✅', `${names[pumpKey]} ${isOn ? 'Dosing' : 'OFF'}`);
    }).catch((error) => {
        showToast('❌', 'Gagal: ' + error.message);
        // Revert UI
        if (pumpKey === 'circulation') {
            const toggle = document.getElementById('toggleCirculation');
            if (toggle) toggle.checked = !isOn;
            updatePumpUI('circulation', !isOn);
        } else {
            const btn = document.getElementById('btn' + pumpKey.charAt(0).toUpperCase() + pumpKey.slice(1));
            if (btn) {
                btn.disabled = false;
                btn.textContent = pumpKey === 'nutrient' ? 'Dosis 100ml' : 'Dosis 10ml';
            }
            const control = document.getElementById('control' + pumpKey.charAt(0).toUpperCase() + pumpKey.slice(1));
            if (control) control.classList.remove('active');
        }
    });
}

// ===========================
//  UI Update
// ===========================

function updateUI() {
    const { ph, ec, temp, waterLevel } = state.sensors;

    updateGauge('ph', ph);
    updateGauge('ec', ec);
    updateGauge('temp', temp);
    updateGauge('water', waterLevel);

    document.getElementById('phValue').textContent = ph.toFixed(1);
    document.getElementById('ecValue').innerHTML = ec.toFixed(1) + '<small>mS/cm</small>';
    document.getElementById('tempValue').innerHTML = temp.toFixed(1) + '<small>°C</small>';
    document.getElementById('waterValue').innerHTML = waterLevel + '<small>%</small>';

    updateSensorLabel('ph', ph, 5.5, 6.5, 'phLabel', 'phCard');
    updateSensorLabel('ec', ec, 1.2, 2.0, 'ecLabel', 'ecCard');
    updateSensorLabel('temp', temp, 20, 28, 'tempLabel', 'tempCard');
    updateSensorLabel('water', waterLevel, 60, 100, 'waterLabel', 'waterCard');

    updateBadges();
}

function updateSensorLabel(type, value, optMin, optMax, labelId, cardId) {
    const label = document.getElementById(labelId);
    let text, color;

    if (value >= optMin && value <= optMax) {
        color = '#00e676';
        switch (type) { case 'ph': text = 'Optimal'; break; case 'ec': text = 'Balanced'; break; case 'temp': text = 'Normal'; break; case 'water': text = 'Adequate'; break; }
    } else if (value < optMin) {
        color = '#ffd740'; text = 'Low';
    } else {
        color = '#ff9800'; text = 'High';
    }

    if (value < optMin * 0.7 || value > optMax * 1.4) {
        color = '#ff5252'; text = 'Critical';
    }

    label.textContent = text;
    label.style.color = color;
}

function updateBadges() {
    const { ph, ec } = state.sensors;
    const badgePh = document.getElementById('badgePh');
    const badgeEc = document.getElementById('badgeEc');
    const badgeAuto = document.getElementById('badgeAuto');

    badgePh.textContent = `● pH ${ph >= 5.5 && ph <= 6.5 ? 'Optimal' : 'Warning'} (${ph.toFixed(1)})`;
    badgeEc.textContent = `● EC ${ec >= 1.2 && ec <= 2.0 ? 'Balanced' : 'Warning'} (${ec.toFixed(1)} mS/cm)`;

    badgePh.className = (ph < 5.5 || ph > 6.5) ? 'badge badge-red' : 'badge badge-green';
    badgeEc.className = (ec < 1.2 || ec > 2.0) ? 'badge badge-red' : 'badge badge-cyan';

    // Auto badge
    if (badgeAuto) {
        if (state.autoConfig.enabled) {
            badgeAuto.style.display = '';
            const st = state.autoState.status;
            const labels = { IDLE: 'Standby', DOSING: 'Dosing 💧', WAITING: 'Menunggu ⏳', RECHECK: 'Cek Ulang 🔍' };
            badgeAuto.textContent = `⚡ Auto: ${labels[st] || st}`;
        } else {
            badgeAuto.style.display = 'none';
        }
    }
}

// ===========================
//  Smart System
// ===========================

function initSmartSystem() {
    // Stepper buttons
    document.querySelectorAll('.stepper-btn').forEach(btn => {
        btn.addEventListener('click', () => {
            const targetId = btn.dataset.target;
            const dir      = btn.dataset.dir;
            const input    = document.getElementById(targetId);
            if (!input) return;
            const step = parseFloat(input.step) || 1;
            let val    = parseFloat(input.value) || 0;
            val = dir === '+' ? val + step : val - step;
            val = Math.max(parseFloat(input.min), Math.min(parseFloat(input.max), val));
            input.value = parseFloat(val.toFixed(2));
            input.dispatchEvent(new Event('change'));
        });
    });

    // Update flow preview when inputs change
    ['ecMin', 'ecDoseSec', 'ecWaitMin'].forEach(id => {
        const el = document.getElementById(id);
        if (el) el.addEventListener('change', updateFlowPreview);
    });

    // Auto-enabled toggle → immediate save
    const autoToggle = document.getElementById('autoEnabled');
    if (autoToggle) {
        autoToggle.addEventListener('change', () => {
            // Only toggle enabled, save full config
            saveAutoConfig();
        });
    }
}

function syncSmartUIFromState() {
    const cfg = state.autoConfig;
    setInputVal('ecMin',      cfg.ecMin);
    setInputVal('ecMax',      cfg.ecMax);
    setInputVal('ecDoseSec',  cfg.ecDoseSec);
    setInputVal('ecWaitMin',  cfg.ecWaitMin);
    setInputVal('phMin',      cfg.phMin);
    setInputVal('phMax',      cfg.phMax);
    setInputVal('maxRetries', cfg.maxRetries);

    const toggle = document.getElementById('autoEnabled');
    if (toggle) toggle.checked = cfg.enabled;

    // Auto status badge in header
    const statusBadge = document.getElementById('autoStatusBadge');
    const statusDot   = document.getElementById('autoStatusDot');
    const statusLabel = document.getElementById('autoStatusLabel');
    if (statusBadge) {
        statusBadge.classList.toggle('active', cfg.enabled);
        statusDot.classList.toggle('dot-active', cfg.enabled);
        statusLabel.textContent = cfg.enabled ? 'Aktif' : 'Nonaktif';
    }

    updateFlowPreview();
}

function setInputVal(id, val) {
    const el = document.getElementById(id);
    if (el) el.value = val;
}

function updateFlowPreview() {
    const ecMin    = document.getElementById('ecMin')?.value    || '1.2';
    const doseSec  = document.getElementById('ecDoseSec')?.value || '5';
    const waitMin  = document.getElementById('ecWaitMin')?.value || '5';
    const fEcMin   = document.getElementById('flowEcMin');
    const fSec     = document.getElementById('flowSec');
    const fMin     = document.getElementById('flowMin');
    if (fEcMin) fEcMin.textContent = ecMin;
    if (fSec)   fSec.textContent   = doseSec;
    if (fMin)   fMin.textContent   = waitMin;
}

function saveAutoConfig() {
    if (firebaseConfig.databaseURL === 'MASUKKAN_DATABASE_URL_DI_SINI') {
        showToast('⚠️', 'Konfigurasi Firebase belum diisi');
        return;
    }

    const enabled   = document.getElementById('autoEnabled')?.checked ?? false;
    const ecMin     = parseFloat(document.getElementById('ecMin')?.value     || 1.2);
    const ecMax     = parseFloat(document.getElementById('ecMax')?.value     || 2.0);
    const ecDoseSec = parseInt(document.getElementById('ecDoseSec')?.value   || 5);
    const ecWaitMin = parseInt(document.getElementById('ecWaitMin')?.value   || 5);
    const phMin     = parseFloat(document.getElementById('phMin')?.value     || 5.5);
    const phMax     = parseFloat(document.getElementById('phMax')?.value     || 6.5);
    const maxRetries = parseInt(document.getElementById('maxRetries')?.value || 3);

    const cfg = {
        enabled,
        ec: { min: ecMin, max: ecMax, doseSec: ecDoseSec, waitMin: ecWaitMin },
        ph: { min: phMin, max: phMax },
        maxRetries,
    };

    const btn = document.getElementById('btnSaveConfig');
    if (btn) { btn.disabled = true; btn.textContent = '🔄 Menyimpan...'; }

    db.ref('autoConfig').set(cfg).then(() => {
        showToast('✅', `Konfigurasi disimpan. Auto-dosing: ${enabled ? 'AKTIF' : 'NONAKTIF'}`);
        updateFlowPreview();
    }).catch(err => {
        showToast('❌', 'Gagal menyimpan: ' + err.message);
    }).finally(() => {
        if (btn) { btn.disabled = false; btn.textContent = '💾 Simpan & Kirim ke ESP32'; }
    });
}

function updateMachineStatusUI() {
    const s = state.autoState;
    const emoji  = { IDLE: '✅', DOSING: '💧', WAITING: '⏳', RECHECK: '🔍' };
    const labels = { IDLE: 'Standby', DOSING: 'Sedang Dosis', WAITING: 'Menunggu Larutan', RECHECK: 'Cek Ulang Sensor' };
    const colors = { IDLE: '#00e676', DOSING: '#00b0ff', WAITING: '#ffd740', RECHECK: '#b39ddb' };

    const card       = document.getElementById('machineStatusCard');
    const emojiEl    = document.getElementById('machineEmoji');
    const labelEl    = document.getElementById('machineStatusLabel');
    const subEl      = document.getElementById('machineStatusSub');
    const actionEl   = document.getElementById('machineLastAction');
    const ecEl       = document.getElementById('machineEc');
    const phEl       = document.getElementById('machinePh');
    const retryEl    = document.getElementById('machineRetry');

    if (emojiEl)  emojiEl.textContent  = emoji[s.status]  || 'ℹ️';
    if (labelEl)  labelEl.textContent  = labels[s.status] || s.status;
    if (subEl)    subEl.textContent    = state.autoConfig.enabled ? 'Auto-dosing aktif' : 'Auto-dosing nonaktif';
    if (actionEl) actionEl.textContent = s.lastAction || '—';
    if (ecEl)     ecEl.textContent     = `EC: ${s.sensorEc.toFixed(2)} mS/cm`;
    if (phEl)     phEl.textContent     = `pH: ${s.sensorPh.toFixed(2)}`;
    if (retryEl) {
        retryEl.style.display = s.retryCount > 0 ? '' : 'none';
        retryEl.textContent   = `Retry: ${s.retryCount}`;
    }
    if (card) {
        const color = colors[s.status] || '#00e676';
        card.style.borderColor = color + '55';
        if (labelEl) labelEl.style.color = color;
    }
}

function renderAutoLog(entries) {
    const list     = document.getElementById('autoLogList');
    const countEl  = document.getElementById('logCount');
    if (!list) return;
    if (countEl) countEl.textContent = `${entries.length} entri`;

    if (entries.length === 0) {
        list.innerHTML = '<div class="log-empty">Belum ada log aktivitas.<br>Aktifkan auto-dosing untuk mulai.</div>';
        return;
    }

    list.innerHTML = entries.map((entry, i) => `
        <div class="log-entry ${i === 0 ? 'log-entry-latest' : ''}">
            <div class="log-dot ${i === 0 ? 'dot-latest' : ''}"></div>
            <div class="log-content">
                <div class="log-msg">${entry.msg || '-'}</div>
                <div class="log-meta">
                    <span class="sensor-chip chip-ec">EC ${(entry.ec || 0).toFixed(2)}</span>
                    <span class="sensor-chip chip-ph">pH ${(entry.ph || 0).toFixed(2)}</span>
                    <span class="log-time">${formatUptime(entry.time || 0)}</span>
                </div>
            </div>
        </div>
    `).join('');
}

function formatUptime(sec) {
    const h = Math.floor(sec / 3600);
    const m = Math.floor((sec % 3600) / 60);
    return `${h}j ${m}m uptime`;
}
